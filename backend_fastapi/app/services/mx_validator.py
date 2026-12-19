from __future__ import annotations

import asyncio
import re

import dns.resolver

from app.config import config
from app.models.schemas import EmailChannel, EmailTier

EMAIL_REGEX = re.compile(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$"
)

ROLE_LOCAL_PARTS = {
    "info",
    "sales",
    "contact",
    "hello",
    "support",
    "admin",
    "office",
    "team",
    "press",
    "media",
    "partnerships",
    "export",
    "logistics",
    "ir",
    "invest",
    "careers",
    "billing",
    "legal",
}

WEBMAIL_DOMAINS = {
    "gmail.com",
    "yahoo.com",
    "outlook.com",
    "hotmail.com",
    "icloud.com",
    "proton.me",
    "protonmail.com",
    "aol.com",
    "live.com",
    "qq.com",
    "163.com",
}


def classify_email_tier(address: str) -> EmailTier:
    local, _, domain = address.lower().partition("@")
    if domain in WEBMAIL_DOMAINS:
        return EmailTier.TIER_3_WEBMAIL
    normalized_local = local.split("+")[0].strip()
    if normalized_local in ROLE_LOCAL_PARTS:
        return EmailTier.TIER_2_ROLE
    return EmailTier.TIER_1_DIRECT


def is_valid_email_syntax(address: str) -> bool:
    return bool(EMAIL_REGEX.match(address.strip()))


def _sync_mx_lookup(domain: str) -> list[str]:
    resolver = dns.resolver.Resolver()
    resolver.lifetime = 2.5
    resolver.timeout = 2.0
    answers = resolver.resolve(domain, "MX")
    return sorted(str(rdata.exchange).rstrip(".") for rdata in answers)


async def verify_email(
    address: str,
    *,
    live_dns: bool | None = None,
    assume_verified_for_demo: bool = False,
) -> EmailChannel:
    cleaned = address.strip().lower()
    syntax_ok = is_valid_email_syntax(cleaned)
    tier = classify_email_tier(cleaned) if syntax_ok else EmailTier.TIER_3_WEBMAIL

    if not syntax_ok:
        return EmailChannel(
            address=cleaned,
            tier=tier,
            syntax_valid=False,
            mx_verified=False,
            mx_hosts=[],
            verification_status="invalid_syntax",
        )

    domain = cleaned.split("@", 1)[1]
    use_live = config.enable_live_dns_mx if live_dns is None else live_dns

    if use_live:
        try:
            mx_hosts = await asyncio.to_thread(_sync_mx_lookup, domain)
            return EmailChannel(
                address=cleaned,
                tier=tier,
                syntax_valid=True,
                mx_verified=len(mx_hosts) > 0,
                mx_hosts=mx_hosts[:3],
                verification_status="mx_verified" if mx_hosts else "no_mx_record",
            )
        except Exception:
            return EmailChannel(
                address=cleaned,
                tier=tier,
                syntax_valid=True,
                mx_verified=False,
                mx_hosts=[],
                verification_status="mx_lookup_failed",
            )

    if assume_verified_for_demo:
        return EmailChannel(
            address=cleaned,
            tier=tier,
            syntax_valid=True,
            mx_verified=True,
            mx_hosts=[f"mx1.{domain}", f"mx2.{domain}"],
            verification_status="mx_verified",
        )

    return EmailChannel(
        address=cleaned,
        tier=tier,
        syntax_valid=True,
        mx_verified=False,
        mx_hosts=[],
        verification_status="syntax_verified_mx_deferred",
    )
