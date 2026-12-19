# Finder — B2B Lead Intelligence & Public Profile Search Platform

**Finder** aggregates publicly available professional and business data from authorized APIs, public web pages, and business registries into a unified, verified contact dossier across **Android, Windows, and macOS**.

> **Compliance & Ethics Guardrail:** Finder strictly targets publicly accessible business and professional records (public websites, official APIs, and public business directories). Every lead card displays GDPR/CCPA data-source attribution, discovery timestamps, and `robots.txt` compliance status, with built-in per-domain rate limiting.

---

## Project Structure

- `/backend_fastapi` — Async Python FastAPI search & enrichment engine (pluggable `SearchProvider` adapters, built-in multi-continent Demo Provider, `robots.txt`-compliant public web enricher, async DNS/MX validator + Tier 1/2/3 email classification, social + schema.org extractor, geocoding & bounding-box filter, deduplicator, WebSocket `/ws/search` stream, and CSV/XLSX/JSON/vCard export API).
- `/frontend_flutter` — Cross-platform Flutter app (Riverpod, GoRouter, `Plus Jakarta Sans` + `Inter` with tabular figures, WhatsApp-inspired Night Slate Dark & Clean Daylight Light themes, `flutter_animate` motion primitives, `flutter_map` + `flutter_map_marker_cluster` Interactive World Map View, local cache, and CRM export engine).

---

## 1. Run the FastAPI Backend

```bash
cd backend_fastapi
python3 -m venv .venv
source .venv/bin/activate          # Windows PowerShell: .venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

- Interactive Swagger API Docs: `http://localhost:8000/docs`
- WebSocket Lead Stream: `ws://localhost:8000/ws/search`
- Run Backend Tests:
  ```bash
  PYTHONPATH=. .venv/bin/pytest -v
  ```

---

## 2. Run & Build the Flutter Frontend

```bash
cd frontend_flutter
flutter pub get
```

### Run in Development
```bash
# Default (connects to http://localhost:8000, or http://10.0.2.2:8000 on Android emulator)
flutter run

# Custom backend URL
flutter run --dart-define=FINDER_API_URL=https://your-finder-api.example.com
```

### Build Production Artifacts

- **Android APK (Release):**
  ```bash
  flutter build apk --release --dart-define=FINDER_API_URL=https://your-finder-api.example.com
  ```
- **Windows Desktop (Run on Windows host):**
  ```bash
  flutter build windows --release --dart-define=FINDER_API_URL=https://your-finder-api.example.com
  ```
- **macOS Desktop (Run on macOS host):**
  ```bash
  flutter build macos --release --dart-define=FINDER_API_URL=https://your-finder-api.example.com
  ```

### Run Flutter Analysis & Tests
```bash
flutter analyze
flutter test
```
