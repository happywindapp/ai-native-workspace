# AI Memory (dùng chung mọi AI tool)

> Bài học dùng chung nằm trong Git để các agent đọc được theo checkout. Mỗi bài học là một file có thể tìm theo service, chủ đề, triệu chứng hoặc error string.

## Tra theo task

Tìm theo triệu chứng hoặc tên service, rồi mở bài học phù hợp và đối chiếu với mã hiện tại. Ví dụ:

```shell
git grep -ilE 'robocopy|junction' ai-context/memory
# hoặc dùng ripgrep nếu máy đã cài: rg -il 'robocopy|junction' ai-context/memory
```

Trong repo service, tìm thêm dưới `ai-context/shared/ai-context/memory/` nếu repo có bản đồng bộ. Khi bài học chỉ xuất hiện trong phiên service, đưa nó vào bàn giao để chuyển về hub.

## Ranh giới

- **Bài học** (Triệu chứng → Nguyên nhân → Cách xử lý) → ở đây.
- **Rule** (luôn áp dụng) → `AGENTS.md`. **Checklist/quy trình dài** → skill trong `.agents/skills/`. **Fact kiến trúc/nghiệp vụ** → `docs/`.
- Không ghi noise debug tạm thời, secret, giá trị môi trường thật.

## Format 1 file

Tên file kebab-case mô tả vấn đề, vd `gotcha-grpc-timeout-default.md`.

```markdown
---
applies-to: all
date: YYYY-MM-DD
service: workspace
tags: [git, scaffold]
---
# <Tiêu đề ngắn>

- **Triệu chứng:** ...
- **Nguyên nhân:** ...
- **Cách xử lý đúng:** ...
```

`applies-to` nhận `all`, `claude`, `codex`, `copilot` hoặc `antigravity`; `service` là key trong manifest hoặc `workspace`. Không dùng link Markdown tương đối trong bài học — bài học được chép riêng lẻ sang repo service nên link sẽ hỏng; ghi đường dẫn ở hub dạng text, vd `docs/agents/service-context.md` (validator `[memory-link]`).

Ghi một file cho mỗi bài học để các task song song có thể bổ sung độc lập, rồi thêm 1 dòng vào mục lục. Mục lục liệt kê **mọi** bài học; validator cảnh báo `[memory-index]` khi thiếu.

## Mục lục

- [scaffold-robocopy-copies-skill-junctions.md](scaffold-robocopy-copies-skill-junctions.md) — `all` · sự cố khi sao chép layout dùng junction cũ
- [agent-discovery-stops-at-repo-root.md](agent-discovery-stops-at-repo-root.md) — `all` · phiên mở ở repo service cần bootstrap trong checkout
- [migrate-old-inline-adr-table-holds-project-decisions.md](migrate-old-inline-adr-table-holds-project-decisions.md) — `all` · nâng cấp từ 1.0.0: bảng ADR inline cũ có thể chứa quyết định dự án, đừng xoá cả mục
- [claude-code-plugins-auto-routing.md](claude-code-plugins-auto-routing.md) — `claude` · plugin tự chọn theo ý định; đọc source plugin cộng đồng; hookify không global
