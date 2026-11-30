# GEMINI.md — AI-Native Knowledge Hub (`{{workspace-root}}`)

> Gemini CLI import `AGENTS.md` bằng dòng dưới. Google Antigravity tự phát hiện `AGENTS.md` và coi dòng này là tham chiếu file.

@AGENTS.md

## Đặc thù Gemini CLI / Antigravity

- Skills project nằm ở `.agents/skills/`.
- Antigravity: KHÔNG dùng `.agent/rules` / `.agents/rules` hay `.agents/workflows` cho rule chung — rule ở `AGENTS.md`, workflow là skill trong `.agents/skills/`.
- Kiểm tra context đã nạp: Gemini CLI `/memory show` phải thấy nội dung `AGENTS.md`.
- `save_memory` ghi vào `~/.gemini/GEMINI.md` (riêng Gemini); bài học tool khác cần biết ⇒ ghi thêm vào `ai-context/memory/`.
