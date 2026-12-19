from __future__ import annotations

import os
from dataclasses import dataclass, field


@dataclass
class FinderConfig:
    app_name: str = "Finder B2B Lead Intelligence API"
    version: str = "1.0.0"
    host: str = os.getenv("FINDER_HOST", "0.0.0.0")
    port: int = int(os.getenv("FINDER_PORT", "8000"))
    enable_demo_provider: bool = os.getenv("FINDER_ENABLE_DEMO", "true").lower() == "true"
    enable_live_dns_mx: bool = os.getenv("FINDER_LIVE_DNS_MX", "false").lower() == "true"
    respect_robots_txt: bool = True
    requests_per_minute_per_domain: int = 20
    user_agent: str = "FinderB2BBot/1.0 (+https://finder.example.com/compliance; public-business-data-only)"
    proxy_url: str | None = os.getenv("FINDER_PROXY_URL")
    provider_api_keys: dict[str, str] = field(default_factory=lambda: {
        "hunter": os.getenv("HUNTER_API_KEY", ""),
        "apollo": os.getenv("APOLLO_API_KEY", ""),
        "clearbit": os.getenv("CLEARBIT_API_KEY", ""),
        "opencorporates": os.getenv("OPENCORPORATES_API_KEY", ""),
    })


config = FinderConfig()
