# Migrate workspaces lên template 1.3.2

Quyết định đã chốt (2026-11-30): domain skill chỉ giữ global `~/.claude/skills/`; chỉ migrate hub, không sync repo service; `_cabon` làm pilot, dừng duyệt trước khi làm tiếp.

## Trạng thái

| Workspace | Bản cũ | Trạng thái |
|---|---|---|
| `_cabon` | pre-1.0 (junction, GEMINI.md) | ✅ 2026-11-30 — validator 0/0 (PS 7 + 5.1), smoke Claude + Copilot CLI pass, Codex chưa (hết quota) |
| `_bond`, `_BPM`, `_COMS`, `_work` | pre-1.0 / không stamp | ✅ 2026-11-30 — validator 0/0 (PS 7 + 5.1) |
| `_web_tool` (git), `CV` (git) | 1.0.0 / không stamp | ✅ như trên — chờ user commit |
| `_AutoUploadMFT`, `_core_api_gateway`, `_ITSM`, `_KrxStp`, `_market`, `_PriceBoard`, `_tools` | 1.0.0 | ✅ như trên |

Phần cơ học (bước 1–3, 6–7, 9–10 và gỡ `.agent/rules|workflows`) chạy bằng script scratchpad `migrate-workspace-mechanical.ps1`; backup mỗi workspace ở `.template-backup/pre-1.3.2-261130-13xx/`. `hsc-tools-workspace-map` (chỉ có ở `_tools`) đã đưa lên global `~/.claude/skills/`. `_BPM` có ADR 0001 riêng ⇒ ADR template 0002–0006.

## Quy trình mỗi workspace (rút từ `_cabon`)

1. **Backup** vào `<ws>/.template-backup/pre-1.3.2-<yyMMdd-HHmm>/`: file gốc root, `.github/copilot-instructions.md`, `.vscode/settings.json`, `.claude/settings.json`, robocopy `/XJ` cho `ai-context`, `docs`, `scripts`; ghi target các junction vào `junctions.txt`.
2. **Skills:** gỡ junction `.agents/skills`, `.github/skills`, `.gemini/skills` bằng `[IO.Directory]::Delete` (không đệ quy). Xóa `.gemini/` nếu rỗng. Chép `.agents/skills/` của template. Domain skill ở `ai-context/skills/` ⇒ xác nhận có bản global rồi gỡ (so hash; bản khác ⇒ giữ bản mới hơn ở global).
3. **Scripts:** chép `apply-template`, `validate-template`, `sync-claude-skills.{ps1,py}`, `sync-service-context`, `check-service-context`, `workspace-files`, `snapshot-links`, `update-ai-clis`, `link-shared-skills` (shim). KHÔNG chép `test-template.ps1` (chỉ dành cho template). Gộp `scripts/README.md`.
4. **`AGENTS.md`:** khung template + phần dự án (mô tả, bảng service, pattern bắt buộc riêng đưa vào block `shared:service-rules`). Hợp nhất nội dung lệch giữa AGENTS/CLAUDE/GEMINI/copilot cũ.
5. **`CLAUDE.md`:** adapter template + dòng plugin riêng dưới block `gen:plugin-hints`. **Copilot:** adapter template + 1 dòng domain. **Xóa `GEMINI.md`.**
6. **Cấu hình:** gộp `.vscode/settings.json` (`chat.useAgentsMdFile: true`, `chat.useClaudeMdFile: false`); union `permissions.deny` vào `.claude/settings.json` (giữ key cũ); chép `.gitattributes`; `.gitignore` thêm `.claude/settings.local.json`, `.claude/agent-memory/`, `.template-backup/`, `.vscode/*` + `!.vscode/settings.json`, `.antigravity/`, `.serena/`.
7. **Docs:** chép `docs/agents/*`. ADR template: nếu `docs/decisions/0001…` đã có ADR dự án ⇒ đánh số nối tiếp (vd 0006–0010), thay `{{workspace-root}}`, thêm vào `decisions/README.md`. Link `docs/agents/` + ADR mới trong `docs/INDEX.md`. Thêm ghi chú DB read-only vào `server-config.example.md`.
8. **Memory:** thêm frontmatter (`applies-to`, `date` = ngày sửa file, `service` = key manifest hoặc `workspace`, `tags`) cho từng bài học; gỡ link tương đối; bài học thực chất là rule (đã có trong `AGENTS.md`/skill) ⇒ gỡ — user chốt gỡ hẳn `bilingual-technique-names-in-explanations.md` (nội dung đã nằm đủ trong block `shared:service-rules`); `code-quality-gates-self-review-checklist-design-forks.md` cũng gỡ hẳn (checklist đã có ở skill, user chốt không giữ nguồn gốc). Chép 3 bài học template. Viết lại `memory/README.md` theo template, mục lục đủ.
9. **Prompts:** thay bằng 4 prompt template; gỡ 5, 6 và `feature/review/debug/refactor.md` (đã thành workflow skill).
10. **Config:** thêm `"templateVersion": "1.3.2"`; `services[].repo` là đường dẫn checkout local.
11. Chạy `sync-claude-skills.ps1 -Root`, `apply-template.ps1 -Root`, `validate-template.ps1 -Root` (PS 7 + 5.1), smoke test Claude/Copilot/Codex.

## Không đổi (dữ liệu dự án)

`issues-open.md`/`sprint-current.md` đang chứa bảng issue/log chi tiết — giữ nguyên, chỉ chuyển khi dự án có tracker ngoài.
