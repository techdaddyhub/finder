from __future__ import annotations

import hmac

from fastapi import FastAPI, Header, HTTPException, Response, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware

from app.config import config
from app.models.schemas import (
    AnalyticsSummary,
    EnrichmentJobStatus,
    ExportRequest,
    IndustryPreset,
    ProviderSettingsUpdate,
    SearchRequest,
    SearchResponse,
)
from app.providers.base import INDUSTRY_PRESETS
from app.services.exporter import export_csv, export_json, export_vcard, export_xlsx
from app.services.mx_validator import verify_email
from app.services.orchestrator import orchestrator

app = FastAPI(
    title=config.app_name,
    version=config.version,
    description=(
        "Public-only B2B Lead Intelligence & Multi-Engine Search Platform with async MX verification, "
        "Outlook/M365 & WHOIS/RDAP enrichment, robots.txt compliance, and real-time WebSocket streaming."
    ),
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def _require_developer_admin(admin_key: str | None) -> None:
    if not config.admin_secret or not admin_key or not hmac.compare_digest(admin_key, config.admin_secret):
        raise HTTPException(
            status_code=403,
            detail="Developer authorization required. API configuration is restricted to server administrators.",
        )


@app.get("/health")
async def health() -> dict[str, object]:
    return {
        "status": "ok",
        "service": "finder-backend",
        "version": config.version,
        "robots_txt_enforced": config.respect_robots_txt,
    }


@app.get("/api/v1/presets", response_model=list[IndustryPreset])
async def list_presets() -> list[IndustryPreset]:
    return INDUSTRY_PRESETS


@app.post("/api/v1/search", response_model=SearchResponse)
async def search_leads(request: SearchRequest) -> SearchResponse:
    return await orchestrator.execute_search(request)


@app.post("/api/v1/jobs/enrich", response_model=EnrichmentJobStatus)
async def enqueue_deep_enrichment(request: SearchRequest) -> EnrichmentJobStatus:
    return await orchestrator.enqueue_deep_job(request)


@app.get("/api/v1/jobs/{job_id}", response_model=EnrichmentJobStatus)
async def get_job_status(job_id: str) -> EnrichmentJobStatus:
    job = orchestrator.jobs.get(job_id)
    if job is None:
        raise HTTPException(status_code=404, detail="Enrichment job not found")
    return job


@app.get("/api/v1/verify-email")
async def verify_email_endpoint(address: str, live_dns: bool = False):
    return await verify_email(address, live_dns=live_dns)


@app.post("/api/v1/export")
async def export_leads(request: ExportRequest) -> Response:
    safe_name = "".join(c for c in request.list_name if c.isalnum() or c in ("-", "_")) or "finder_leads"
    if request.format == "csv":
        return Response(
            content=export_csv(request.leads),
            media_type="text/csv",
            headers={"Content-Disposition": f'attachment; filename="{safe_name}.csv"'},
        )
    if request.format == "xlsx":
        return Response(
            content=export_xlsx(request.leads, sheet_name=safe_name),
            media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            headers={"Content-Disposition": f'attachment; filename="{safe_name}.xlsx"'},
        )
    if request.format == "json":
        return Response(
            content=export_json(request.leads),
            media_type="application/json",
            headers={"Content-Disposition": f'attachment; filename="{safe_name}.json"'},
        )
    if request.format == "vcf":
        return Response(
            content=export_vcard(request.leads),
            media_type="text/vcard",
            headers={"Content-Disposition": f'attachment; filename="{safe_name}.vcf"'},
        )
    raise HTTPException(status_code=400, detail="Unsupported export format")


@app.get("/api/v1/analytics", response_model=AnalyticsSummary)
async def get_analytics() -> AnalyticsSummary:
    if not orchestrator.indexed_leads and config.enable_demo_provider:
        await orchestrator.execute_search(SearchRequest(limit=100, min_results=100))
    return orchestrator.get_analytics()


@app.get("/api/v1/settings")
async def get_public_status() -> dict[str, object]:
    """Public read-only compliance status; never exposes API keys, backend URLs, or proxies."""
    return {
        "version": config.version,
        "robots_txt_enforced": config.respect_robots_txt,
        "requests_per_minute_per_domain": config.requests_per_minute_per_domain,
    }


@app.patch("/api/v1/admin/settings")
async def update_developer_settings(
    update: ProviderSettingsUpdate,
    x_finder_admin_key: str | None = Header(default=None),
) -> dict[str, object]:
    """Developer-only server configuration endpoint protected by FINDER_ADMIN_SECRET."""
    _require_developer_admin(x_finder_admin_key)

    if update.enable_demo_provider is not None:
        config.enable_demo_provider = update.enable_demo_provider
    if update.enable_live_engines is not None:
        config.enable_live_engines = update.enable_live_engines
    if update.enable_live_dns_mx is not None:
        config.enable_live_dns_mx = update.enable_live_dns_mx
    if update.respect_robots_txt is not None:
        config.respect_robots_txt = update.respect_robots_txt
    if update.requests_per_minute_per_domain is not None:
        config.requests_per_minute_per_domain = update.requests_per_minute_per_domain
    if update.proxy_url is not None:
        config.proxy_url = update.proxy_url or None
    if update.provider_api_keys:
        for key, value in update.provider_api_keys.items():
            if key in config.provider_api_keys:
                config.provider_api_keys[key] = value.strip()

    return {
        "status": "updated",
        "enable_live_engines": config.enable_live_engines,
        "enable_live_dns_mx": config.enable_live_dns_mx,
        "respect_robots_txt": config.respect_robots_txt,
        "requests_per_minute_per_domain": config.requests_per_minute_per_domain,
    }


@app.websocket("/ws/search")
async def websocket_search(websocket: WebSocket) -> None:
    await websocket.accept()
    try:
        while True:
            payload = await websocket.receive_json()
            search_req = SearchRequest(**payload)
            async for event in orchestrator.stream_search(search_req):
                await websocket.send_json(event)
    except WebSocketDisconnect:
        return
    except Exception as exc:
        await websocket.send_json({"event": "error", "detail": str(exc)})
        await websocket.close()
