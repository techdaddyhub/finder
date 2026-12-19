<p align="center">
  <img src="frontend_flutter/assets/images/finder_logo_3d.png" alt="Finder 3D Logo" width="140" />
</p>

# Finder — B2B Lead Intelligence & Public Profile Search Platform

**Finder** aggregates publicly available professional and business data from authorized APIs, public web pages, and business registries into a unified, verified contact dossier across **Web, Android, Windows, macOS, and Linux**.

- **Live Web App (GitHub Pages):** https://techdaddyhub.github.io/finder/
- **Production App Downloads (Android APK/AAB, Windows, macOS, Linux, Web):** https://github.com/techdaddyhub/finder/releases/latest

> **Compliance & Ethics Guardrail:** Finder strictly targets publicly accessible business and professional records (public websites, official APIs, and public business directories). Every lead card displays GDPR/CCPA data-source attribution, discovery timestamps, and `robots.txt` compliance status, with built-in per-domain rate limiting.

---

## Project Structure

- `/backend_fastapi` — Async Python FastAPI search & enrichment engine (pluggable `SearchProvider` adapters, built-in multi-continent Demo Provider, `robots.txt`-compliant public web enricher, async DNS/MX validator + Tier 1/2/3 email classification, social + schema.org extractor, geocoding & bounding-box filter, deduplicator, WebSocket `/ws/search` stream, CSV/XLSX/JSON/vCard export API, and production `Dockerfile`).
- `/frontend_flutter` — Cross-platform Flutter app (Riverpod, GoRouter, `Plus Jakarta Sans` + `Inter` with tabular figures, WhatsApp-inspired Night Slate Dark & Clean Daylight Light themes, `flutter_animate` motion primitives, `flutter_map` + `flutter_map_marker_cluster` Interactive World Map View, local cache, and cross-platform export engine).
- `/.github/workflows` — Automated GitHub Actions pipelines for **GitHub Pages Web Deployment** (`deploy-pages.yml`) and **Multi-Platform Production Release Builds** (`release-builds.yml` for Android APK/AAB, Windows x64, macOS, Linux x64, and Docker).

---

## 1. Run the FastAPI Backend (Dev or Production Docker)

### Local Development
```bash
cd backend_fastapi
python3 -m venv .venv
source .venv/bin/activate          # Windows PowerShell: .venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### Production Docker & Developer-Only API Configuration
All third-party search & enrichment API keys (Google CSE, Bing, Yandex, SerpAPI, Outlook Graph, WhoisXML, GitHub, Hunter, Apollo, Clearbit, OpenCorporates) and `FINDER_ADMIN_SECRET` are **server-side developer-only** and hidden from end-user apps. Copy `backend_fastapi/.env.example` to `backend_fastapi/.env` on your server before starting Docker:

```bash
cp backend_fastapi/.env.example backend_fastapi/.env
docker compose -f docker-compose.prod.yml up -d --build
```

To point production client builds at your deployed backend without exposing the URL in Settings, build Flutter with:
```bash
flutter build web --release --base-href /finder/ --dart-define=FINDER_API_URL=https://api.yourdomain.com
```

- Swagger API Docs: `http://localhost:8000/docs`
- WebSocket Lead Stream: `ws://localhost:8000/ws/search`
- Backend Test Suite: `PYTHONPATH=. .venv/bin/pytest -v`

---

## 2. Production Builds (Web, Android, Windows, macOS, Linux)

```bash
cd frontend_flutter
flutter pub get
```

- **Production Web (GitHub Pages):**
  ```bash
  flutter build web --release --base-href /finder/
  ```
- **Android Release APK & Play Store AAB:**
  ```bash
  flutter build apk --release
  flutter build appbundle --release
  ```
- **Windows Desktop Release (x64):**
  ```bash
  flutter build windows --release
  ```
- **macOS Desktop Release:**
  ```bash
  flutter build macos --release
  ```
- **Linux Desktop Release (x64):**
  ```bash
  flutter build linux --release
  ```

### Automated GitHub Releases
Pushing a version tag (e.g., `git tag v1.0.0 && git push origin v1.0.0`) automatically builds and publishes production packages for **Android (APK + AAB)**, **Windows (`.zip`)**, **macOS (`.zip`)**, and **Linux (`.tar.gz`)** under GitHub Releases.
