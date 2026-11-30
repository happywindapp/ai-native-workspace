# Project Context

## Mục tiêu

`{{workspace-root}}` là knowledge hub (kho kiến thức) cho nhiều AI coding agent cùng làm việc trên các hệ thống có Git root riêng. `AGENTS.md` giữ rule dùng chung, `docs/` giữ kiến thức dự án, `ai-context/memory/` lưu bài học và `.agents/skills/` giữ workflow.

Agent xuất phát từ hub dùng [sổ đăng ký service](../docs/services-registry.md) để tìm repo và đọc README của repo đó trước khi thay đổi. Agent xuất phát từ repo service dùng bootstrap và skills trong checkout của service. Xem [cách đồng bộ context](../docs/agents/service-context.md).

## Bắt đầu theo task

- Mở [mục lục docs](../docs/INDEX.md), chọn business rules, contract hoặc ADR liên quan.
- Xem issue hoặc PR hiện tại. Tra [tracker](working/issues-open.md) khi chưa có link và [sprint](working/sprint-current.md) khi cần bối cảnh sprint.
- Tra [memory](memory/README.md) theo service, chủ đề hoặc triệu chứng.
- Xem [ma trận AI tools](../docs/agents/tool-compatibility.md) khi thiết lập một môi trường mới.
