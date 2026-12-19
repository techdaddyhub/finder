from __future__ import annotations

from datetime import datetime, timezone
from enum import Enum
from typing import Any

from pydantic import BaseModel, Field


class SearchMode(str, Enum):
    QUICK_LOOKUP = "quick_lookup"
    DEEP_DISCOVERY = "deep_discovery"


class EmailTier(str, Enum):
    TIER_1_DIRECT = "Tier 1: Direct"
    TIER_2_ROLE = "Tier 2: Role"
    TIER_3_WEBMAIL = "Tier 3: Webmail"


class GeoLocation(BaseModel):
    city: str
    state_region: str | None = None
    country: str
    country_code: str = Field(..., min_length=2, max_length=2)
    flag_emoji: str
    lat: float
    lng: float
    timezone: str
    office_address: str | None = None


class EmailChannel(BaseModel):
    address: str
    tier: EmailTier
    syntax_valid: bool = True
    mx_verified: bool = False
    mx_hosts: list[str] = Field(default_factory=list)
    verification_status: str = "verified"


class PhoneChannel(BaseModel):
    e164: str
    display: str
    label: str = "Business Office"


class SocialAccounts(BaseModel):
    facebook: str | None = None
    instagram: str | None = None
    wechat: str | None = None
    tiktok: str | None = None
    x_twitter: str | None = None
    discord: str | None = None
    linkedin: str | None = None
    github: str | None = None
    youtube: str | None = None
    website: str | None = None


class SourceAttribution(BaseModel):
    source_name: str
    source_url: str
    discovered_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    compliance_basis: str = "Publicly accessible business/professional record (GDPR Art. 6(1)(f) / CCPA B2B public exception)"
    robots_txt_compliant: bool = True


class LeadDossier(BaseModel):
    id: str
    full_name: str
    avatar_url: str
    headline: str
    job_title: str
    company: str
    industry_niche: str
    skills: list[str] = Field(default_factory=list)
    location: GeoLocation
    emails: list[EmailChannel] = Field(default_factory=list)
    phones: list[PhoneChannel] = Field(default_factory=list)
    socials: SocialAccounts = Field(default_factory=SocialAccounts)
    attributions: list[SourceAttribution] = Field(default_factory=list)
    confidence_score: int = Field(..., ge=0, le=100)
    discovered_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    tags: list[str] = Field(default_factory=list)
    provider_id: str = "multi_engine"
    mail_provider: str | None = None
    whois_org: str | None = None


class GeoBounds(BaseModel):
    north: float
    south: float
    east: float
    west: float


class SearchRequest(BaseModel):
    query: str | None = None
    full_name: str | None = None
    job_title: str | None = None
    skills: list[str] = Field(default_factory=list)
    company: str | None = None
    niche: str | None = None
    location: str | None = None
    tld: str | None = None
    social_platforms: list[str] = Field(default_factory=list)
    mode: SearchMode = SearchMode.QUICK_LOOKUP
    preset_id: str | None = None
    bounds: GeoBounds | None = None
    public_url_to_enrich: str | None = None
    limit: int = Field(default=120, ge=1, le=500)
    min_results: int = Field(default=100, ge=1, le=300)


class IndustryPreset(BaseModel):
    id: str
    name: str
    icon: str
    niche: str
    boolean_query: str
    suggested_titles: list[str]
    description: str


class SearchResponse(BaseModel):
    job_id: str
    mode: SearchMode
    total_found: int
    verified_email_count: int
    leads: list[LeadDossier]
    executed_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    providers_used: list[str] = Field(default_factory=list)
    engines_queried: list[str] = Field(default_factory=list)


class EnrichmentJobStatus(BaseModel):
    job_id: str
    status: str
    progress_percent: int
    leads_found: int
    created_at: datetime
    completed_at: datetime | None = None
    results: list[LeadDossier] = Field(default_factory=list)


class ExportRequest(BaseModel):
    format: str = Field(..., pattern="^(csv|xlsx|json|vcf)$")
    leads: list[LeadDossier]
    list_name: str = "finder_leads"


class ProviderSettingsUpdate(BaseModel):
    enable_demo_provider: bool | None = None
    enable_live_engines: bool | None = None
    enable_live_dns_mx: bool | None = None
    respect_robots_txt: bool | None = None
    requests_per_minute_per_domain: int | None = Field(default=None, ge=1, le=120)
    proxy_url: str | None = None
    provider_api_keys: dict[str, str] | None = None


class AnalyticsSummary(BaseModel):
    queries_executed: int
    total_leads_indexed: int
    verified_email_rate: float
    country_breakdown: dict[str, int]
    social_coverage: dict[str, int]
    industry_breakdown: dict[str, int]
    recent_jobs: list[dict[str, Any]] = Field(default_factory=list)
