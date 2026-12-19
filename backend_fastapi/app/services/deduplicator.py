from __future__ import annotations

from app.models.schemas import LeadDossier, SocialAccounts


def _canonical_key(lead: LeadDossier) -> str:
    if lead.emails:
        return f"email:{lead.emails[0].address.strip().lower()}"
    return f"person:{lead.full_name.strip().lower()}::{lead.company.strip().lower()}"


def _merge_socials(primary: SocialAccounts, secondary: SocialAccounts) -> SocialAccounts:
    merged = primary.model_dump()
    for field_name, val in secondary.model_dump().items():
        if not merged.get(field_name) and val:
            merged[field_name] = val
    return SocialAccounts(**merged)


def deduplicate_leads(leads: list[LeadDossier]) -> list[LeadDossier]:
    """Deduplicates leads across multiple providers and merges verified fields."""
    by_key: dict[str, LeadDossier] = {}

    for lead in leads:
        key = _canonical_key(lead)
        existing = by_key.get(key)
        if existing is None:
            by_key[key] = lead
            continue

        # Merge emails without duplicates
        existing_addrs = {e.address.lower() for e in existing.emails}
        merged_emails = list(existing.emails)
        for email in lead.emails:
            if email.address.lower() not in existing_addrs:
                merged_emails.append(email)
                existing_addrs.add(email.address.lower())

        # Merge phones without duplicates
        existing_phones = {p.e164 for p in existing.phones}
        merged_phones = list(existing.phones)
        for phone in lead.phones:
            if phone.e164 not in existing_phones:
                merged_phones.append(phone)
                existing_phones.add(phone.e164)

        # Merge attributions
        existing_urls = {a.source_url for a in existing.attributions}
        merged_attributions = list(existing.attributions)
        for attr in lead.attributions:
            if attr.source_url not in existing_urls:
                merged_attributions.append(attr)
                existing_urls.add(attr.source_url)

        merged_skills = sorted({*existing.skills, *lead.skills})
        merged_tags = sorted({*existing.tags, *lead.tags})

        by_key[key] = existing.model_copy(
            update={
                "emails": merged_emails,
                "phones": merged_phones,
                "socials": _merge_socials(existing.socials, lead.socials),
                "attributions": merged_attributions,
                "skills": merged_skills,
                "tags": merged_tags,
                "confidence_score": max(existing.confidence_score, lead.confidence_score),
            }
        )

    return sorted(by_key.values(), key=lambda l: l.confidence_score, reverse=True)
