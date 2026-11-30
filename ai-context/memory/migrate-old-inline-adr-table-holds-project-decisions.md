---
applies-to: all
date: 2026-11-30
service: workspace
tags: [migration, adr, decisions, regex, template-upgrade]
---
# Bảng ADR inline của template cũ có thể chứa quyết định dự án

- **Triệu chứng:** khi nâng workspace 1.0.0 lên 1.3.x, xoá mục `## Quyết định đã chốt (rút từ ...)` trong `docs/decisions/README.md` bằng regex làm mất 59 KB quyết định thật của dự án (`_web_tool` có #1–#30), và dòng 1 riêng của dự án (CV).
- **Nguyên nhân:** template cũ sinh sẵn bảng 7 dòng rule chung (hub, skill global, memory Claude, DB, git, devtools, comment), nhưng dự án ghi tiếp quyết định của mình vào chính bảng đó hoặc sửa dòng có sẵn.
- **Cách xử lý đúng:** trước khi gỡ, so từng dòng với bảng gốc của template (dòng 1 "Hub = aggregator…"); chỉ gỡ đúng các dòng chung, giữ dòng riêng của dự án (chuyển thành mục "Quyết định dự án" hoặc file ADR). Repo git thì đối chiếu `git diff HEAD`; không có git thì đối chiếu bản trong `.template-backup/`.
