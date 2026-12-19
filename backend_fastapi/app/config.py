from __future__ import annotations

import os
from dataclasses import dataclass, field


@dataclass
class FinderConfig:
    app_name: str = "Finder B2B Lead Intelligence API"
    version: str = "1.2.0"
    host: str = os.getenv("FINDER_HOST", "0.0.0.0")
    port: int = int(os.getenv("FINDER_PORT", "8000"))

    # Developer-only admin secret required for remote settings mutations
    admin_secret: str = os.getenv("FINDER_ADMIN_SECRET", "")

    # Engine toggles (server-managed by developer only)
    enable_demo_provider: bool = os.getenv("FINDER_ENABLE_DEMO", "true").lower() == "true"
    enable_live_engines: bool = os.getenv("FINDER_ENABLE_LIVE_ENGINES", "true").lower() == "true"
    enable_live_dns_mx: bool = os.getenv("FINDER_LIVE_DNS_MX", "false").lower() == "true"
    enable_whois_rdap: bool = os.getenv("FINDER_ENABLE_WHOIS_RDAP", "true").lower() == "true"
    enable_outlook_m365_check: bool = os.getenv("FINDER_ENABLE_OUTLOOK_M365", "true").lower() == "true"
    respect_robots_txt: bool = True
    requests_per_minute_per_domain: int = 20
    user_agent: str = "FinderB2BBot/1.2 (+https://techdaddyhub.github.io/finder/; public-business-data-only)"
    proxy_url: str | None = os.getenv("FINDER_PROXY_URL")

    # Developer-only API keys loaded strictly from server environment variables
    provider_api_keys: dict[str, str] = field(default_factory=lambda: {
        "google_cse_key": os.getenv("GOOGLE_CSE_API_KEY", ""),
        "google_cse_cx": os.getenv("GOOGLE_CSE_CX", ""),
        "bing_search": os.getenv("BING_SEARCH_API_KEY", ""),
        "yandex_api_key": os.getenv("YANDEX_SEARCH_API_KEY", ""),
        "yandex_folder_id": os.getenv("YANDEX_FOLDER_ID", ""),
        "serpapi": os.getenv("SERPAPI_KEY", ""),
        "whoisxml": os.getenv("WHOISXML_API_KEY", ""),
        "outlook_graph": os.getenv("OUTLOOK_GRAPH_TOKEN", ""),
        "github": os.getenv("GITHUB_TOKEN", ""),
        "hunter": os.getenv("HUNTER_API_KEY", ""),
        "apollo": os.getenv("APOLLO_API_KEY", ""),
        "clearbit": os.getenv("CLEARBIT_API_KEY", ""),
        "opencorporates": os.getenv("OPENCORPORATES_API_KEY", ""),
    })


config = FinderConfig()
