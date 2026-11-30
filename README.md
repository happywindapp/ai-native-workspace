# ai-native-workspace

Khung thư mục (scaffold) để **nhiều AI coding agent** — Claude Code, GitHub Copilot, GPT Codex, **Google Antigravity** —
cùng làm việc trên một hệ **microservices** với **một nguồn tài liệu duy nhất** (`docs/` là single source of truth).

`AGENTS.md` giữ rule chung. `.agents/skills/` giữ workflow dùng chung. Khi mở trực tiếp repo service, [đồng bộ bootstrap và context đã chọn](docs/agents/service-context.md) vào Git root của service. Xem [ma trận tương thích](docs/agents/tool-compatibility.md) cho Codex, Claude Code, Antigravity và Copilot.

## Vì sao

- **Context dùng chung** — agent tra tài liệu và bài học trong checkout mà phiên làm việc mở.
- **DRY** — tên/stack/endpoint service khai 1 lần ở manifest; docs khác tham chiếu hoặc sinh tự động.
- **Cấu hình môi trường** — giữ giá trị thật trong file local; scaffold xử lý `server-config.example.md`.

## Cấu trúc

```text
ai-native-workspace/
├── AGENTS.md                               # ★ RULE DÙNG CHUNG mọi AI (nguồn duy nhất)
├── CLAUDE.md                               # adapter mỏng: `@AGENTS.md` + phần đặc thù Claude
├── .github/copilot-instructions.md         # adapter Copilot (kèm block gen:service-rules)
├── .github/workflows/                      # CI validate + copilot-setup-steps.yml
├── .vscode/settings.json                   # tuỳ chọn cho VS Code Local harness
├── .gitattributes                          # chuẩn hoá LF/CRLF đa nền tảng
├── .agents/skills/                         # ★ SKILLS DÙNG CHUNG (chuẩn mở SKILL.md, có commit)
├── .claude/skills/                         # bản sinh từ .agents/skills, có commit
├── .claude/settings.json                   # deny git commit/push/gh pr create (ADR 0005)
├── template.config.json                    # ★ NGUỒN KHAI BÁO DUY NHẤT (services/scalars)
├── server-config.example.md                # mẫu env → copy thành server-config.md (gitignored)
├── ai-context/
│   ├── project-context.md                  # đọc đầu tiên: mục tiêu + kiến trúc
│   ├── working/{sprint-current,issues-open}.md
│   ├── memory/                             # bài học dùng chung (frontmatter applies-to/date/service/tags)
│   └── prompts/                            # 4 prompt vận hành template (init/autofill/system-doc/sync-docs)
├── docs/                                   # SINGLE SOURCE OF TRUTH
│   ├── INDEX.md · glossary.md · services-registry.md · agents/
│   └── business/ architecture/ data-models/ api-contracts/
│       security/ deployment/ diagrams/ decisions/
├── scripts/
│   ├── apply-template.ps1                  # điền template từ manifest
│   ├── sync-claude-skills.{ps1,py}         # sinh bản Claude từ nguồn chung (PowerShell / Python 3)
│   ├── sync-service-context.ps1            # phân phối rule, skills, memory vào Git root service
│   └── check-service-context.ps1           # kiểm drift mọi repo service đã đăng ký
└── note.md
```

## Quick start

1. **Điền 1 file** — mở [`template.config.json`](template.config.json):
   - `scalars`: `workspace-root`, `company`, hệ ngoài (`core-system`, `exchange`, `depository`)…
   - `services[]`: mỗi service `{ key, name, tier, stack, repo, baseUrlEnv }` — tên service **chỉ khai ở đây**; `repo` là đường dẫn checkout local (tuyệt đối hoặc tương đối với hub) để `check-service-context.ps1` tìm repo.
   - `datastores[]`, `messaging[]`.

2. **Chạy 1 lệnh:**

   ```bash
   # PowerShell 7 (cross-platform)
   pwsh scripts/apply-template.ps1
   pwsh scripts/apply-template.ps1 -DryRun        # xem trước, không ghi

   # Windows PowerShell 5.1 (không có pwsh)
   powershell -ExecutionPolicy Bypass -File scripts/apply-template.ps1
   ```

   Script thay token `{{...}}` trong danh sách file scaffold, **tự sinh** bảng Service Registry + env theo tier, và stamp
   `.template-version` (ghi `templateVersion` lấy từ manifest + ngày apply — file này **có commit**, không xoá,
   để lần sau biết project đang ở bản template nào khi cần merge nâng cấp).

3. **Kiểm tra kết quả điền:**

   ```bash
   pwsh scripts/validate-template.ps1
   # hoặc: powershell -ExecutionPolicy Bypass -File scripts/validate-template.ps1
   ```

   Validator kiểm token dự án sau khi apply, link ở các index, adapter và bản skills sinh cho Claude.

4. **Đồng bộ khi thay đổi.** Sau khi sửa skill, chạy `pwsh scripts/sync-claude-skills.ps1` (hoặc `python3 scripts/sync-claude-skills.py` trên Linux/cloud không có `pwsh`). Đưa nguồn và bản sinh vào cùng thay đổi. Nếu dùng repo service riêng, làm theo [hướng dẫn đồng bộ context](docs/agents/service-context.md).

5. **Rà soát và commit.** Giữ `template.config.json` để sinh lại các bảng và đồng bộ service. Giá trị inline được điền khi file còn token; khi đổi giá trị đã điền, cập nhật các chỗ sử dụng tương ứng. Giữ `.template-version` để biết bản scaffold đã apply.

## Cơ chế

| Loại | Ví dụ | Script xử lý? |
|------|-------|---------------|
| Token dự án | `{{workspace-root}}`, `{{service-a}}`, `{{oms-service}}` | ✅ Thay từ manifest, ✅ `validate-template.ps1` báo lỗi nếu còn sót |
| Token lúc-dùng | `{{repo}}`, `{{host}}`, `{{tên feature}}` | ❌ Giữ nguyên (điền khi chạy prompt/copy config) |
| Gợi ý plugin Claude Code | `<!-- BEGIN gen:plugin-hints -->` trong `CLAUDE.md` | ✅ Suy ra từ `services[].stack` + `tier` (LSP, docs, review, security) |
| Bảng tự sinh | giữa `<!-- BEGIN gen:NAME -->` … `<!-- END -->` | ✅ Sinh lại từ `services`, đừng sửa tay |
| `templateVersion` | field trong `template.config.json` | ✅ Stamp vào `.template-version` khi apply, không tự thay trong `.md` |

Tên service sống **chỉ trong `services[]`**; `tokenMap` nối token inline tới một field service qua `@svc:<key>:<field>`.

## Service tiers

Service phân theo tầng vai trò — map được mọi hệ microservice, không kẹt số lượng:

| Tier | Vai trò |
|------|---------|
| `frontend` | Web/mobile app người dùng cuối |
| `bff` | Backend-for-frontend / API gateway / edge |
| `gateway` | Reverse proxy / ingress (nếu tách khỏi bff) |
| `domain` | Service nghiệp vụ (mỗi bounded context 1 service) |
| `integration` | Adapter hệ ngoài (bank, SOAP, message protocol…) |
| `infra` | CI/CD, observability, shared contracts (proto/OpenAPI) |

## Skills dùng chung (chuẩn mở SKILL.md)

Sửa skill ở [`.agents/skills/`](.agents/skills/README.md). Bản sinh `.claude/skills/` được Git theo dõi để phiên trên checkout sạch có các workflow. CI kiểm drift (lệch nội dung) trên Windows và Linux.

### Nâng cấp project đã apply bản cũ

1. Merge các file template mới và giữ dữ liệu dự án đã điền, settings riêng, memory riêng và skills tự viết.
2. Nếu `.agents/skills` vẫn trỏ tới `ai-context/skills`, chuyển các skill muốn giữ vào thư mục thật `.agents/skills/`. Rà các link cũ `.github/skills`, `.gemini/skills`, `.agent/skills` và dọn link còn trỏ đến bản cũ sau khi đã kiểm tra target.
3. Bỏ rule ignore `.claude/skills` trong project đích. Nếu `.claude/skills` đang là junction cũ trỏ đúng nguồn, chạy `pwsh scripts/sync-claude-skills.ps1 -MigrateJunction`. Với thư mục thật đang có skill riêng, giữ các skill đó và xử lý file trùng tên trước khi đồng bộ.
4. Từ 1.3.0: xoá `GEMINI.md` (validator cảnh báo `[legacy]`). Từ 1.3.1: thêm `.claude/settings.json` từ template; nếu project đã có file này, chỉ bổ sung các rule còn thiếu vào `permissions.deny` (validator báo lỗi `[claude-settings]` khi thiếu). Từ 1.3.2: bài học trong `ai-context/memory/` không dùng link tương đối (`[memory-link]`); chạy lại `sync-service-context.ps1` một lần cho từng service để manifest có `autoServiceMemory` (trước đó `-Check` báo lệch).
5. Chạy `pwsh scripts/validate-template.ps1` rồi thực hiện [smoke test](docs/agents/tool-compatibility.md#smoke-test-từ-checkout-sạch) trong phiên mới. Rà cấu hình cá nhân nếu đã từng lưu protocol onboarding cũ ở mức global.

## Lịch sử phiên bản

| Version | Thay đổi chính |
|---|---|
| 1.3.2 | `check-service-context.ps1` kiểm drift mọi repo service đã đăng ký · `sync-service-context` cảnh báo link hỏng trong snapshot (`-Check` báo lỗi) và lưu `autoServiceMemory` vào manifest · `apply-template -SyncRulesOnly` chỉ đồng bộ block Copilot; service không có `baseUrlEnv` (thư viện) hiện `-` trong registry và không sinh dòng env · validator: `[claude-settings]` (hub đủ deny rule), `[memory-link]` (bài học không có link tương đối), description skill 1 dòng · smoke test kiểm bằng mã GUID · hướng dẫn nâng cấp bổ sung các bước 1.3.x |
| 1.3.1 | `docs/` bỏ hết nội dung riêng của Claude (`~/.claude/*`, subagent), ADR tách file `docs/decisions/0001…0005` · chặn cứng `git commit`/`push`/`gh pr create` bằng `.claude/settings.json` (gộp sang repo service khi sync) + quy ước tài khoản DB chỉ-đọc · nhãn `memory-candidate` để đưa bài học từ repo service/cloud về hub · bỏ prompt 5, 6 (thay bằng smoke test trong `tool-compatibility.md`) · `sync-service-context` cảnh báo `GEMINI.md` sót · mục lục memory phải đủ, bỏ `applies-to: gemini` |
| 1.3.0 | Bỏ `GEMINI.md`: Antigravity đọc `AGENTS.md` native, Gemini CLI free tier đã ngừng. Validator cảnh báo `[legacy]` khi còn file; project cũ và repo service xóa tay. `.agents/skills/README.md`, docs, prompt, sơ đồ cập nhật theo |
| 1.2.1 | Test và CI chạy cả Windows PowerShell 5.1 · `.vscode/settings.json` tắt `chat.useClaudeMdFile` để Copilot không nạp lặp `AGENTS.md` qua `CLAUDE.md` · `update-ai-clis.ps1` thay Gemini CLI bằng `agy` · ghi kết quả smoke test từng tool |
| 1.2.0 | `.claude/skills/` thành bản sinh có commit (`sync-claude-skills`) · `sync-service-context.ps1` phân phối rule/skills sang repo service · memory có frontmatter `service`/`tags` |
| 1.1.0 | `AGENTS.md` là nguồn rule duy nhất · skills thật ở `.agents/skills/` · issue theo tracker ngoài |

## Workflow đa-AI

- `ai-context/prompts/` giữ các prompt vận hành theo nhu cầu. Dùng prompt 2 khi cần điền docs từ source, prompt 3 khi cần tổng hợp hệ thống, prompt 4 khi docs lệch với thay đổi.
- Lần đầu mở repo hoặc đổi runtime, chạy [câu hỏi kiểm discovery](docs/agents/tool-compatibility.md#smoke-test-từ-checkout-sạch). Cách tra và ghi memory nằm trong `AGENTS.md` (memory protocol).
- Trạng thái task theo issue/PR. Khi chuyển agent, giữ repo và branch/SHA, việc đã làm, kết quả kiểm tra và bước tiếp theo ở cùng một nơi.

## Quy ước & an toàn

- Tài liệu sống ở `docs/`, **không nhân bản** trong từng repo.
- `server-config.md` (giá trị thật) **không bao giờ commit** — đã có trong [`.gitignore`](.gitignore). Dùng `server-config.example.md` làm mẫu.
- Vendored skill/plugin repos đã gitignore — clone riêng hoặc dùng git submodule.
- DB read-only cho agent; agent không tự `git commit`/`push` (xem guardrails trong `AGENTS.md`).
