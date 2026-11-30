# Business — Workflow điều phối AI

> "Nghiệp vụ" của hub này = các **workflow vận hành AI agent**, áp dụng như nhau cho mọi tool.
> Nghiệp vụ thật (ví dụ đặt lệnh, reconciliation, settlement) nằm ở downstream targets.

## 1. Vòng đời 1 task code

```
issue/PR → đọc context → plan → implement → build + test → self-review → bàn giao
```

| Bước | Làm gì | Skill |
|------|--------|-------|
| Đọc context | `ai-context/project-context.md` → `docs/INDEX.md` → `<repo>/readme.md` → memory theo service | — |
| Plan | Plan + TODO trong `plans/` khi task nhiều bước | `feature-workflow` |
| Implement | Code thật, không mock; diff hẹp | `feature-workflow`, `refactor-workflow`, `debug-workflow` |
| Build + test | Không bỏ qua test fail | — |
| Self-review | Checklist trước khi báo xong | `code-quality-gates`, `code-review-workflow` |
| Bàn giao | Ghi ở issue/PR: repo, branch/SHA, việc đã làm, kết quả kiểm tra, bước tiếp | `pr-description` |

Tool có subagent/plugin riêng (vd Claude Code) có thể chia các bước cho agent con; luồng và output giữ nguyên.

## 2. Skill activation

Agent phát hiện skill theo thư mục của runtime và nạp workflow theo mô tả hoặc lời gọi trực tiếp. Dùng `.agents/skills/` làm nguồn và sinh bản phân phối cho Claude. Xem [ma trận tương thích](../agents/tool-compatibility.md).

## 3. Memory và bàn giao

Tra `ai-context/memory/` theo service, chủ đề hoặc error string. Ghi mỗi bài học kỹ thuật vào một file ở hub theo [format memory](../../ai-context/memory/README.md). Khi phiên chỉ mở repo service hoặc chạy ở cloud, gắn nhãn `memory-candidate` cho issue/PR và ghi bài học trong phần bàn giao để đưa về hub.

Đưa rule dự án vào `AGENTS.md`, workflow vào `.agents/skills/` và kiến thức nghiệp vụ vào `docs/`.

## 4. Làm việc song song nhiều agent

- Mỗi agent làm trên branch/issue riêng; giao đường dẫn Git root của project đang sửa, không dùng CWD.
- Việc phụ thuộc nhau chạy tuần tự; việc độc lập, không tranh chấp file chạy song song.
- Không ghi log tiến độ vào file chung (`sprint-current.md`) để tránh merge conflict.

## 5. Guardrails

Xem [security](../security/README.md) — DB read-only, Git thủ công, secrets.
