# Đồng bộ context vào repo service

Mỗi repo service có Git root riêng. Khi mở repo đó trực tiếp hoặc chạy ở cloud, agent dùng `AGENTS.md`, adapter và skills nằm trong checkout của service. Hub quản lý rule chung, memory và tài liệu nguồn. Đăng ký service trong `template.config.json` trước khi đồng bộ.

Từ hub, chạy bằng PowerShell. `-TargetRoot` là Git root của service, `-ServiceKey` khớp `services[].key`.

```powershell
./scripts/sync-service-context.ps1 -TargetRoot ../orders -ServiceKey orders

$service = @{
  TargetRoot = '../orders'
  ServiceKey = 'orders'
  ContextFile = @('docs/glossary.md', 'docs/api-contracts/README.md')
}
./scripts/sync-service-context.ps1 @service
./scripts/sync-service-context.ps1 @service -Check
```

- Lệnh cập nhật các block `shared:hub` trong `AGENTS.md`, `CLAUDE.md` và `.github/copilot-instructions.md` (nhúng sẵn `service-rules` cho Copilot PR Review/CLI). Cấu hình VS Code do từng repo quản lý bằng trình chỉnh sửa Settings (JSONC).
- Gộp `permissions.deny` của hub (`.claude/settings.json`) vào `.claude/settings.json` của service: chỉ thêm rule còn thiếu, giữ mọi key/rule sẵn có; file không phải JSON hợp lệ ⇒ dừng và in danh sách rule để thêm tay. Chạy bằng `pwsh` để JSON được format gọn (Windows PowerShell 5.1 thụt lề rộng nhưng vẫn hợp lệ).
- Skill được phân phối vào `.agents/skills/` và `.claude/skills/`. Lệnh bảo vệ file cùng tên đã có ở service nếu nội dung khác và file chưa thuộc manifest đồng bộ.
- **Memory tự động theo service:** Mặc định lệnh tự thu thập các bài học trong `ai-context/memory/*.md` có frontmatter `service: workspace` (hoặc `all`) và `service: <ServiceKey>`, giúp agent ở repo service luôn có sẵn bài học liên quan mà không cần liệt kê tay từng file. Nếu repo đích không được phép mang theo memory của hub, truyền thêm `-NoServiceMemory`.
- `-ContextFile` nhận thêm các file Markdown cần chọn trong `docs/`, `ai-context/project-context.md` hoặc `ai-context/memory/`. Bỏ qua `-ContextFile` để dùng lại danh sách đã lưu trong `.agents/service-context.json`. Truyền `-ContextFile @()` để bỏ các tài liệu chọn tay (kết hợp `-NoServiceMemory` nếu muốn gỡ toàn bộ snapshot).
- Bản sao trong `ai-context/shared/` ghi rõ đường dẫn nguồn và SHA-256 trong `AGENTS.md`. Lệnh chỉ gỡ file khi nội dung vẫn khớp lần đồng bộ trước.
- Rà diff ở repo service rồi đưa các file sinh và manifest vào Git. `-Check` chỉ đọc và báo drift (lệch nội dung) khi chạy từ hub cùng tham số.

Xem [kịch bản smoke test](tool-compatibility.md#smoke-test-từ-checkout-sạch) để kiểm tra repo service trên mỗi môi trường.

Manifest lưu danh sách chọn tay trong `manualContext`. Khi nâng cấp từ manifest cũ, tài liệu thường được giữ và phạm vi memory được tính lại. Truyền `-ContextFile` với danh sách đầy đủ ở lần nâng cấp nếu cần giữ bài học đã chọn riêng.
