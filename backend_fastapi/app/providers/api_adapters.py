from __future__ import annotations

from app.config import config
from app.models.schemas import LeadDossier, SearchRequest
from app.providers.base import SearchProvider


class ConfiguredApiSearchProvider(SearchProvider):
    """
    Pluggable adapter shell for authorized third-party B2B APIs
    (Hunter, Apollo, Clearbit, OpenCorporates). Activates automatically
    when users supply valid API keys in Settings.
    """

    def __init__(self, provider_id: str, display_name: str, key_name: str) -> None:
        self.provider_id = provider_id
        self.display_name = display_name
        self._key_name = key_name

    def is_enabled(self) -> bool:
        return bool(config.provider_api_keys.get(self._key_name, "").strip())

    async def search(self, request: SearchRequest) -> list[LeadDossier]:
        if not self.is_enabled():
            return []
        # Authorized API requests execute here once a user configures their API key.
        return []


def build_optional_api_providers() -> list[SearchProvider]:
    return [
        ConfiguredApiSearchProvider("hunter", "Hunter.io Domain Search API", "hunter"),
        ConfiguredApiSearchProvider("apollo", "Apollo.io B2B People API", "apollo"),
        ConfiguredApiSearchProvider("clearbit", "Clearbit Enrichment API", "clearbit"),
        ConfiguredApiSearchProvider("opencorporates", "OpenCorporates Business Registry", "opencorporates"),
    ]
