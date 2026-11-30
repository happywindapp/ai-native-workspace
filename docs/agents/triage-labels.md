# Nhãn phân loại Issue (Triage Labels)

Bảng ánh xạ giữa 6 vai trò phân loại chuẩn mà AI agent hiểu và tên nhãn (label) thực tế trên issue tracker của dự án.

| Vai trò chuẩn | Nhãn trên tracker dự án | Ý nghĩa |
| :--- | :--- | :--- |
| `needs-triage` | `needs-triage` | Issue mới tạo, chờ maintainer/lead đánh giá mức độ và phạm vi |
| `needs-info` | `needs-info` | Chờ người báo bổ sung log, bước tái hiện hoặc quy tắc nghiệp vụ |
| `ready-for-agent` | `ready-for-agent` | Đã chốt rõ spec + acceptance criteria, AI agent có thể tự thực thi |
| `ready-for-human` | `ready-for-human` | Cần con người xử lý trực tiếp (quyết định kiến trúc, hạ tầng, quyền hạn) |
| `wontfix` | `wontfix` | Không thực hiện (ngoài phạm vi hoặc trùng lặp) |
| `memory-candidate` | `memory-candidate` | Issue/PR có bài học dùng chung (ghi ở phần bàn giao) cần đưa về `ai-context/memory/` ở hub. Gỡ nhãn sau khi đã ghi |

Khi workflow hoặc user yêu cầu gắn nhãn theo vai trò (ví dụ gắn nhãn sẵn sàng cho agent), dùng đúng chuỗi ở cột **Nhãn trên tracker dự án**. Sửa cột thứ hai cho khớp bộ label thực tế của GitHub / Azure DevOps / Jira trong dự án.
