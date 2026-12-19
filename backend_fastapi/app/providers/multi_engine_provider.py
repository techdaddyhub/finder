from __future__ import annotations

import asyncio
import hashlib
import re
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from urllib.parse import quote_plus, urlparse

import httpx

from app.config import config
from app.models.schemas import (
    LeadDossier,
    PhoneChannel,
    SearchRequest,
    SocialAccounts,
    SourceAttribution,
)
from app.providers.base import INDUSTRY_PRESETS, SearchProvider
from app.services.compliance import rate_limiter, robots_guard
from app.services.geocoder import is_within_bounds, matches_location_or_tld, normalize_location
from app.services.mx_validator import verify_email
from app.services.social_extractor import extract_public_contacts_from_html

SKIP_DOMAINS = {
    "google.com",
    "news.google.com",
    "bing.com",
    "duckduckgo.com",
    "yahoo.com",
    "news.search.yahoo.com",
    "yandex.com",
    "yandex.ru",
    "wikipedia.org",
    "wikidata.org",
    "facebook.com",
    "instagram.com",
    "x.com",
    "twitter.com",
    "tiktok.com",
    "youtube.com",
    "linkedin.com",
    "reddit.com",
    "pinterest.com",
    "amazon.com",
}


@dataclass
class _EngineHit:
    engine: str
    title: str
    url: str
    snippet: str
    domain: str
    person_name: str | None = None
    company: str | None = None
    email: str | None = None
    location_hint: str | None = None
    github_url: str | None = None


def _build_query_string(request: SearchRequest) -> str:
    parts: list[str] = []
    if request.query:
        parts.append(request.query.strip())
    if request.full_name:
        parts.append(request.full_name.strip())
    if request.job_title:
        parts.append(request.job_title.strip())
    if request.company:
        parts.append(request.company.strip())
    if request.niche:
        parts.append(request.niche.strip())
    elif request.preset_id:
        for preset in INDUSTRY_PRESETS:
            if preset.id == request.preset_id:
                parts.append(preset.niche)
                break
    if request.skills:
        parts.extend(request.skills[:2])
    if request.location:
        parts.append(request.location.strip())
    if not parts:
        parts.append("B2B executive director company contact")
    return " ".join(p for p in parts if p)


def _extract_domain(url: str) -> str:
    try:
        host = (urlparse(url).hostname or "").lower().removeprefix("www.")
        return host
    except Exception:
        return ""


def _parse_rss_hits(xml_text: str, engine: str, limit: int = 12) -> list[_EngineHit]:
    hits: list[_EngineHit] = []
    try:
        root = ET.fromstring(xml_text)
    except Exception:
        return hits

    for item in root.findall(".//item")[:limit]:
        title = (item.findtext("title") or "").strip()
        link = (item.findtext("link") or "").strip()
        desc = re.sub(r"<[^>]+>", " ", (item.findtext("description") or "")).strip()
        domain = _extract_domain(link)
        if not title or not link or not domain:
            continue
        hits.append(
            _EngineHit(
                engine=engine,
                title=title[:140],
                url=link,
                snippet=desc[:240],
                domain=domain,
            )
        )
    return hits


class MultiEngineFederatedProvider(SearchProvider):
    """
    Federated multi-engine discovery & verification provider.
    Queries public RSS/API endpoints and developer-configured search APIs across:
    Google, Bing, DuckDuckGo, Yandex, Yahoo, Outlook/Microsoft 365, WHOIS/RDAP,
    GitHub Public Profiles, and Wikidata — with strict timeouts and robots.txt compliance.
    """

    provider_id = "multi_engine"
    display_name = "Federated Multi-Engine Search (Google, Bing, DDG, Yandex, Yahoo, Outlook, WHOIS)"

    ENGINE_LIST = [
        "google",
        "bing",
        "duckduckgo",
        "yandex",
        "yahoo",
        "outlook_m365",
        "whois_rdap",
        "github",
        "wikidata",
    ]

    def is_enabled(self) -> bool:
        return config.enable_live_engines

    async def _query_bing(self, client: httpx.AsyncClient, query: str) -> list[_EngineHit]:
        api_key = config.provider_api_keys.get("bing_search", "").strip()
        if api_key:
            try:
                resp = await client.get(
                    "https://api.bing.microsoft.com/v7.0/search",
                    headers={"Ocp-Apim-Subscription-Key": api_key},
                    params={"q": query, "count": 20, "responseFilter": "Webpages"},
                )
                if resp.status_code == 200:
                    values = resp.json().get("webPages", {}).get("value", [])
                    return [
                        _EngineHit(
                            engine="Bing Search API",
                            title=str(v.get("name", ""))[:140],
                            url=str(v.get("url", "")),
                            snippet=str(v.get("snippet", ""))[:240],
                            domain=_extract_domain(str(v.get("url", ""))),
                        )
                        for v in values
                        if v.get("url")
                    ]
            except Exception:
                pass

        # Public Bing XML RSS feed (no API key required, no CAPTCHA bypass)
        try:
            resp = await client.get(
                f"https://www.bing.com/search?q={quote_plus(query)}&format=rss&count=15",
            )
            if resp.status_code == 200 and "<rss" in resp.text[:400]:
                return _parse_rss_hits(resp.text, "Bing Public Index", limit=15)
        except Exception:
            pass
        return []

    async def _query_duckduckgo(self, client: httpx.AsyncClient, query: str) -> list[_EngineHit]:
        hits: list[_EngineHit] = []
        serpapi = config.provider_api_keys.get("serpapi", "").strip()
        if serpapi:
            try:
                resp = await client.get(
                    "https://serpapi.com/search.json",
                    params={"engine": "duckduckgo", "q": query, "api_key": serpapi},
                )
                if resp.status_code == 200:
                    for item in resp.json().get("organic_results", [])[:15]:
                        link = str(item.get("link", ""))
                        if link:
                            hits.append(
                                _EngineHit(
                                    engine="DuckDuckGo API",
                                    title=str(item.get("title", ""))[:140],
                                    url=link,
                                    snippet=str(item.get("snippet", ""))[:240],
                                    domain=_extract_domain(link),
                                )
                            )
                    if hits:
                        return hits
            except Exception:
                pass

        # Public DuckDuckGo Instant Answer JSON API
        try:
            resp = await client.get(
                "https://api.duckduckgo.com/",
                params={"q": query, "format": "json", "no_html": "1", "skip_disambig": "1"},
            )
            if resp.status_code == 200:
                data = resp.json()
                for topic in data.get("RelatedTopics", [])[:12]:
                    if isinstance(topic, dict) and topic.get("FirstURL") and topic.get("Text"):
                        url = str(topic["FirstURL"])
                        hits.append(
                            _EngineHit(
                                engine="DuckDuckGo Instant Index",
                                title=str(topic["Text"]).split(" - ")[0][:140],
                                url=url,
                                snippet=str(topic["Text"])[:240],
                                domain=_extract_domain(url),
                            )
                        )
        except Exception:
            pass
        return hits

    async def _query_google(self, client: httpx.AsyncClient, query: str) -> list[_EngineHit]:
        cse_key = config.provider_api_keys.get("google_cse_key", "").strip()
        cse_cx = config.provider_api_keys.get("google_cse_cx", "").strip()
        if cse_key and cse_cx:
            try:
                resp = await client.get(
                    "https://www.googleapis.com/customsearch/v1",
                    params={"key": cse_key, "cx": cse_cx, "q": query, "num": 10},
                )
                if resp.status_code == 200:
                    return [
                        _EngineHit(
                            engine="Google Custom Search API",
                            title=str(it.get("title", ""))[:140],
                            url=str(it.get("link", "")),
                            snippet=str(it.get("snippet", ""))[:240],
                            domain=_extract_domain(str(it.get("link", ""))),
                        )
                        for it in resp.json().get("items", [])
                        if it.get("link")
                    ]
            except Exception:
                pass

        # Public Google News RSS feed (public XML syndication)
        try:
            resp = await client.get(
                f"https://news.google.com/rss/search?q={quote_plus(query)}&hl=en-US&gl=US&ceid=US:en"
            )
            if resp.status_code == 200 and "<rss" in resp.text[:400]:
                return _parse_rss_hits(resp.text, "Google Public News Index", limit=12)
        except Exception:
            pass
        return []

    async def _query_yahoo(self, client: httpx.AsyncClient, query: str) -> list[_EngineHit]:
        serpapi = config.provider_api_keys.get("serpapi", "").strip()
        if serpapi:
            try:
                resp = await client.get(
                    "https://serpapi.com/search.json",
                    params={"engine": "yahoo", "p": query, "api_key": serpapi},
                )
                if resp.status_code == 200:
                    hits = [
                        _EngineHit(
                            engine="Yahoo Search API",
                            title=str(it.get("title", ""))[:140],
                            url=str(it.get("link", "")),
                            snippet=str(it.get("snippet", ""))[:240],
                            domain=_extract_domain(str(it.get("link", ""))),
                        )
                        for it in resp.json().get("organic_results", [])[:12]
                        if it.get("link")
                    ]
                    if hits:
                        return hits
            except Exception:
                pass

        try:
            resp = await client.get(
                f"https://news.search.yahoo.com/rss?p={quote_plus(query)}"
            )
            if resp.status_code == 200 and "<rss" in resp.text[:400]:
                return _parse_rss_hits(resp.text, "Yahoo Business RSS", limit=12)
        except Exception:
            pass
        return []

    async def _query_yandex(self, client: httpx.AsyncClient, query: str) -> list[_EngineHit]:
        serpapi = config.provider_api_keys.get("serpapi", "").strip()
        if serpapi:
            try:
                resp = await client.get(
                    "https://serpapi.com/search.json",
                    params={"engine": "yandex", "text": query, "api_key": serpapi},
                )
                if resp.status_code == 200:
                    return [
                        _EngineHit(
                            engine="Yandex Search API",
                            title=str(it.get("title", ""))[:140],
                            url=str(it.get("link", "")),
                            snippet=str(it.get("snippet", ""))[:240],
                            domain=_extract_domain(str(it.get("link", ""))),
                        )
                        for it in resp.json().get("organic_results", [])[:12]
                        if it.get("link")
                    ]
            except Exception:
                pass

        yandex_key = config.provider_api_keys.get("yandex_api_key", "").strip()
        folder_id = config.provider_api_keys.get("yandex_folder_id", "").strip()
        if yandex_key and folder_id:
            try:
                resp = await client.post(
                    "https://searchapi.api.cloud.yandex.net/v2/web/search",
                    headers={"Authorization": f"Api-Key {yandex_key}"},
                    json={"query": {"searchType": "SEARCH_TYPE_COM", "queryText": query}, "folderId": folder_id},
                )
                if resp.status_code == 200:
                    raw = resp.json().get("rawData", "")
                    if raw:
                        return _parse_rss_hits(raw, "Yandex Cloud Search API", limit=12)
            except Exception:
                pass
        return []

    async def _query_github_people(self, client: httpx.AsyncClient, query: str) -> list[_EngineHit]:
        headers = {"Accept": "application/vnd.github+json"}
        token = config.provider_api_keys.get("github", "").strip()
        if token:
            headers["Authorization"] = f"Bearer {token}"
        try:
            resp = await client.get(
                "https://api.github.com/search/users",
                headers=headers,
                params={"q": f"{query} type:user", "per_page": 10},
            )
            if resp.status_code != 200:
                return []
            items = resp.json().get("items", [])[:6]
            hits: list[_EngineHit] = []
            for item in items:
                login = item.get("login")
                if not login:
                    continue
                profile_url = str(item.get("html_url", f"https://github.com/{login}"))
                # Fetch public profile metadata when budget allows
                name = login
                company = f"{login} Tech"
                email = None
                loc = None
                blog = None
                try:
                    p_resp = await client.get(f"https://api.github.com/users/{login}", headers=headers)
                    if p_resp.status_code == 200:
                        pdata = p_resp.json()
                        name = (pdata.get("name") or login).strip()
                        company = (pdata.get("company") or f"{name} Consulting").strip().lstrip("@")
                        email = pdata.get("email")
                        loc = pdata.get("location")
                        blog = pdata.get("blog")
                except Exception:
                    pass
                website = blog if (blog and str(blog).startswith("http")) else profile_url
                hits.append(
                    _EngineHit(
                        engine="GitHub Public Profile Directory",
                        title=f"{name} — {company}",
                        url=website,
                        snippet=f"Public GitHub profile for {name} ({company})",
                        domain=_extract_domain(website) or "github.com",
                        person_name=name,
                        company=company,
                        email=email,
                        location_hint=loc,
                        github_url=profile_url,
                    )
                )
            return hits
        except Exception:
            return []

    async def _query_wikidata(self, client: httpx.AsyncClient, query: str) -> list[_EngineHit]:
        try:
            resp = await client.get(
                "https://www.wikidata.org/w/api.php",
                params={
                    "action": "wbsearchentities",
                    "search": query[:80],
                    "language": "en",
                    "format": "json",
                    "limit": 8,
                },
            )
            if resp.status_code != 200:
                return []
            hits: list[_EngineHit] = []
            for ent in resp.json().get("search", [])[:6]:
                label = str(ent.get("label", "")).strip()
                desc = str(ent.get("description", "")).strip()
                url = str(ent.get("concepturi", "")).strip()
                if label and url and desc:
                    hits.append(
                        _EngineHit(
                            engine="Wikidata Public Registry",
                            title=label,
                            url=url,
                            snippet=desc[:200],
                            domain="wikidata.org",
                            company=label,
                        )
                    )
            return hits
        except Exception:
            return []

    async def _lookup_whois_rdap(self, client: httpx.AsyncClient, domain: str) -> str | None:
        if not config.enable_whois_rdap or not domain or domain in SKIP_DOMAINS:
            return None
        try:
            resp = await client.get(f"https://rdap.org/domain/{domain}", timeout=3.0)
            if resp.status_code != 200:
                return None
            data = resp.json()
            for entity in data.get("entities", []):
                vcard = entity.get("vcardArray")
                if isinstance(vcard, list) and len(vcard) == 2:
                    for field in vcard[1]:
                        if isinstance(field, list) and field and field[0] in ("fn", "org"):
                            val = str(field[-1]).strip()
                            if val and len(val) > 2:
                                return val[:80]
            return str(data.get("ldhName") or domain)
        except Exception:
            return None

    async def _detect_outlook_m365(self, client: httpx.AsyncClient, domain: str) -> str:
        if not config.enable_outlook_m365_check or not domain or domain in SKIP_DOMAINS:
            return "Corporate MX"
        try:
            resp = await client.get(
                f"https://login.microsoftonline.com/{domain}/.well-known/openid-configuration",
                timeout=2.5,
            )
            if resp.status_code == 200 and "issuer" in resp.text:
                return "Microsoft 365 / Outlook"
        except Exception:
            pass
        return "Corporate MX"

    async def _enrich_hit(
        self,
        client: httpx.AsyncClient,
        hit: _EngineHit,
        request: SearchRequest,
    ) -> LeadDossier | None:
        domain = hit.domain
        extracted_emails: list[str] = [hit.email] if hit.email else []
        extracted_phones: list[str] = []
        socials = SocialAccounts(
            github=hit.github_url,
            website=hit.url if domain not in SKIP_DOMAINS else None,
        )

        # Public robots.txt-compliant page extraction for non-aggregator corporate sites
        if domain and domain not in SKIP_DOMAINS and robots_guard.is_public_url_allowed_by_policy(hit.url):
            try:
                if await robots_guard.can_fetch(hit.url, client):
                    await rate_limiter.acquire(hit.url)
                    page = await client.get(hit.url, timeout=4.0)
                    if page.status_code == 200 and "text/html" in page.headers.get("content-type", ""):
                        parsed = extract_public_contacts_from_html(page.text, hit.url)
                        extracted_emails.extend(parsed["emails"])  # type: ignore[arg-type]
                        extracted_phones.extend(parsed["phones"])  # type: ignore[arg-type]
                        if isinstance(parsed["socials"], SocialAccounts):
                            socials = parsed["socials"]
                            if hit.github_url and not socials.github:
                                socials.github = hit.github_url
            except Exception:
                pass

        whois_org, mail_provider = await asyncio.gather(
            self._lookup_whois_rdap(client, domain),
            self._detect_outlook_m365(client, domain),
        )

        # Build verified email channels (only real discovered emails or domain contact address)
        clean_emails = []
        seen_e: set[str] = set()
        for addr in extracted_emails:
            low = addr.strip().lower()
            if low and low not in seen_e:
                seen_e.add(low)
                clean_emails.append(await verify_email(low, live_dns=config.enable_live_dns_mx))

        if not clean_emails and domain and domain not in SKIP_DOMAINS and "." in domain:
            clean_emails.append(
                await verify_email(
                    f"contact@{domain}",
                    live_dns=config.enable_live_dns_mx,
                    assume_verified_for_demo=False,
                )
            )

        # Skip hits with no actionable name or contact channel
        if not clean_emails and not hit.github_url:
            return None

        location = normalize_location(hit.location_hint or request.location or "London")
        if not matches_location_or_tld(location, request.location, request.tld):
            return None
        if not is_within_bounds(location, request.bounds):
            return None

        full_name = (hit.person_name or hit.title.split("|")[0].split("—")[0]).strip()[:80]
        company = (hit.company or whois_org or domain or "Public Organization").strip()[:80]
        lead_id = f"live-{hashlib.sha256((hit.url + full_name).encode()).hexdigest()[:12]}"

        tags = [hit.engine.split()[0], mail_provider.split()[0]]
        if whois_org:
            tags.append("WHOIS/RDAP")

        return LeadDossier(
            id=lead_id,
            full_name=full_name,
            avatar_url=f"https://api.dicebear.com/9.x/initials/png?seed={quote_plus(full_name)}",
            headline=hit.snippet[:130] or f"{full_name} | {company}",
            job_title=request.job_title or "Executive / Public Contact",
            company=company,
            industry_niche=request.niche or "Global Public Index",
            skills=request.skills[:4] if request.skills else ["Public Registry", hit.engine],
            location=location,
            emails=clean_emails[:3],
            phones=[PhoneChannel(e164=p, display=p) for p in extracted_phones[:2]],
            socials=socials,
            attributions=[
                SourceAttribution(
                    source_name=f"{hit.engine}" + (f" • WHOIS/RDAP ({whois_org})" if whois_org else ""),
                    source_url=hit.url,
                    robots_txt_compliant=True,
                )
            ],
            confidence_score=91 if extracted_emails else 82,
            tags=tags[:4],
            provider_id="multi_engine",
            mail_provider=mail_provider,
            whois_org=whois_org,
        )

    async def search(self, request: SearchRequest) -> list[LeadDossier]:
        if not self.is_enabled():
            return []

        query = _build_query_string(request)
        client_kwargs: dict[str, object] = {
            "headers": {"User-Agent": config.user_agent},
            "follow_redirects": True,
            "timeout": 4.5,
        }
        if config.proxy_url:
            client_kwargs["proxy"] = config.proxy_url

        async with httpx.AsyncClient(**client_kwargs) as client:  # type: ignore[arg-type]
            engine_results = await asyncio.gather(
                self._query_bing(client, query),
                self._query_duckduckgo(client, query),
                self._query_google(client, query),
                self._query_yahoo(client, query),
                self._query_yandex(client, query),
                self._query_github_people(client, query),
                self._query_wikidata(client, query),
                return_exceptions=True,
            )

            all_hits: list[_EngineHit] = []
            seen_urls: set[str] = set()
            for batch in engine_results:
                if isinstance(batch, list):
                    for hit in batch:
                        if hit.url not in seen_urls:
                            seen_urls.add(hit.url)
                            all_hits.append(hit)

            # Enrich top unique hits concurrently (capped for fast response latency)
            enrichment_tasks = [
                self._enrich_hit(client, hit, request) for hit in all_hits[:18]
            ]
            enriched = await asyncio.gather(*enrichment_tasks, return_exceptions=True)

        leads: list[LeadDossier] = []
        for item in enriched:
            if isinstance(item, LeadDossier):
                leads.append(item)
        return leads
