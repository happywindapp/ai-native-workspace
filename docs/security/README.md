# Security — Hub `{{workspace-root}}`

> Hub không có auth flow/người dùng cuối. "Security" ở đây = **guardrails vận hành AI** + **xử lý secrets**.
> Rule đang áp dụng: `AGENTS.md` (mọi tool). Auth/permission của hệ thống thật → downstream.

## 1. Guardrails cứng

| Luật | Rule chữ | Chặn bằng cấu hình |
|------|----------|--------------------|
| **DB READ-ONLY** | `AGENTS.md` — lệnh ghi/xoá/DDL → viết SQL cho user tự chạy | `*_USER` của datastore là tài khoản chỉ có quyền đọc ([server-config.example.md](../../server-config.example.md)) |
| **Git thủ công** | `AGENTS.md` — không tự `git commit`/`git push`/`gh pr create` | Claude Code: `.claude/settings.json` `permissions.deny` ở hub, gộp sang repo service bởi `sync-service-context.ps1` |
| **Secrets** | `AGENTS.md` — không đọc/commit `server-config.md`, `.env*`, `*.local` | `.gitignore` |

Lý do và giới hạn: [ADR 0005](../decisions/0005-hard-guardrails-over-text-rules.md).

## 2. Xử lý secrets

**File nhạy cảm — chỉ tham chiếu, KHÔNG đưa giá trị vào docs/commit:**

| File | Chứa gì | Trạng thái |
|------|---------|-----------|
| `server-config.md` | Credentials môi trường dev/UAT: datastore, message queue, endpoint service | Gitignored; mẫu ở `server-config.example.md` |
| `.env*`, `*.local` | Biến môi trường cục bộ | Gitignored |

**Khi tài liệu hoá:** liệt kê TÊN biến/endpoint, KHÔNG chép password/token. Cần kết nối → trỏ tới `server-config.md`.

## 3. N/A cho hub

- Auth flow (OAuth/JWT/session), permission matrix role×resource, rate limiting → thuộc hệ thống thật, không thuộc hub.
