# Business — Workflow điều phối AI

> "Nghiệp vụ" của hub này = các **workflow vận hành AI agent** (rút từ `~/.claude/rules/*`).
> Nghiệp vụ thật (ví dụ đặt lệnh, reconciliation, settlement) nằm ở downstream targets — xem
> skill phù hợp với domain của bạn.

## 1. Primary workflow (vòng đời 1 task code)

```
planner → researcher (parallel) → implement → code-simplifier → tester → code-reviewer → docs-manager
```

- **planner**: tạo plan + TODO trong `plans/` trước khi code.
- **researcher** (nhiều agent song song): nghiên cứu chủ đề kỹ thuật, báo cáo về planner.
- **implement**: sửa file thật (không mock), compile sau mỗi thay đổi.
- **tester**: chạy test trên code đã simplify; KHÔNG bỏ qua test fail.
- **code-reviewer**: review code sạch đã test.
- **docs-manager**: cập nhật `docs/` nếu có thay đổi.

## 2. Skill activation

Agent phát hiện skill theo thư mục của runtime và nạp workflow theo mô tả hoặc lời gọi trực tiếp. Dùng `.agents/skills/` làm nguồn và sinh bản phân phối cho Claude. Xem [ma trận tương thích](../agents/tool-compatibility.md).

## 3. Memory và bàn giao

Tra `ai-context/memory/` theo service, chủ đề hoặc error string. Ghi mỗi bài học kỹ thuật vào một file ở hub theo [format memory](../../ai-context/memory/README.md). Khi phiên chỉ mở repo service, bàn giao bài học để đưa về hub.

Trạng thái task và thông tin bàn giao nằm ở issue hoặc PR. Memory riêng của tool lưu tùy chọn cá nhân. Đưa rule dự án vào `AGENTS.md`, workflow vào `.agents/skills/` và kiến thức nghiệp vụ vào `docs/`.

## 4. Orchestration protocol

- Khi spawn subagent: luôn truyền **work-context path** (git root của project đang sửa), reports path, plans path.
- Nếu CWD khác project đang sửa → dùng path của project, không phải CWD.
- Sequential chaining (có phụ thuộc) vs Parallel (độc lập, không tranh chấp file).

## 5. Guardrails (luật cứng)

| Luật | Nội dung |
|------|----------|
| DB READ-ONLY | Chỉ `SELECT`/metadata; lệnh ghi-xóa → viết SQL cho user tự chạy |
| Git thủ công | Không tự `commit`/`push`; chuẩn bị xong đưa lệnh cho user |
| Editing scope | Chỉ đụng dòng cần; không drive-by cleanup |
| Comments | Mặc định không; khi cần chỉ 1 dòng WHY |
| Docs review | `.docx/.xlsx/.pdf/.pptx` phải xem cả ảnh/diagram, không tin text-only |
