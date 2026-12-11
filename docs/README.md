# Baywatch Service OS — Documentation

Start with the [project README](../README.md), then [ARCHITECTURE.md](../ARCHITECTURE.md).

**Hosting it?** → [deployment/DEPLOY_GUIDE.md](deployment/DEPLOY_GUIDE.md) — Supabase → Render (backend) → Vercel (frontend), step by step.

| Folder | What's in it |
|---|---|
| [architecture/](architecture/) | [SYSTEM_ARCHITECTURE](architecture/SYSTEM_ARCHITECTURE.md) · [DESIGN_PATTERNS](architecture/DESIGN_PATTERNS.md) · [SINGLE_SOURCE_OF_TRUTH](architecture/SINGLE_SOURCE_OF_TRUTH.md) (contract) · hardware [diagrams/](architecture/diagrams/) |
| [hardware/](hardware/) | [MQTT_CONTRACT](hardware/MQTT_CONTRACT.md) (backend ↔ ESP32 wire contract) · [DEVICE_CONNECTION_SYSTEM_DESIGN](hardware/DEVICE_CONNECTION_SYSTEM_DESIGN.md) (cameras + timers per bay) |
| [deployment/](deployment/) | **[DEPLOY_GUIDE](deployment/DEPLOY_GUIDE.md)** · [PRODUCTION_READINESS](deployment/PRODUCTION_READINESS.md) · [DEPLOYMENT_RUNBOOK](deployment/DEPLOYMENT_RUNBOOK.md) |
| [database/](database/) | [SINGLE_SOURCE_OF_TRUTH](database/SINGLE_SOURCE_OF_TRUTH.md) (PostgreSQL ownership) · [PAGE_DATABASE_MAPPING](database/PAGE_DATABASE_MAPPING.md) · [WORKER_DATABASE_MAPPING](database/WORKER_DATABASE_MAPPING.md) · [refactor/](database/refactor/) |
| [features/](features/) | [TEST_DRIVE_TRACKING](features/TEST_DRIVE_TRACKING.md) · [WORKER_CRUD_WORKFLOW](features/WORKER_CRUD_WORKFLOW.md) |
| [workflow-details/](workflow-details/) | Long-form references 01–11 plus deployment, recovery and state-machine guides — see its [README](workflow-details/README.md) |
| [reports/](reports/) | Historical audits and verification reports (point-in-time; may describe code that has since changed) · [ux-audit/](reports/ux-audit/) |

On-site components (`edge/`, never cloud-hosted) — firmware: [edge/esp32_bay_timer/README.md](../edge/esp32_bay_timer/README.md).
The AI barricade service: [edge/ai_barricade_service/README.md](../edge/ai_barricade_service/README.md).
