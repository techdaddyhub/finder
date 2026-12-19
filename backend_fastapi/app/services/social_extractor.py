from __future__ import annotations

import json
import re
from bs4 import BeautifulSoup

from app.models.schemas import SocialAccounts

EMAIL_FINDER = re.compile(r"[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}")
PHONE_FINDER = re.compile(r"(?:\+\d{1,3}[\s.-]?)?(?:\(?\d{2,4}\)?[\s.-]?)\d{3,4}[\s.-]?\d{3,4}")

SOCIAL_PATTERNS: dict[str, re.Pattern[str]] = {
    "facebook": re.compile(r"https?://(?:www\.)?(?:facebook|fb)\.com/[a-zA-Z0-9._-]+/?", re.I),
    "instagram": re.compile(r"https?://(?:www\.)?instagram\.com/[a-zA-Z0-9._-]+/?", re.I),
    "tiktok": re.compile(r"https?://(?:www\.)?tiktok\.com/@[a-zA-Z0-9._-]+/?", re.I),
    "x_twitter": re.compile(r"https?://(?:www\.)?(?:twitter|x)\.com/[a-zA-Z0-9_]+/?", re.I),
    "discord": re.compile(r"(?:https?://(?:www\.)?(?:discord\.gg|discord\.com/invite)/[a-zA-Z0-9-]+|discord:\s*[a-zA-Z0-9_.-]{3,32})", re.I),
    "wechat": re.compile(r"(?:wechat(?:\s*id)?|weixin)\s*[:#-]?\s*([a-zA-Z0-9_-]{4,30})", re.I),
    "linkedin": re.compile(r"https?://(?:www\.)?linkedin\.com/(?:in|company)/[a-zA-Z0-9._-]+/?", re.I),
    "github": re.compile(r"https?://(?:www\.)?github\.com/[a-zA-Z0-9_-]+/?", re.I),
    "youtube": re.compile(r"https?://(?:www\.)?(?:youtube\.com/(?:@|channel/|c/)[a-zA-Z0-9._-]+|youtu\.be/[a-zA-Z0-9_-]+)", re.I),
}


def extract_public_contacts_from_html(html: str, source_url: str) -> dict[str, object]:
    """Extracts publicly listed emails, phones, schema.org JSON-LD, and social URLs."""
    soup = BeautifulSoup(html, "html.parser")
    text = soup.get_text(" ", strip=True)
    raw_links = [a.get("href", "") for a in soup.find_all("a", href=True)]
    combined = "\n".join([text, *raw_links])

    # Parse JSON-LD structured data (schema.org Person / Organization)
    json_ld_name: str | None = None
    json_ld_same_as: list[str] = []
    for script in soup.find_all("script", type="application/ld+json"):
        try:
            payload = json.loads(script.string or "{}")
            items = payload if isinstance(payload, list) else [payload]
            for item in items:
                if isinstance(item, dict):
                    if not json_ld_name and isinstance(item.get("name"), str):
                        json_ld_name = item["name"]
                    same_as = item.get("sameAs")
                    if isinstance(same_as, list):
                        json_ld_same_as.extend(str(x) for x in same_as)
                    elif isinstance(same_as, str):
                        json_ld_same_as.append(same_as)
        except Exception:
            continue

    combined_with_schema = "\n".join([combined, *json_ld_same_as])

    emails = sorted({
        m.group(0).lower()
        for m in EMAIL_FINDER.finditer(combined_with_schema)
        if not m.group(0).lower().endswith((".png", ".jpg", ".svg", ".webp"))
    })

    phones = sorted({m.group(0).strip() for m in PHONE_FINDER.finditer(text) if len(re.sub(r"\D", "", m.group(0))) >= 9})[:3]

    socials_data: dict[str, str | None] = {"website": source_url}
    for key, pattern in SOCIAL_PATTERNS.items():
        match = pattern.search(combined_with_schema)
        if match:
            if key == "wechat" and match.lastindex:
                socials_data[key] = match.group(1)
            else:
                socials_data[key] = match.group(0).rstrip("/")

    title_tag = soup.title.string.strip() if soup.title and soup.title.string else None

    return {
        "name": json_ld_name or title_tag or source_url,
        "emails": emails[:5],
        "phones": phones,
        "socials": SocialAccounts(**socials_data),
    }


def extract_socials_from_text(text: str) -> SocialAccounts:
    found: dict[str, str | None] = {}
    for key, pattern in SOCIAL_PATTERNS.items():
        match = pattern.search(text)
        if match:
            found[key] = match.group(1) if (key == "wechat" and match.lastindex) else match.group(0).rstrip("/")
    return SocialAccounts(**found)
