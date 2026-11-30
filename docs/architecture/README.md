# Architecture — Knowledge Hub

`{{workspace-root}}` quản lý rule, workflow và kiến thức của hệ thống. Mỗi service thực thi nghiệp vụ ở Git root riêng.

| Thành phần | Nguồn và cách truy cập |
|---|---|
| Rule của dự án | `AGENTS.md` cùng adapter `CLAUDE.md`, `GEMINI.md` và `.github/copilot-instructions.md` |
| Workflows | `.agents/skills/` cùng bản sinh cho Claude trong `.claude/skills/` |
| Kiến thức dự án | `docs/` và `ai-context/memory/`, tra theo task |
| Trạng thái task | Issue hoặc PR. Sprint giữ bối cảnh chung |
| Service registry | `docs/services-registry.md`, sinh từ `template.config.json` |

```mermaid
flowchart LR
    Hub["Hub: AGENTS.md, skills, docs và memory"]
    Hub -->|đọc theo task| HubSession["Phiên mở hub"]
    Hub -->|sync-service-context.ps1| Checkout["Repo service: bootstrap, skills và context đã chọn"]
    Checkout -->|discovery theo repo| ServiceSession["Phiên mở service hoặc cloud"]
    HubSession --> Tracker["Issue / PR"]
    ServiceSession --> Tracker
```

Xem [ma trận tương thích](../agents/tool-compatibility.md) và [cách phân phối context](../agents/service-context.md). Ghi quyết định kiến trúc vào `docs/decisions/`.
