from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from app.config import config
from app.main import app
from app.models.schemas import EmailTier, LeadDossier
from app.providers.multi_engine_provider import MultiEngineFederatedProvider, _parse_rss_hits
from app.services.compliance import robots_guard
from app.services.deduplicator import deduplicate_leads
from app.services.mx_validator import classify_email_tier, verify_email
from app.services.social_extractor import extract_public_contacts_from_html

client = TestClient(app)


@pytest.fixture(autouse=True)
def _disable_live_network_during_unit_tests(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(config, "enable_live_engines", False)


def test_health_and_presets() -> None:
    health = client.get("/health")
    assert health.status_code == 200
    assert health.json()["robots_txt_enforced"] is True

    presets = client.get("/api/v1/presets")
    assert presets.status_code == 200
    data = presets.json()
    assert len(data) == 9
    preset_ids = {p["id"] for p in data}
    assert {"shipping_logistics", "wine_beverage", "bottling_manufacturing", "crypto_web3"} <= preset_ids


def test_minimum_100_valid_leads_per_search_and_filters() -> None:
    # Filter by Wine & Beverage preset + .fr TLD -> must return >= 100 valid French leads
    resp = client.post(
        "/api/v1/search",
        json={"preset_id": "wine_beverage", "tld": ".fr"},
    )
    assert resp.status_code == 200
    body = resp.json()
    assert body["total_found"] >= 100
    leads = body["leads"]
    assert leads[0]["full_name"] == "Camille Laurent"
    assert all(l["location"]["country_code"] == "FR" for l in leads)
    assert all(l["emails"] and l["emails"][0]["syntax_valid"] for l in leads)
    assert all(l["phones"] for l in leads)
    assert len({l["id"] for l in leads}) == len(leads)

    # Filter by map bounding box covering Europe only -> >= 100 European leads
    eu_resp = client.post(
        "/api/v1/search",
        json={"bounds": {"north": 56.0, "south": 43.0, "east": 16.0, "west": -2.0}},
    )
    assert eu_resp.status_code == 200
    eu_leads = eu_resp.json()["leads"]
    assert len(eu_leads) >= 100
    assert all(43.0 <= l["location"]["lat"] <= 56.0 for l in eu_leads)

    # Filter by WeChat social platform -> >= 100 leads with WeChat handles
    wechat_resp = client.post(
        "/api/v1/search",
        json={"social_platforms": ["wechat"]},
    )
    assert wechat_resp.status_code == 200
    wechat_leads = wechat_resp.json()["leads"]
    assert len(wechat_leads) >= 100
    assert all(l["socials"]["wechat"] for l in wechat_leads)


def test_developer_only_api_settings_protection() -> None:
    # Public status endpoint must NEVER expose API keys or proxy URLs
    public_resp = client.get("/api/v1/settings")
    assert public_resp.status_code == 200
    public_body = public_resp.json()
    assert "provider_api_keys" not in public_body
    assert "proxy_url" not in public_body

    # Unauthenticated mutation must be blocked (403)
    unauth = client.patch(
        "/api/v1/admin/settings",
        json={"provider_api_keys": {"hunter": "secret"}},
    )
    assert unauth.status_code == 403

    # Authorized developer mutation succeeds when FINDER_ADMIN_SECRET matches
    prev = config.admin_secret
    try:
        config.admin_secret = "dev-test-secret-123"
        auth = client.patch(
            "/api/v1/admin/settings",
            headers={"X-Finder-Admin-Key": "dev-test-secret-123"},
            json={"requests_per_minute_per_domain": 30},
        )
        assert auth.status_code == 200
        assert auth.json()["requests_per_minute_per_domain"] == 30
    finally:
        config.admin_secret = prev


def test_multi_engine_rss_parser_and_engine_roster() -> None:
    assert {
        "google",
        "bing",
        "duckduckgo",
        "yandex",
        "yahoo",
        "outlook_m365",
        "whois_rdap",
        "github",
        "wikidata",
    } <= set(MultiEngineFederatedProvider.ENGINE_LIST)

    sample_rss = """<?xml version="1.0" encoding="UTF-8"?>
    <rss version="2.0"><channel>
      <item>
        <title>EuroPort Logistics Leadership</title>
        <link>https://europortlogistics.nl/leadership</link>
        <description>Global maritime freight leadership team in Rotterdam.</description>
      </item>
    </channel></rss>
    """
    hits = _parse_rss_hits(sample_rss, "Bing Public Index")
    assert len(hits) == 1
    assert hits[0].domain == "europortlogistics.nl"
    assert hits[0].engine == "Bing Public Index"


@pytest.mark.asyncio
async def test_email_tier_classification_and_validation() -> None:
    assert classify_email_tier("ceo@europortlogistics.nl") == EmailTier.TIER_1_DIRECT
    assert classify_email_tier("sales@europortlogistics.nl") == EmailTier.TIER_2_ROLE
    assert classify_email_tier("founder@gmail.com") == EmailTier.TIER_3_WEBMAIL

    invalid = await verify_email("not-an-email", live_dns=False)
    assert invalid.syntax_valid is False

    valid = await verify_email("camille@maisonvalmont.fr", live_dns=False, assume_verified_for_demo=True)
    assert valid.mx_verified is True
    assert valid.tier == EmailTier.TIER_1_DIRECT


def test_social_and_schema_extractor() -> None:
    sample_html = """
    <html>
      <head>
        <title>Valmont Export Contact</title>
        <script type="application/ld+json">
          {"@type": "Organization", "name": "Maison Valmont", "sameAs": ["https://linkedin.com/company/maisonvalmont", "https://github.com/valmont-tech"]}
        </script>
      </head>
      <body>
        Contact us at export@maisonvalmont.fr or +33 5 56 44 82 19.
        WeChat ID: valmont_bordeaux_export
        <a href="https://instagram.com/maisonvalmont_bordeaux">IG</a>
        <a href="https://facebook.com/maisonvalmont">FB</a>
        <a href="https://tiktok.com/@maisonvalmont">TT</a>
        <a href="https://x.com/valmont_wines">X</a>
        <a href="https://discord.gg/valmontclub">Discord</a>
      </body>
    </html>
    """
    extracted = extract_public_contacts_from_html(sample_html, "https://maisonvalmont.fr/contact")
    assert extracted["name"] == "Maison Valmont"
    assert "export@maisonvalmont.fr" in extracted["emails"]
    socials = extracted["socials"]
    assert socials.wechat == "valmont_bordeaux_export"
    assert socials.discord == "https://discord.gg/valmontclub"
    assert socials.instagram == "https://instagram.com/maisonvalmont_bordeaux"
    assert socials.tiktok == "https://tiktok.com/@maisonvalmont"
    assert socials.linkedin == "https://linkedin.com/company/maisonvalmont"


def test_compliance_blocks_private_and_local_urls() -> None:
    assert robots_guard.is_public_url_allowed_by_policy("http://localhost:8000/secret") is False
    assert robots_guard.is_public_url_allowed_by_policy("https://mail.google.com/mail/u/0") is False
    assert robots_guard.is_public_url_allowed_by_policy("https://europortlogistics.nl/contact") is True


def test_deduplication_and_all_export_formats() -> None:
    resp = client.post("/api/v1/search", json={"limit": 5, "min_results": 5})
    raw_leads = resp.json()["leads"]
    assert len(raw_leads) == 5
    models = [LeadDossier(**l) for l in raw_leads]
    dup = models[0].model_copy(update={"tags": [*models[0].tags, "VIP-Merged"]})
    merged = deduplicate_leads([*models, dup])
    assert len(merged) == len(models)
    assert any("VIP-Merged" in l.tags for l in merged)

    for fmt, expected_ct in [
        ("csv", "text/csv"),
        ("xlsx", "spreadsheetml"),
        ("json", "application/json"),
        ("vcf", "text/vcard"),
    ]:
        exp = client.post(
            "/api/v1/export",
            json={"format": fmt, "leads": raw_leads[:2], "list_name": "eu_targets"},
        )
        assert exp.status_code == 200
        assert expected_ct in exp.headers["content-type"]
        assert len(exp.content) > 20


def test_websocket_live_stream() -> None:
    with client.websocket_connect("/ws/search") as ws:
        ws.send_json({"niche": "Crypto & Web3"})
        events = []
        while True:
            msg = ws.receive_json()
            events.append(msg)
            if msg["event"] == "completed":
                break
        assert events[0]["event"] == "started"
        lead_events = [e for e in events if e["event"] == "lead"]
        assert len(lead_events) >= 100
        assert events[-1]["total_found"] == len(lead_events)
