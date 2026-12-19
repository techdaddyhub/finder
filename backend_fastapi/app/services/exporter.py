from __future__ import annotations

import csv
import io
import json
from openpyxl import Workbook

from app.models.schemas import LeadDossier

EXPORT_HEADERS = [
    "Full Name",
    "Job Title",
    "Company",
    "Industry / Niche",
    "City",
    "Country",
    "Latitude",
    "Longitude",
    "Primary Email",
    "Email Tier",
    "MX Verified",
    "Phone (E.164)",
    "LinkedIn",
    "X / Twitter",
    "Instagram",
    "Facebook",
    "WeChat",
    "TikTok",
    "Discord",
    "Website",
    "Confidence (%)",
    "Source Attribution URL",
]


def _lead_to_row(lead: LeadDossier) -> list[object]:
    primary_email = lead.emails[0] if lead.emails else None
    primary_phone = lead.phones[0] if lead.phones else None
    source_url = lead.attributions[0].source_url if lead.attributions else ""
    return [
        lead.full_name,
        lead.job_title,
        lead.company,
        lead.industry_niche,
        lead.location.city,
        lead.location.country,
        lead.location.lat,
        lead.location.lng,
        primary_email.address if primary_email else "",
        primary_email.tier.value if primary_email else "",
        "Yes" if (primary_email and primary_email.mx_verified) else "No",
        primary_phone.e164 if primary_phone else "",
        lead.socials.linkedin or "",
        lead.socials.x_twitter or "",
        lead.socials.instagram or "",
        lead.socials.facebook or "",
        lead.socials.wechat or "",
        lead.socials.tiktok or "",
        lead.socials.discord or "",
        lead.socials.website or "",
        lead.confidence_score,
        source_url,
    ]


def export_csv(leads: list[LeadDossier]) -> bytes:
    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(EXPORT_HEADERS)
    for lead in leads:
        writer.writerow(_lead_to_row(lead))
    return buf.getvalue().encode("utf-8")


def export_xlsx(leads: list[LeadDossier], sheet_name: str = "Finder Leads") -> bytes:
    wb = Workbook()
    ws = wb.active
    ws.title = sheet_name[:31]
    ws.append(EXPORT_HEADERS)
    for lead in leads:
        ws.append(_lead_to_row(lead))
    out = io.BytesIO()
    wb.save(out)
    return out.getvalue()


def export_json(leads: list[LeadDossier]) -> bytes:
    payload = [lead.model_dump(mode="json") for lead in leads]
    return json.dumps(payload, indent=2).encode("utf-8")


def export_vcard(leads: list[LeadDossier]) -> bytes:
    blocks: list[str] = []
    for lead in leads:
        lines = [
            "BEGIN:VCARD",
            "VERSION:3.0",
            f"FN:{lead.full_name}",
            f"ORG:{lead.company}",
            f"TITLE:{lead.job_title}",
            f"ADR;TYPE=WORK:;;{lead.location.office_address or ''};{lead.location.city};{lead.location.state_region or ''};;{lead.location.country}",
        ]
        for email in lead.emails:
            lines.append(f"EMAIL;TYPE=WORK:{email.address}")
        for phone in lead.phones:
            lines.append(f"TEL;TYPE=WORK:{phone.e164}")
        if lead.socials.website:
            lines.append(f"URL:{lead.socials.website}")
        note_parts = [f"Niche: {lead.industry_niche}", f"Confidence: {lead.confidence_score}%"]
        if lead.socials.wechat:
            note_parts.append(f"WeChat: {lead.socials.wechat}")
        if lead.socials.discord:
            note_parts.append(f"Discord: {lead.socials.discord}")
        if lead.attributions:
            note_parts.append(f"Source: {lead.attributions[0].source_url}")
        lines.append(f"NOTE:{' | '.join(note_parts)}")
        lines.append("END:VCARD")
        blocks.append("\r\n".join(lines))
    return ("\r\n".join(blocks) + "\r\n").encode("utf-8")
