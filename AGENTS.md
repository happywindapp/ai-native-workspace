# AGENTS.md — AI-Native Knowledge Hub (`{{workspace-root}}`)

> **NGUỒN RULE DUY NHẤT cho mọi AI tool.** Rule dùng chung CHỈ sửa ở file này.
> Xem ma trận discovery theo từng môi trường trong `docs/agents/tool-compatibility.md`.

## Workspace là gì

`{{workspace-root}}` là **knowledge hub điều phối AI** cho việc phát triển các hệ thống của bạn,
KHÔNG phải runtime microservices. Mã nguồn hệ thống thật ở root riêng (downstream targets).

## Context protocol (BẮT BUỘC trước khi viết/sửa code)

1. `ai-context/project-context.md` — mục tiêu + kiến trúc + downstream targets (đọc đầu tiên).
2. `docs/INDEX.md` → tài liệu liên quan trong `docs/` (**single source of truth**); thuật ngữ: `docs/glossary.md`.
3. Issue/PR đang xử lý là nguồn trạng thái task. Xem `ai-context/working/issues-open.md` để tìm tracker và `ai-context/working/sprint-current.md` khi cần bối cảnh sprint.
4. Tra `ai-context/memory/` theo service, chủ đề hoặc error string. Xem `ai-context/memory/README.md` để biết cách tra và ghi.
5. Trước khi sửa file trong 1 repo → đọc `<repo>/readme.md` (kiến thức toàn bộ repo).

- Code mâu thuẫn `docs/` → **tin `docs/`**, báo user chỗ lệch.
- Làm trên downstream target → dùng path của project đó (git root), không phải `{{workspace-root}}`.
- Khi mở thẳng repo service, dùng bootstrap của repo đó. Cách phân phối xem `docs/agents/service-context.md`.

<!-- BEGIN shared:service-rules -->
## Guardrails vận hành (BẮT BUỘC)

- **DB READ-ONLY:** chỉ `SELECT`/`SHOW`/`EXPLAIN`/metadata. Mọi INSERT/UPDATE/DELETE/DDL → viết SQL hoàn chỉnh, giải thích tác động, để user TỰ chạy. Mọi DB, mọi môi trường, kể cả khi user ra lệnh trực tiếp.
- **Git:** KHÔNG tự `git commit`/`git push`/`gh pr create`. Chuẩn bị (stage/message/PR body) xong → đưa lệnh cho user tự chạy. "review/check/verify/build" KHÔNG phải là cho phép commit.
- **Secrets:** không đọc/commit `server-config.md`, `.env*`, `*.local`; chỉ dùng `server-config.example.md` làm mẫu.
- **File ops:** đọc/ghi/sửa file thường → làm trực tiếp. Hành động phá hủy/bất thường → xác nhận trước.
- **Markdown mới:** chỉ trong `plans/` (plan, report), `docs/` (tài liệu kỹ thuật), `Documents/` (tài liệu cho người đọc), `ai-context/memory/` (bài học), `.agents/skills/` (skill), trừ khi user yêu cầu rõ.

## Clean code (BẮT BUỘC)

- **YAGNI · KISS · DRY.** Diff hẹp, chỉ đụng dòng cần. Không drive-by reformat/cleanup.
- **Comment:** mặc định KHÔNG; khi cần chỉ 1 dòng giải thích WHY.
- File < ~200 dòng, tách theo concern. Kiểm module/skill có sẵn trước khi tạo mới; sửa file hiện hữu, không tạo `*-v2`/`*-enhanced`.
- **Naming:** file kebab-case mô tả rõ mục đích. Code theo ngôn ngữ: Go/Rust snake_case; C#/Java PascalCase; JS/TS/Python/shell kebab-case.

## Code Quality Gates (BẮT BUỘC mọi task code)

- Build + test pass chưa phải xong: **self-review toàn diff** theo skill `code-quality-gates` rồi mới báo; báo cáo ghi `Self-review: N điểm — đã sửa X, còn Y (lý do)`.
- Backend/API: phân trang ở DB · log lỗi gốc, trả lỗi đã che · không trả ORM entity · tên field = tên cột · `Validate()` ở request DTO + guard nil · tách DDL/backfill · index cho query mới.
- **Ngã rẽ thiết kế** (convention cũ vs chuẩn mới, diff nhỏ vs scale, breaking contract, nghiệp vụ chưa rõ) ⇒ HỎI user, đưa phương án Recommended + trade-off.

## Ngôn ngữ & phong cách

- Trả lời **tiếng Việt** có đủ dấu; giữ nguyên thuật ngữ tiếng Anh, tên file, identifier, log, error message.
- **Song ngữ thuật ngữ then chốt:** `English term (thuật ngữ tiếng Việt)` khi nhắc lần đầu, vd `Idempotency (tính lũy đẳng)`. Không dịch mọi từ.
- Report: ngắn gọn, câu hỏi chưa giải quyết để cuối.
<!-- END shared:service-rules -->

Máy Windows của hub cài tool per-user dưới `C:\_devtools\<tool>\`.

## Skills dùng chung

- Nguồn thật: `.agents/skills/<skill>/SKILL.md`. Sau khi sửa skill, chạy `pwsh scripts/sync-claude-skills.ps1` (hoặc `python3 scripts/sync-claude-skills.py` trên môi trường không có `pwsh`) rồi đưa bản sinh `.claude/skills/` vào cùng thay đổi.
- Workflow chuẩn là skill: `feature-workflow`, `debug-workflow`, `code-review-workflow`, `refactor-workflow`, `pr-description`, `code-quality-gates`.
- Quy ước viết skill: `.agents/skills/README.md`.
- Không dùng `.agents/rules/` hay `.agents/workflows/` (Antigravity): rule chung ở file này, workflow là skill.

## Memory protocol (mọi tool)

- Bài học dùng chung → ghi cùng lượt vào một file `ai-context/memory/<kebab-case>.md` theo format trong `ai-context/memory/README.md` (đủ frontmatter `applies-to`, `date`, `service`, `tags`) và thêm vào mục lục. Phiên không có hub (repo service, cloud) ⇒ ghi bài học trong bàn giao và gắn nhãn `memory-candidate` (`docs/agents/triage-labels.md`). Memory riêng của tool dành cho tuỳ chọn cá nhân.
- Rule (luật luôn áp dụng) KHÔNG để trong `memory/` → sửa file này (giữ dưới 24 KB). Checklist dài → skill.
- Không ghi noise debug tạm thời, secret, giá trị môi trường thật.

## Trạng thái làm việc

- **Issue:** tracker ngoài là nguồn chân lý (cách thao tác: `docs/agents/issue-tracker.md`, nhãn triage: `docs/agents/triage-labels.md`); `ai-context/working/issues-open.md` chỉ chứa link/query — không chép issue vào đó.
- **Bàn giao:** ghi ở issue/PR hoặc trả trong phiên nếu chưa được phép cập nhật tracker. Gồm repo và branch/SHA, việc đã làm, kết quả kiểm tra, bước tiếp theo.
- **ADR:** `docs/decisions/` (KHÔNG phải `docs/adr/`); quy ước domain docs: `docs/agents/domain.md`.
- **`sprint-current.md`:** chỉ giữ mục tiêu & bối cảnh cấp sprint (cập nhật đầu sprint hoặc khi đổi kế hoạch). Không ghi log từng task vào file này trên nhánh code để tránh merge conflict giữa các agent chạy song song.

## Quyền sửa file giữa các AI

| File | Ai sửa |
|------|--------|
| `AGENTS.md`, `.agents/skills/`, `ai-context/`, `docs/` | Vùng chung — mọi AI sửa được khi task cần |
| `CLAUDE.md` / `.github/copilot-instructions.md` | Chỉ tool tương ứng (phần đặc thù tool) |

## Đường dẫn chuẩn

- Plans: `{{workspace-root}}\plans\` · Reports: `{{workspace-root}}\plans\reports\` · Docs: `{{workspace-root}}\docs\`
- Prompt vận hành template (init/autofill/system-docs/sync-docs): `ai-context/prompts/`.
