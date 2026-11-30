# Data Models — Hub artifacts

> Hub không có database runtime. "Data model" ở đây = **cấu trúc dữ liệu của các artifact dùng chung**
> (memory, skill, manifest đồng bộ, config). Schema DB của hệ thống thật nằm ở downstream repo
> và `docs/data-models/` của từng project.

## 1. Memory dùng chung — `ai-context/memory/<kebab-case>.md`

1 file = 1 bài học. Format và mục lục: [ai-context/memory/README.md](../../ai-context/memory/README.md); validator `[memory-frontmatter]` kiểm.

| Field | Giá trị |
|-------|---------|
| `applies-to` | `all` \| `claude` \| `codex` \| `copilot` \| `antigravity` |
| `date` | `YYYY-MM-DD` ngày phát hiện |
| `service` | key trong `template.config.json` hoặc `workspace` — dùng khi đồng bộ memory sang repo service |
| `tags` | `[a, b]` từ khoá tìm kiếm |

Memory riêng của từng tool (thư mục memory của Claude, memory của Codex/Copilot/Antigravity) không thuộc model này.

## 2. Skill — `.agents/skills/<name>/SKILL.md`

Frontmatter `name` (trùng tên thư mục) + `description` (khi nào kích hoạt). Chi tiết: [api-contracts](../api-contracts/README.md).
Bản sinh cho Claude: `.claude/skills/` + manifest `.claude/skills/.shared-skills.json` (đường dẫn → SHA-256).

## 3. Manifest đồng bộ repo service — `.agents/service-context.json`

Ghi ở repo service bởi `sync-service-context.ps1`: file đã phân phối kèm SHA-256 và danh sách `manualContext` chọn tay. Xem [service-context](../agents/service-context.md).

## 4. Environment config (`server-config.md`)

> ⚠️ File gốc là **SENSITIVE** — KHÔNG commit, KHÔNG nhân bản giá trị vào đây.

Inventory biến môi trường (tên khóa, không secret) gom theo tier, sinh từ `template.config.json` —
xem [server-config.example.md](../../server-config.example.md) (khối `gen:env`) và
[Service Registry](../services-registry.md). Agent chỉ nhận tài khoản DB chỉ-đọc ([ADR 0005](../decisions/0005-hard-guardrails-over-text-rules.md)).

## Chưa áp dụng

- ERD / migration của runtime DB: **N/A** cho hub. Lập khi tài liệu hoá downstream service.
