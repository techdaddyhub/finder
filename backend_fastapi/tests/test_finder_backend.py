from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.models.schemas import EmailTier, LeadDossier
from app.services.compliance import robots_guard
from app.services.deduplicator import deduplicate_leads
from app.services.mx_validator import classify_email_tier, verify_email
from app.services.social_extractor import extract_public_contacts_from_html

client = TestClient(app)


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


def test_multi_facet_search_and_geo_bounds() -> None:
    # Filter by Wine & Beverage preset + .fr TLD
    resp = client.post(
        "/api/v1/search",
        json={"preset_id": "wine_beverage", "tld": ".fr"},
    )
    assert resp.status_code == 200
    body = resp.json()
    assert body["total_found"] == 1
    lead = body["leads"][0]
    assert lead["full_name"] == "Camille Laurent"
    assert lead["location"]["country_code"] == "FR"
    assert lead["socials"]["wechat"] == "valmont_bordeaux_export"

    # Filter by map bounding box covering Europe only
    eu_resp = client.post(
        "/api/v1/search",
        json={"bounds": {"north": 56.0, "south": 43.0, "east": 16.0, "west": -2.0}},
    )
    assert eu_resp.status_code == 200
    eu_leads = eu_resp.json()["leads"]
    assert len(eu_leads) >= 4
    assert all(43.0 <= l["location"]["lat"] <= 56.0 for l in eu_leads)

    # Filter by WeChat social platform
    wechat_resp = client.post(
        "/api/v1/search",
        json={"social_platforms": ["wechat"]},
    )
    assert wechat_resp.status_code == 200
    assert all(l["socials"]["wechat"] for l in wechat_resp.json()["leads"])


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
    resp = client.post("/api/v1/search", json={"limit": 5})
    raw_leads = resp.json()["leads"]
    models = [LeadDossier(**l) for l in raw_leads]
    # Duplicate first lead with extra tag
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
        assert len(lead_events) >= 2
        assert events[-1]["total_found"] == len(lead_events)
