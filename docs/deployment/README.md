# Deployment — Hub `{{workspace-root}}`

> Hub không deploy lên server. "Deployment" ở đây = **bảo trì bộ công cụ AI** + **cấu hình môi trường agent**.
> Deploy hệ thống thật (các service, CI/CD, env dev/uat/prod) → downstream, không thuộc hub.

## 1. Cập nhật AI CLI

`scripts/update-ai-clis.ps1` — cập nhật 4 CLI cùng lúc:

| CLI | Cách update | Nguồn |
|-----|-------------|-------|
| `claude` (Claude Code) | native installer: `claude update` | tự update |
| `agy` (Antigravity CLI) | `agy update` | tự update |
| `codex` | `npm install -g @openai/codex@latest` | npm global |
| `copilot` | `npm install -g @github/copilot@latest` | npm global |

```powershell
pwsh ./scripts/update-ai-clis.ps1            # update thật
pwsh ./scripts/update-ai-clis.ps1 -DryRun    # xem trước, không cài
```

CLI chưa cài → `skipped`; lệnh update lỗi → `error` (exit 1). Gemini CLI đã bỏ: free tier ngừng hỗ trợ (11/2026), dùng Antigravity. Cuối chạy in bảng Before/After/Status.

## 2. Đồng bộ skills và context

- Sau khi sửa `.agents/skills/`: `pwsh scripts/sync-claude-skills.ps1` (hoặc `python3 scripts/sync-claude-skills.py`).
- Repo service: `scripts/sync-service-context.ps1` — xem [service-context](../agents/service-context.md).
- Kiểm tra trước khi commit: `scripts/validate-template.ps1` và `scripts/test-template.ps1` (CI chạy cả PowerShell 7 và 5.1).

## 3. Biến môi trường agent (KHÔNG commit secrets)

Danh sách biến gom **theo tier** sinh từ `template.config.json` — xem [server-config.example.md](../../server-config.example.md)
(khối `gen:env`) và [Service Registry](../services-registry.md). Giá trị thật sống trong `server-config.md` (gitignored)
hoặc secret manager; mỗi tool tự nạp biến theo cơ chế riêng. Tài khoản DB cho agent chỉ có quyền đọc.

## 4. Cài dev tool

- Mọi tool dưới `C:\_devtools\<tool>\`, per-user (không admin), `PrependPath=0`, tự quản PATH ở User scope.
- Backup PATH ra file timestamp trong thư mục tool trước khi sửa env.
