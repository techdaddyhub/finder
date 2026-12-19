from __future__ import annotations

import asyncio
import time
from urllib.parse import urlparse
from urllib.robotparser import RobotFileParser

import httpx

from app.config import config

BLOCKED_PRIVATE_DOMAINS = {
    "mail.google.com",
    "web.whatsapp.com",
    "messages.google.com",
}


class DomainRateLimiter:
    """Async per-domain token-bucket rate limiter to enforce polite crawling."""

    def __init__(self) -> None:
        self._last_request_by_domain: dict[str, float] = {}
        self._lock = asyncio.Lock()

    async def acquire(self, url: str) -> None:
        domain = urlparse(url).netloc.lower()
        min_interval = 60.0 / max(1, config.requests_per_minute_per_domain)
        async with self._lock:
            now = time.monotonic()
            last = self._last_request_by_domain.get(domain, 0.0)
            wait_seconds = min_interval - (now - last)
            if wait_seconds > 0:
                await asyncio.sleep(min(wait_seconds, 2.0))
            self._last_request_by_domain[domain] = time.monotonic()


class RobotsGuard:
    """Checks robots.txt and blocks non-public or disallowed targets."""

    def __init__(self) -> None:
        self._cache: dict[str, RobotFileParser] = {}

    def is_public_url_allowed_by_policy(self, url: str) -> bool:
        parsed = urlparse(url)
        if parsed.scheme not in ("http", "https"):
            return False
        host = parsed.netloc.lower()
        if not host or host in BLOCKED_PRIVATE_DOMAINS:
            return False
        if host.startswith(("localhost", "127.", "10.", "192.168.", "169.254.")):
            return False
        return True

    async def can_fetch(self, url: str, client: httpx.AsyncClient) -> bool:
        if not self.is_public_url_allowed_by_policy(url):
            return False
        if not config.respect_robots_txt:
            return True

        parsed = urlparse(url)
        origin = f"{parsed.scheme}://{parsed.netloc}"
        parser = self._cache.get(origin)
        if parser is None:
            parser = RobotFileParser()
            robots_url = f"{origin}/robots.txt"
            try:
                resp = await client.get(robots_url, timeout=4.0)
                if resp.status_code == 200:
                    parser.parse(resp.text.splitlines())
                else:
                    parser.parse([])
            except Exception:
                # Fail open only if robots.txt is unreachable on a verified public domain
                parser.parse([])
            self._cache[origin] = parser

        return parser.can_fetch(config.user_agent, url)


rate_limiter = DomainRateLimiter()
robots_guard = RobotsGuard()
