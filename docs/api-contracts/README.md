# API Contracts — Hub artifacts

> Hub này KHÔNG expose REST/gRPC API. "Contract" ở đây = **schema của các artifact AI** mà
> mọi tool phải tuân theo. API/contract của hệ thống thật nằm ở downstream repo
> (xem `docs/api-contracts/` trong từng project + skill phù hợp với domain của bạn).

## 1. `SKILL.md` frontmatter (Agent Skills spec)

Mỗi skill = 1 folder + `SKILL.md`. Frontmatter YAML bắt buộc:

```yaml
---
name: my-skill-name          # unique, lowercase, kebab-case
description: >-              # mô tả LÀM GÌ + KHI NÀO dùng (agent match theo field này)
  Clear description of what this skill does and when to use it.
---
```

- Nội dung markdown bên dưới = instructions + examples + guidelines.
- Nguồn spec & template: theo vendored skill library bạn dùng (`<skill-repo>/spec/`, `<skill-repo>/template/`).

## 2. File hướng dẫn (instruction files)

| File | Contract | Validator |
|------|----------|-----------|
| `AGENTS.md` | Có block `<!-- BEGIN shared:service-rules -->` … `<!-- END shared:service-rules -->`; < 24 KB | `[agents-md]`, `[agents-md-size]` |
| `CLAUDE.md` | Có dòng `@AGENTS.md`; chỉ phần đặc thù Claude | `[agents-md]` |
| `.github/copilot-instructions.md` | Block `gen:service-rules` = bản sao block `service-rules` | `[copilot-sync]` |
| `.claude/skills/.shared-skills.json` | Đường dẫn → SHA-256 của bản sinh | `sync-claude-skills -Check` |

Repo service: block `shared:hub` do `sync-service-context.ps1` quản lý — xem [service-context](../agents/service-context.md).

## 3. MCP và plugin

Cấu hình MCP server/plugin là của từng tool và từng máy (vd `.mcp.json`, plugin Claude, extension Copilot), không thuộc contract dùng chung. Workflow dùng chung không được phụ thuộc vào MCP/plugin riêng của một tool.

## Chưa áp dụng

- OpenAPI/Swagger, gRPC `.proto`: **N/A** cho hub. Tạo khi tài liệu hoá downstream service.
