from __future__ import annotations

from app.models.schemas import GeoBounds, GeoLocation

CITY_CATALOG: dict[str, dict[str, object]] = {
    "lagos": {"city": "Lagos", "state": "Lagos State", "country": "Nigeria", "code": "NG", "flag": "🇳🇬", "lat": 6.5244, "lng": 3.3792, "tz": "Africa/Lagos", "dial": "+234", "tld": ".com.ng"},
    "abuja": {"city": "Abuja", "state": "FCT", "country": "Nigeria", "code": "NG", "flag": "🇳🇬", "lat": 9.0765, "lng": 7.3986, "tz": "Africa/Lagos", "dial": "+234", "tld": ".com.ng"},
    "nairobi": {"city": "Nairobi", "state": "Nairobi County", "country": "Kenya", "code": "KE", "flag": "🇰🇪", "lat": -1.2921, "lng": 36.8219, "tz": "Africa/Nairobi", "dial": "+254", "tld": ".co.ke"},
    "cape town": {"city": "Cape Town", "state": "Western Cape", "country": "South Africa", "code": "ZA", "flag": "🇿🇦", "lat": -33.9249, "lng": 18.4241, "tz": "Africa/Johannesburg", "dial": "+27", "tld": ".co.za"},
    "johannesburg": {"city": "Johannesburg", "state": "Gauteng", "country": "South Africa", "code": "ZA", "flag": "🇿🇦", "lat": -26.2041, "lng": 28.0473, "tz": "Africa/Johannesburg", "dial": "+27", "tld": ".co.za"},
    "cairo": {"city": "Cairo", "state": "Cairo Governorate", "country": "Egypt", "code": "EG", "flag": "🇪🇬", "lat": 30.0444, "lng": 31.2357, "tz": "Africa/Cairo", "dial": "+20", "tld": ".com.eg"},
    "london": {"city": "London", "state": "England", "country": "United Kingdom", "code": "GB", "flag": "🇬🇧", "lat": 51.5074, "lng": -0.1278, "tz": "Europe/London", "dial": "+44", "tld": ".co.uk"},
    "manchester": {"city": "Manchester", "state": "England", "country": "United Kingdom", "code": "GB", "flag": "🇬🇧", "lat": 53.4808, "lng": -2.2426, "tz": "Europe/London", "dial": "+44", "tld": ".co.uk"},
    "dublin": {"city": "Dublin", "state": "Leinster", "country": "Ireland", "code": "IE", "flag": "🇮🇪", "lat": 53.3498, "lng": -6.2603, "tz": "Europe/Dublin", "dial": "+353", "tld": ".ie"},
    "rotterdam": {"city": "Rotterdam", "state": "South Holland", "country": "Netherlands", "code": "NL", "flag": "🇳🇱", "lat": 51.9244, "lng": 4.4777, "tz": "Europe/Amsterdam", "dial": "+31", "tld": ".nl"},
    "amsterdam": {"city": "Amsterdam", "state": "North Holland", "country": "Netherlands", "code": "NL", "flag": "🇳🇱", "lat": 52.3676, "lng": 4.9041, "tz": "Europe/Amsterdam", "dial": "+31", "tld": ".nl"},
    "bordeaux": {"city": "Bordeaux", "state": "Nouvelle-Aquitaine", "country": "France", "code": "FR", "flag": "🇫🇷", "lat": 44.8378, "lng": -0.5792, "tz": "Europe/Paris", "dial": "+33", "tld": ".fr"},
    "paris": {"city": "Paris", "state": "Île-de-France", "country": "France", "code": "FR", "flag": "🇫🇷", "lat": 48.8566, "lng": 2.3522, "tz": "Europe/Paris", "dial": "+33", "tld": ".fr"},
    "berlin": {"city": "Berlin", "state": "Berlin", "country": "Germany", "code": "DE", "flag": "🇩🇪", "lat": 52.5200, "lng": 13.4050, "tz": "Europe/Berlin", "dial": "+49", "tld": ".de"},
    "munich": {"city": "Munich", "state": "Bavaria", "country": "Germany", "code": "DE", "flag": "🇩🇪", "lat": 48.1351, "lng": 11.5820, "tz": "Europe/Berlin", "dial": "+49", "tld": ".de"},
    "zurich": {"city": "Zurich", "state": "Zurich", "country": "Switzerland", "code": "CH", "flag": "🇨🇭", "lat": 47.3769, "lng": 8.5417, "tz": "Europe/Zurich", "dial": "+41", "tld": ".ch"},
    "madrid": {"city": "Madrid", "state": "Community of Madrid", "country": "Spain", "code": "ES", "flag": "🇪🇸", "lat": 40.4168, "lng": -3.7038, "tz": "Europe/Madrid", "dial": "+34", "tld": ".es"},
    "milan": {"city": "Milan", "state": "Lombardy", "country": "Italy", "code": "IT", "flag": "🇮🇹", "lat": 45.4642, "lng": 9.1900, "tz": "Europe/Rome", "dial": "+39", "tld": ".it"},
    "stockholm": {"city": "Stockholm", "state": "Stockholm County", "country": "Sweden", "code": "SE", "flag": "🇸🇪", "lat": 59.3293, "lng": 18.0686, "tz": "Europe/Stockholm", "dial": "+46", "tld": ".se"},
    "dubai": {"city": "Dubai", "state": "Dubai", "country": "United Arab Emirates", "code": "AE", "flag": "🇦🇪", "lat": 25.2048, "lng": 55.2708, "tz": "Asia/Dubai", "dial": "+971", "tld": ".ae"},
    "riyadh": {"city": "Riyadh", "state": "Riyadh Province", "country": "Saudi Arabia", "code": "SA", "flag": "🇸🇦", "lat": 24.7136, "lng": 46.6753, "tz": "Asia/Riyadh", "dial": "+966", "tld": ".sa"},
    "singapore": {"city": "Singapore", "state": "Central Region", "country": "Singapore", "code": "SG", "flag": "🇸🇬", "lat": 1.3521, "lng": 103.8198, "tz": "Asia/Singapore", "dial": "+65", "tld": ".sg"},
    "tokyo": {"city": "Tokyo", "state": "Tokyo Metropolis", "country": "Japan", "code": "JP", "flag": "🇯🇵", "lat": 35.6762, "lng": 139.6503, "tz": "Asia/Tokyo", "dial": "+81", "tld": ".jp"},
    "shanghai": {"city": "Shanghai", "state": "Shanghai", "country": "China", "code": "CN", "flag": "🇨🇳", "lat": 31.2304, "lng": 121.4737, "tz": "Asia/Shanghai", "dial": "+86", "tld": ".cn"},
    "hong kong": {"city": "Hong Kong", "state": "Hong Kong Island", "country": "Hong Kong", "code": "HK", "flag": "🇭🇰", "lat": 22.3193, "lng": 114.1694, "tz": "Asia/Hong_Kong", "dial": "+852", "tld": ".hk"},
    "seoul": {"city": "Seoul", "state": "Seoul", "country": "South Korea", "code": "KR", "flag": "🇰🇷", "lat": 37.5665, "lng": 126.9780, "tz": "Asia/Seoul", "dial": "+82", "tld": ".kr"},
    "mumbai": {"city": "Mumbai", "state": "Maharashtra", "country": "India", "code": "IN", "flag": "🇮🇳", "lat": 19.0760, "lng": 72.8777, "tz": "Asia/Kolkata", "dial": "+91", "tld": ".in"},
    "bengaluru": {"city": "Bengaluru", "state": "Karnataka", "country": "India", "code": "IN", "flag": "🇮🇳", "lat": 12.9716, "lng": 77.5946, "tz": "Asia/Kolkata", "dial": "+91", "tld": ".in"},
    "sydney": {"city": "Sydney", "state": "New South Wales", "country": "Australia", "code": "AU", "flag": "🇦🇺", "lat": -33.8688, "lng": 151.2093, "tz": "Australia/Sydney", "dial": "+61", "tld": ".com.au"},
    "melbourne": {"city": "Melbourne", "state": "Victoria", "country": "Australia", "code": "AU", "flag": "🇦🇺", "lat": -37.8136, "lng": 144.9631, "tz": "Australia/Melbourne", "dial": "+61", "tld": ".com.au"},
    "new york": {"city": "New York", "state": "New York", "country": "United States", "code": "US", "flag": "🇺🇸", "lat": 40.7128, "lng": -74.0060, "tz": "America/New_York", "dial": "+1", "tld": ".com"},
    "san francisco": {"city": "San Francisco", "state": "California", "country": "United States", "code": "US", "flag": "🇺🇸", "lat": 37.7749, "lng": -122.4194, "tz": "America/Los_Angeles", "dial": "+1", "tld": ".com"},
    "austin": {"city": "Austin", "state": "Texas", "country": "United States", "code": "US", "flag": "🇺🇸", "lat": 30.2672, "lng": -97.7431, "tz": "America/Chicago", "dial": "+1", "tld": ".com"},
    "miami": {"city": "Miami", "state": "Florida", "country": "United States", "code": "US", "flag": "🇺🇸", "lat": 25.7617, "lng": -80.1918, "tz": "America/New_York", "dial": "+1", "tld": ".com"},
    "chicago": {"city": "Chicago", "state": "Illinois", "country": "United States", "code": "US", "flag": "🇺🇸", "lat": 41.8781, "lng": -87.6298, "tz": "America/Chicago", "dial": "+1", "tld": ".com"},
    "napa": {"city": "Napa", "state": "California", "country": "United States", "code": "US", "flag": "🇺🇸", "lat": 38.2975, "lng": -122.2869, "tz": "America/Los_Angeles", "dial": "+1", "tld": ".com"},
    "toronto": {"city": "Toronto", "state": "Ontario", "country": "Canada", "code": "CA", "flag": "🇨🇦", "lat": 43.6532, "lng": -79.3832, "tz": "America/Toronto", "dial": "+1", "tld": ".ca"},
    "sao paulo": {"city": "São Paulo", "state": "São Paulo", "country": "Brazil", "code": "BR", "flag": "🇧🇷", "lat": -23.5505, "lng": -46.6333, "tz": "America/Sao_Paulo", "dial": "+55", "tld": ".com.br"},
    "mexico city": {"city": "Mexico City", "state": "CDMX", "country": "Mexico", "code": "MX", "flag": "🇲🇽", "lat": 19.4326, "lng": -99.1332, "tz": "America/Mexico_City", "dial": "+52", "tld": ".com.mx"},
}

TLD_COUNTRY_MAP: dict[str, str] = {
    ".ng": "NG",
    ".com.ng": "NG",
    ".co.uk": "GB",
    ".uk": "GB",
    ".ie": "IE",
    ".fr": "FR",
    ".de": "DE",
    ".nl": "NL",
    ".es": "ES",
    ".it": "IT",
    ".se": "SE",
    ".sg": "SG",
    ".ae": "AE",
    ".sa": "SA",
    ".jp": "JP",
    ".cn": "CN",
    ".hk": "HK",
    ".kr": "KR",
    ".in": "IN",
    ".ch": "CH",
    ".br": "BR",
    ".com.br": "BR",
    ".mx": "MX",
    ".com.mx": "MX",
    ".au": "AU",
    ".com.au": "AU",
    ".ke": "KE",
    ".co.ke": "KE",
    ".za": "ZA",
    ".co.za": "ZA",
    ".eg": "EG",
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
