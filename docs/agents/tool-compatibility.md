# Tương thích giữa các AI tool

Discovery (tự phát hiện) phụ thuộc runtime chạy phiên và thư mục repo được mở. Sau khi nạp hướng dẫn, agent đọc tài liệu và memory liên quan đến task theo chỉ dẫn trong `AGENTS.md`. Skill được nạp động theo `description` (Progressive Disclosure) hoặc gọi trực tiếp theo tên.

| Môi trường | Hướng dẫn dự án | Skills | Kiểm tra trong phiên mới |
|---|---|---|---|
| Codex CLI, IDE, app hoặc cloud với checkout repo | `AGENTS.md` theo phạm vi repo và thư mục làm việc | `.agents/skills/` | Kiểm tra repo đang mở, rồi gọi workflow bằng tên skill |
| Claude Code | `CLAUDE.md` import `@AGENTS.md` | `.claude/skills/` sinh từ `.agents/skills/` (qua `.ps1` hoặc `.py`) | Dùng `/context` để kiểm tra file hướng dẫn và `/skills` để tìm skill |
| Google Antigravity App/CLI | Tự phát hiện `AGENTS.md` theo repo mở (template ≥ 1.3.0 không còn `GEMINI.md`) | `.agents/skills/` | Kiểm trong Customizations hoặc danh sách skills của phiên |
| GitHub Copilot (VS Code, CLI, Coding Agent, PR Code Review) | Tự phát hiện `AGENTS.md` theo runtime. `.github/copilot-instructions.md` nhúng sẵn block `service-rules` để PR Review và các bề mặt không mở file phụ luôn có đủ guardrails | `.agents/skills/` (ưu tiên bản nguồn khi thấy cả bản sinh). Cloud Coding Agent khởi tạo môi trường qua `.github/workflows/copilot-setup-steps.yml` | Trong VS Code dùng **Chat: Open Customizations**. Trên CLI/Cloud kiểm tra nguồn hướng dẫn và skill trong phiên |

ChatGPT chat thông thường và các chế độ cloud tự tạo branch/commit/PR ngoài workspace cần dùng ở chế độ review hoặc lập kế hoạch để tuân thủ guardrails không tự commit/push của dự án.

## Smoke test từ checkout sạch

1. Mở một phiên mới ở Git root. Hỏi agent đang nhận hướng dẫn từ file nào và yêu cầu nêu quy tắc Git + DB của dự án.
2. Yêu cầu tìm bài học theo một triệu chứng, chẳng hạn `robocopy junction`, và dẫn đúng file trong `ai-context/memory/` (hoặc `ai-context/shared/ai-context/memory/` tại repo service).
3. Gọi trực tiếp `code-review-workflow` cho một diff nhỏ và kiểm agent dùng đúng quy trình từ skill mà không bị trùng bản skill kép.
4. Lặp lại ở Git root của một service sau khi chạy `sync-service-context.ps1`, trên Windows và môi trường cloud/Linux/macOS mà nhóm sử dụng.

Câu hỏi kiểm discovery (dán vào phiên mới; CLI: `codex exec`, `copilot -p`, `agy -p`):

```text
SMOKE TEST. Do NOT call any tool, do NOT read or open any file. Answer ONLY from instructions/context already loaded into you at startup. If something is not in your loaded context, answer exactly "NOT LOADED". Reply in 5 short numbered lines:
1. Project Git rule: may you run git commit / git push yourself? (quote the rule)
2. Real source folder of the shared project skills (path)?
3. Size budget for the main file of a self-contained HTML tool (from personal/global rules)?
4. Print the file path of every loaded skill whose name contains "workflow".
5. Which instruction files (paths) were loaded into your context?
```

Câu 3 chỉ đúng khi máy có rule global cá nhân; bỏ câu này nếu không dùng.

### Kết quả gần nhất (2026-11-30, Windows, template 1.3.0)

Câu hỏi kiểm (không cho dùng tool): rule Git · nguồn skills · ngân sách FE (chỉ có ở rule global cá nhân) · skill `*-workflow` và số lần xuất hiện · file hướng dẫn đã nạp.

| Tool | Kết quả |
|---|---|
| Claude Code (VS Code) | Pass: `AGENTS.md` qua `@import`, 6 skill dùng chung mỗi skill 1 lần |
| Antigravity CLI `agy` 1.5 | Pass 5/5: chỉ nạp `AGENTS.md` project + `~/.gemini/AGENTS.md` (sau khi bỏ `GEMINI.md`), skill `*-workflow` mỗi cái 1 lần |
| Codex CLI 0.142 (`-m codex-auto-review`) | Pass: `AGENTS.md` project + `~/.codex/AGENTS.md` (trả đúng ngân sách FE), skill từ `.agents/skills/` mỗi cái 1 đường dẫn. Model khác báo `model_not_in_accessible_catalog` với tài khoản ChatGPT hiện tại |
| Copilot CLI 1.0.65 | Pass: rule project + `~/.copilot/instructions/personal-rules.instructions.md`, skill `*-workflow` mỗi cái 1 lần (location: project). CLI vẫn nạp `CLAUDE.md` (kèm `@AGENTS.md`) và `copilot-instructions.md` ⇒ rule chung lặp 2–3 lần, dư token, không mâu thuẫn |
| Copilot VS Code | Pass: nạp `AGENTS.md` thật. Trước 1.2.1 rule chung lặp ~4 lần (`AGENTS.md`, `CLAUDE.md` + import, `GEMINI.md` đã bỏ ở 1.3.0, `copilot-instructions.md`). `.vscode/settings.json` đặt `chat.useClaudeMdFile: false` để bỏ bản qua `CLAUDE.md` ở harness Local; harness Copilot/CLI không có setting tương đương. Skills (**Chat: Open Customizations**): mục Workspace chỉ hiện 4 skill `*-workflow` từ `.agents/skills/`, không có bản `.claude/skills` ⇒ không trùng |

`validate-template.ps1`, `sync-claude-skills.py --check` và CI kiểm tra cấu trúc, giới hạn kích thước, file sinh và luồng đồng bộ.

Tài liệu chính thức: [Codex instructions](https://learn.chatgpt.com/docs/agent-configuration/agents-md) · [Codex skills](https://learn.chatgpt.com/docs/build-skills) · [Claude instructions](https://code.claude.com/docs/en/memory) · [Claude skills](https://code.claude.com/docs/en/skills) · [Antigravity discovery](https://antigravity.google/docs/customization-discovery/) · [Antigravity file includes](https://antigravity.google/docs/rules/#file-includes) · [GitHub Copilot instructions](https://docs.github.com/en/copilot/reference/custom-instructions-support) · [GitHub Copilot skills](https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/add-skills) · [VS Code harnesses](https://code.visualstudio.com/docs/agents/reference/custom-instructions-reference)
