# AI Memory (dùng chung mọi AI tool)

> Bài học dùng chung nằm trong Git để các agent đọc được theo checkout. Mỗi bài học là một file có thể tìm theo service, chủ đề, triệu chứng hoặc error string.

## Tra theo task

Tìm theo triệu chứng hoặc tên service, rồi mở bài học phù hợp và đối chiếu với mã hiện tại. Ví dụ:

```shell
rg -il 'robocopy|junction' ai-context/memory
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
applies-to: all            # all | claude | codex | copilot | antigravity
date: YYYY-MM-DD           # ngày phát hiện
service: workspace         # key trong manifest hoặc workspace
tags: [git, scaffold]      # từ khóa thường gặp khi tìm
---
# <Tiêu đề ngắn>

- **Triệu chứng:** ...
- **Nguyên nhân:** ...
- **Cách xử lý đúng:** ...
```

Ghi một file cho mỗi bài học để các task song song có thể bổ sung độc lập, rồi thêm 1 dòng vào mục lục. Mục lục liệt kê **mọi** bài học; validator cảnh báo `[memory-index]` khi thiếu.

## Mục lục

- [scaffold-robocopy-copies-skill-junctions.md](scaffold-robocopy-copies-skill-junctions.md) — `all` · sự cố khi sao chép layout dùng junction cũ
- [agent-discovery-stops-at-repo-root.md](agent-discovery-stops-at-repo-root.md) — `all` · phiên mở ở repo service cần bootstrap trong checkout
- [claude-code-plugins-auto-routing.md](claude-code-plugins-auto-routing.md) — `claude` · plugin tự chọn theo ý định; đọc source plugin cộng đồng; hookify không global
