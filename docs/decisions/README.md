# Decisions (ADR) — Hub `{{workspace-root}}`

Architecture Decision Records — quyết định đã chốt và lý do. Đọc để hiểu **TẠI SAO** hub tổ chức như hiện tại; rule đang áp dụng nằm ở `AGENTS.md`.

## Quy ước

- Mỗi quyết định = 1 file `NNNN-tieu-de-kebab.md` (số tăng dần), cấu trúc **Status → Context → Decision → Consequences**.
- Quyết định bị thay thế: đổi Status thành `superseded by NNNN`, không xoá file.

## Danh sách

| # | Quyết định | Status |
|---|-----------|--------|
| [0001](0001-hub-is-knowledge-hub-not-runtime.md) | Hub là knowledge hub điều phối AI, không phải runtime | accepted |
| [0002](0002-agents-md-single-rule-source.md) | `AGENTS.md` là nguồn rule duy nhất; adapter tool chỉ chứa phần đặc thù | accepted |
| [0003](0003-shared-skills-in-agents-skills.md) | Skills dùng chung ở `.agents/skills/`, bản sinh có commit cho Claude | accepted |
| [0004](0004-shared-memory-in-repo.md) | Memory dùng chung trong `ai-context/memory/`, trạng thái task ở tracker | accepted |
| [0005](0005-hard-guardrails-over-text-rules.md) | Guardrail quan trọng được chặn bằng cấu hình, không chỉ bằng chữ | accepted |
