# Issue Tracker

Xem đường dẫn và bộ lọc tracker của dự án tại `ai-context/working/issues-open.md`. Nếu dự án dùng Azure DevOps hoặc Jira, thay các lệnh dưới bằng CLI/MCP tương ứng của dự án.

## Thao tác chuẩn với GitHub Issues (`gh`)

Chạy từ Git root của repo chứa issue hoặc truyền rõ `--repo OWNER/REPO`:

- **Tạo issue:** `gh issue create --title "..." --body "..."`
- **Đọc chi tiết + bình luận:** `gh issue view <number> --comments`
- **Liệt kê issue đang mở:** `gh issue list --state open --json number,title,labels,assignees`
- **Bình luận cập nhật:** `gh issue comment <number> --body "..."`
- **Gắn / gỡ nhãn:** `gh issue edit <number> --add-label "..."` / `--remove-label "..."`
- **Đóng issue:** `gh issue close <number> --comment "..."`

> Lưu ý guardrail: chỉ tạo/sửa/đóng issue trên tracker ngoài khi user yêu cầu rõ trong phiên làm việc.

## Bàn giao giữa các AI agent

Khi kết thúc phiên hoặc chuyển giao giữa các tool (Claude Code ↔ Codex ↔ Antigravity ↔ Copilot), ghi vào issue/PR (nếu được phép) hoặc xuất thẳng trong báo cáo cuối phiên:

- Repo và branch hoặc commit SHA hiện tại.
- Các thay đổi đã thực hiện.
- Lệnh kiểm tra đã chạy và kết quả (`Self-review: ...`).
- Bước tiếp theo hoặc điểm đang chờ chốt (blocker).
