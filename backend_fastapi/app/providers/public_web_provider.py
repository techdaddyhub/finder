from __future__ import annotations

import hashlib
from urllib.parse import urlparse

import httpx

from app.config import config
from app.models.schemas import (
    LeadDossier,
    PhoneChannel,
    SearchRequest,
    SocialAccounts,
    SourceAttribution,
)
from app.providers.base import SearchProvider
from app.services.compliance import rate_limiter, robots_guard
from app.services.geocoder import normalize_location
from app.services.mx_validator import verify_email
from app.services.social_extractor import extract_public_contacts_from_html


class PublicWebEnricherProvider(SearchProvider):
    """
    Strictly public-page contact enricher.
    Respects robots.txt, enforces per-domain rate limits, and extracts only
    publicly published business contact pages & schema.org metadata.
    """

    provider_id = "public_web"
    display_name = "Public Business Web Enricher (robots.txt Compliant)"

    def is_enabled(self) -> bool:
        return True

    async def search(self, request: SearchRequest) -> list[LeadDossier]:
        url = request.public_url_to_enrich
        if not url:
            return []

        if not robots_guard.is_public_url_allowed_by_policy(url):
            return []

        client_kwargs: dict[str, object] = {
            "headers": {"User-Agent": config.user_agent},
            "follow_redirects": True,
            "timeout": 8.0,
        }
        if config.proxy_url:
            client_kwargs["proxy"] = config.proxy_url

        async with httpx.AsyncClient(**client_kwargs) as client:  # type: ignore[arg-type]
            allowed = await robots_guard.can_fetch(url, client)
            if not allowed:
                return []

            await rate_limiter.acquire(url)
            try:
                response = await client.get(url)
                if response.status_code != 200 or "text/html" not in response.headers.get("content-type", ""):
                    return []
            except Exception:
                return []

        extracted = extract_public_contacts_from_html(response.text, url)
        domain = urlparse(url).netloc.replace("www.", "")
        emails = [await verify_email(addr) for addr in extracted["emails"]]  # type: ignore[arg-type]
        phones = [
            PhoneChannel(e164=p, display=p)
            for p in extracted["phones"]  # type: ignore[arg-type]
        ]

        lead_id = f"web-{hashlib.sha256(url.encode()).hexdigest()[:10]}"
        location = normalize_location(request.location or "London")

        return [
            LeadDossier(
                id=lead_id,
                full_name=str(extracted["name"])[:90],
                avatar_url=f"https://api.dicebear.com/9.x/initials/png?seed={domain}",
                headline=f"Public Business Contact Page — {domain}",
                job_title=request.job_title or "Public Organization Contact",
                company=domain,
                industry_niche=request.niche or "Public Web Directory",
                skills=request.skills,
                location=location,
                emails=emails,
                phones=phones,
                socials=extracted["socials"] if isinstance(extracted["socials"], SocialAccounts) else SocialAccounts(website=url),
                attributions=[
                    SourceAttribution(
                        source_name=f"Public Website ({domain})",
                        source_url=url,
                        robots_txt_compliant=True,
                    )
                ],
                confidence_score=86 if emails else 70,
                tags=["Public-Web", "Robots-Verified"],
                provider_id=self.provider_id,
            )
        ]
