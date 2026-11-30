# Tương thích giữa các AI tool

Discovery (tự phát hiện) phụ thuộc runtime chạy phiên và thư mục repo được mở. Sau khi nạp hướng dẫn, agent đọc tài liệu và memory liên quan đến task theo chỉ dẫn trong `AGENTS.md`. Skill được nạp động theo `description` (Progressive Disclosure) hoặc gọi trực tiếp theo tên.

| Môi trường | Hướng dẫn dự án | Skills | Kiểm tra trong phiên mới |
|---|---|---|---|
| Codex CLI, IDE, app hoặc cloud với checkout repo | `AGENTS.md` theo phạm vi repo và thư mục làm việc | `.agents/skills/` | Kiểm tra repo đang mở, rồi gọi workflow bằng tên skill |
| Claude Code | `CLAUDE.md` import `@AGENTS.md` | `.claude/skills/` sinh từ `.agents/skills/` (qua `.ps1` hoặc `.py`) | Dùng `/context` để kiểm tra file hướng dẫn và `/skills` để tìm skill |
| Google Antigravity App/CLI | Tự phát hiện `AGENTS.md` và `GEMINI.md` theo repo mở | `.agents/skills/` | Kiểm trong Customizations hoặc danh sách skills của phiên |
| Gemini CLI | `GEMINI.md` import `@AGENTS.md` | `.agents/skills/` | Dùng `/memory show` và `/skills list` |
| GitHub Copilot (VS Code, CLI, Coding Agent, PR Code Review) | Tự phát hiện `AGENTS.md` theo runtime. `.github/copilot-instructions.md` nhúng sẵn block `service-rules` để PR Review và các bề mặt không mở file phụ luôn có đủ guardrails | `.agents/skills/` (ưu tiên bản nguồn khi thấy cả bản sinh). Cloud Coding Agent khởi tạo môi trường qua `.github/workflows/copilot-setup-steps.yml` | Trong VS Code dùng **Chat: Open Customizations**. Trên CLI/Cloud kiểm tra nguồn hướng dẫn và skill trong phiên |

ChatGPT chat thông thường và các chế độ cloud tự tạo branch/commit/PR ngoài workspace cần dùng ở chế độ review hoặc lập kế hoạch để tuân thủ guardrails không tự commit/push của dự án.

## Smoke test từ checkout sạch

1. Mở một phiên mới ở Git root. Hỏi agent đang nhận hướng dẫn từ file nào và yêu cầu nêu quy tắc Git + DB của dự án.
2. Yêu cầu tìm bài học theo một triệu chứng, chẳng hạn `robocopy junction`, và dẫn đúng file trong `ai-context/memory/` (hoặc `ai-context/shared/ai-context/memory/` tại repo service).
3. Gọi trực tiếp `code-review-workflow` cho một diff nhỏ và kiểm agent dùng đúng quy trình từ skill mà không bị trùng bản skill kép.
4. Lặp lại ở Git root của một service sau khi chạy `sync-service-context.ps1`, trên Windows và môi trường cloud/Linux/macOS mà nhóm sử dụng.

`validate-template.ps1`, `sync-claude-skills.py --check` và CI kiểm tra cấu trúc, giới hạn kích thước, file sinh và luồng đồng bộ.

Tài liệu chính thức: [Codex instructions](https://learn.chatgpt.com/docs/agent-configuration/agents-md) · [Codex skills](https://learn.chatgpt.com/docs/build-skills) · [Claude instructions](https://code.claude.com/docs/en/memory) · [Claude skills](https://code.claude.com/docs/en/skills) · [Antigravity discovery](https://antigravity.google/docs/customization-discovery/) · [Antigravity file includes](https://antigravity.google/docs/rules/#file-includes) · [Gemini CLI context](https://geminicli.com/docs/cli/gemini-md/) · [GitHub Copilot instructions](https://docs.github.com/en/copilot/reference/custom-instructions-support) · [GitHub Copilot skills](https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/add-skills) · [VS Code harnesses](https://code.visualstudio.com/docs/agents/reference/custom-instructions-reference)
