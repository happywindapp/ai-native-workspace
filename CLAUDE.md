# CLAUDE.md — AI-Native Knowledge Hub (`{{workspace-root}}`)

> [AUTO-LOAD] Claude Code. Rule dùng chung mọi AI nạp từ `AGENTS.md` qua dòng import dưới — KHÔNG chép rule chung vào đây.
> File này chỉ chứa phần đặc thù Claude Code.

@AGENTS.md

## Đặc thù Claude Code

- Luật cá nhân xuyên-project: `~/.claude/CLAUDE.md` + `~/.claude/rules/*` (auto-load, chỉ Claude thấy). Luật nào tool khác cũng cần ⇒ đưa vào `AGENTS.md`.
- Skills project: `.claude/skills/` chứa bản sinh từ `.agents/skills/`, được đưa vào Git. Skill cá nhân xuyên-project nằm trong `~/.claude/skills/`.
- Memory: auto-memory `~/.claude/projects/<workspace>/memory/` là riêng Claude; finding mà tool khác cần biết ⇒ ghi thêm vào `ai-context/memory/` (protocol trong `AGENTS.md`).
- Self-review: dùng skill `code-quality-gates`. Gọi agent `code-reviewer` khi môi trường có agent này.

## Plugin ưu tiên (Claude Code)

> Claude tự gọi plugin theo bảng ý định ở `~/.claude/rules/plugin-routing.md` — user không cần gõ lệnh.
> Máy chưa có file đó hoặc chưa cài plugin tương ứng ⇒ bỏ qua dòng đó, làm như bình thường.
> Block dưới tự sinh từ `template.config.json` (`services[].stack/tier`) — đừng sửa tay; dòng đặc thù project ghi BÊN DƯỚI block.

<!-- BEGIN gen:plugin-hints -->
- (chạy `scripts/apply-template.ps1` để sinh)
<!-- END gen:plugin-hints -->
