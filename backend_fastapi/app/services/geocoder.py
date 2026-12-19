from __future__ import annotations

from app.models.schemas import GeoBounds, GeoLocation

CITY_CATALOG: dict[str, dict[str, object]] = {
    "lagos": {"city": "Lagos", "state": "Lagos State", "country": "Nigeria", "code": "NG", "flag": "🇳🇬", "lat": 6.5244, "lng": 3.3792, "tz": "Africa/Lagos"},
    "london": {"city": "London", "state": "England", "country": "United Kingdom", "code": "GB", "flag": "🇬🇧", "lat": 51.5074, "lng": -0.1278, "tz": "Europe/London"},
    "new york": {"city": "New York", "state": "New York", "country": "United States", "code": "US", "flag": "🇺🇸", "lat": 40.7128, "lng": -74.0060, "tz": "America/New_York"},
    "san francisco": {"city": "San Francisco", "state": "California", "country": "United States", "code": "US", "flag": "🇺🇸", "lat": 37.7749, "lng": -122.4194, "tz": "America/Los_Angeles"},
    "singapore": {"city": "Singapore", "state": "Central Region", "country": "Singapore", "code": "SG", "flag": "🇸🇬", "lat": 1.3521, "lng": 103.8198, "tz": "Asia/Singapore"},
    "rotterdam": {"city": "Rotterdam", "state": "South Holland", "country": "Netherlands", "code": "NL", "flag": "🇳🇱", "lat": 51.9244, "lng": 4.4777, "tz": "Europe/Amsterdam"},
    "bordeaux": {"city": "Bordeaux", "state": "Nouvelle-Aquitaine", "country": "France", "code": "FR", "flag": "🇫🇷", "lat": 44.8378, "lng": -0.5792, "tz": "Europe/Paris"},
    "paris": {"city": "Paris", "state": "Île-de-France", "country": "France", "code": "FR", "flag": "🇫🇷", "lat": 48.8566, "lng": 2.3522, "tz": "Europe/Paris"},
    "dubai": {"city": "Dubai", "state": "Dubai", "country": "United Arab Emirates", "code": "AE", "flag": "🇦🇪", "lat": 25.2048, "lng": 55.2708, "tz": "Asia/Dubai"},
    "tokyo": {"city": "Tokyo", "state": "Tokyo Metropolis", "country": "Japan", "code": "JP", "flag": "🇯🇵", "lat": 35.6762, "lng": 139.6503, "tz": "Asia/Tokyo"},
    "shanghai": {"city": "Shanghai", "state": "Shanghai", "country": "China", "code": "CN", "flag": "🇨🇳", "lat": 31.2304, "lng": 121.4737, "tz": "Asia/Shanghai"},
    "zurich": {"city": "Zurich", "state": "Zurich", "country": "Switzerland", "code": "CH", "flag": "🇨🇭", "lat": 47.3769, "lng": 8.5417, "tz": "Europe/Zurich"},
    "sao paulo": {"city": "São Paulo", "state": "São Paulo", "country": "Brazil", "code": "BR", "flag": "🇧🇷", "lat": -23.5505, "lng": -46.6333, "tz": "America/Sao_Paulo"},
    "sydney": {"city": "Sydney", "state": "New South Wales", "country": "Australia", "code": "AU", "flag": "🇦🇺", "lat": -33.8688, "lng": 151.2093, "tz": "Australia/Sydney"},
    "berlin": {"city": "Berlin", "state": "Berlin", "country": "Germany", "code": "DE", "flag": "🇩🇪", "lat": 52.5200, "lng": 13.4050, "tz": "Europe/Berlin"},
    "nairobi": {"city": "Nairobi", "state": "Nairobi County", "country": "Kenya", "code": "KE", "flag": "🇰🇪", "lat": -1.2921, "lng": 36.8219, "tz": "Africa/Nairobi"},
    "toronto": {"city": "Toronto", "state": "Ontario", "country": "Canada", "code": "CA", "flag": "🇨🇦", "lat": 43.6532, "lng": -79.3832, "tz": "America/Toronto"},
    "napa": {"city": "Napa", "state": "California", "country": "United States", "code": "US", "flag": "🇺🇸", "lat": 38.2975, "lng": -122.2869, "tz": "America/Los_Angeles"},
}

TLD_COUNTRY_MAP: dict[str, str] = {
    ".ng": "NG",
    ".co.uk": "GB",
    ".uk": "GB",
    ".fr": "FR",
    ".de": "DE",
    ".nl": "NL",
    ".sg": "SG",
    ".ae": "AE",
    ".jp": "JP",
    ".cn": "CN",
    ".ch": "CH",
    ".br": "BR",
    ".au": "AU",
    ".ke": "KE",
    ".ca": "CA",
    ".us": "US",
}


def normalize_location(query: str, office_address: str | None = None) -> GeoLocation:
    lowered = query.strip().lower()
    for key, info in CITY_CATALOG.items():
        if key in lowered or str(info["country"]).lower() in lowered:
            return GeoLocation(
                city=str(info["city"]),
                state_region=str(info["state"]),
                country=str(info["country"]),
                country_code=str(info["code"]),
                flag_emoji=str(info["flag"]),
                lat=float(info["lat"]),
                lng=float(info["lng"]),
                timezone=str(info["tz"]),
                office_address=office_address,
            )

    return GeoLocation(
        city=query.strip() or "Global",
        state_region=None,
        country="International",
        country_code="UN",
        flag_emoji="🌐",
        lat=20.0,
        lng=0.0,
        timezone="UTC",
        office_address=office_address,
    )


def matches_location_or_tld(location: GeoLocation, location_filter: str | None, tld: str | None) -> bool:
    if location_filter:
        needle = location_filter.strip().lower()
        haystack = " ".join(
            part for part in [location.city, location.state_region or "", location.country, location.country_code]
        ).lower()
        if needle not in haystack:
            return False

    if tld:
        normalized_tld = tld.strip().lower()
        if not normalized_tld.startswith("."):
            normalized_tld = f".{normalized_tld}"
        mapped_country = TLD_COUNTRY_MAP.get(normalized_tld)
        if mapped_country and location.country_code.upper() != mapped_country:
            return False

    return True


def is_within_bounds(location: GeoLocation, bounds: GeoBounds | None) -> bool:
    if bounds is None:
        return True
    lat_ok = bounds.south <= location.lat <= bounds.north
    if bounds.west <= bounds.east:
        lng_ok = bounds.west <= location.lng <= bounds.east
    else:
        lng_ok = location.lng >= bounds.west or location.lng <= bounds.east
    return lat_ok and lng_ok
