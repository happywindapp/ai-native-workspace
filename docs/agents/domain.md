# Quy ước Tài liệu Domain (Domain Docs)

Cách mọi AI agent và workflow skills đọc/ghi tài liệu nghiệp vụ trong workspace này.

> **Quy ước đường dẫn ADR:** Quyết định kiến trúc (ADR) luôn nằm tại **`docs/decisions/`** (KHÔNG dùng `docs/adr/`). Nếu một skill hoặc prompt nhắc tới `docs/adr/`, luôn ánh xạ sang `docs/decisions/`.

## Thứ tự đọc trước khi khám phá mã nguồn

1. **`ai-context/project-context.md`** — mục tiêu dự án, kiến trúc tổng quan và danh sách downstream repos.
2. **`docs/glossary.md`** — từ điển thuật ngữ domain, viết tắt và tên riêng chuẩn của hệ thống.
3. **`docs/business/`** — quy tắc nghiệp vụ, luồng xử lý và edge cases liên quan tới task.
4. **`docs/decisions/`** — các ADR đã chốt trong phạm vi module sắp chạm tới.

Không tạo thêm file `CONTEXT.md` ở thư mục gốc repo (tránh trùng lặp với `ai-context/project-context.md` + `docs/glossary.md` và tuân thủ quy tắc đặt file Markdown của `AGENTS.md`). Nếu đang mở trực tiếp repo service riêng, đọc các bản snapshot tương ứng dưới `ai-context/shared/` được liệt kê trong `AGENTS.md`.

## Dùng thống nhất từ vựng trong Glossary

- Khi đặt tên khái niệm nghiệp vụ trong code, DTO, test, PR/issue hay tài liệu, dùng đúng thuật ngữ đã định nghĩa tại `docs/glossary.md`.
- Không tự đổi sang từ đồng nghĩa tuỳ hứng. Nếu gặp khái niệm nghiệp vụ mới chưa có trong `docs/glossary.md`, xác nhận với user rồi bổ sung vào `docs/glossary.md`.

## Cảnh báo khi mâu thuẫn với ADR hiện hành

Nếu hướng giải quyết hoặc yêu cầu mới đi ngược lại một quyết định đã chốt trong `docs/decisions/`, nêu rõ cho user trước khi sửa code thay vì âm thầm ghi đè:

> _Lưu ý: Hướng này khác với `ADR-0007` (xử lý bất đồng bộ qua queue) vì... — xác nhận có mở ADR mới để thay thế không?_
