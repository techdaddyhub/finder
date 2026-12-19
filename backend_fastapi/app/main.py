from __future__ import annotations

from fastapi import FastAPI, HTTPException, Response, WebSocket, WebSocketDisconnect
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
        "Public-only B2B Lead Intelligence & Profile Search Engine with async MX verification, "
        "geocoding normalization, robots.txt compliance, and real-time WebSocket streaming."
    ),
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
async def health() -> dict[str, object]:
    return {
        "status": "ok",
        "service": "finder-backend",
        "version": config.version,
        "demo_provider_enabled": config.enable_demo_provider,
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
        await orchestrator.execute_search(SearchRequest(limit=30))
    return orchestrator.get_analytics()


@app.get("/api/v1/settings")
async def get_settings() -> dict[str, object]:
    masked_keys = {
        k: ("configured" if v else "") for k, v in config.provider_api_keys.items()
    }
    return {
        "enable_demo_provider": config.enable_demo_provider,
        "enable_live_dns_mx": config.enable_live_dns_mx,
        "respect_robots_txt": config.respect_robots_txt,
        "requests_per_minute_per_domain": config.requests_per_minute_per_domain,
        "proxy_url": config.proxy_url,
        "provider_api_keys": masked_keys,
        "providers": [
            {
                "id": p.provider_id,
                "name": p.display_name,
                "enabled": p.is_enabled(),
            }
            for p in orchestrator.providers
        ],
    }


@app.patch("/api/v1/settings")
async def update_settings(update: ProviderSettingsUpdate) -> dict[str, object]:
    if update.enable_demo_provider is not None:
        config.enable_demo_provider = update.enable_demo_provider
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
    return await get_settings()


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
