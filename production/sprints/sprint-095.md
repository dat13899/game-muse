# Sprint 95 — HUD/UX Polish (v1.93.0)

Trạng thái: ĐÃ CHẠY 2026-12-15.
Bằng chứng: `production/qa/evidence/hud_game.png`, `hud_start.png`,
`hud_pause.png`, `hud_help.png` (chụp Godot thật 1280x720, 2026-12-15).

## Vấn đề thấy trên ảnh

1. **Help (F1) tràn màn hình**: panel đè lên FPS counter + minimap góc phải,
   dòng CAMERA bị cắt cụt ở mép phải.
2. **FPS/Tris/Calls hiện mặc định**: thông tin dev, người chơi thường không cần.
   Mặc định tắt, vẫn bật được trong Settings.
3. **Ký hiệu [R] gây hiểu nhầm**: legend minimap ghi `[R] Ichiraku` trong khi
   phím R là Clones (hotbar). Đổi ký hiệu legend thành icon/màu, bỏ ngoặc phím.
4. **Ô Chidori khóa chữ mờ không đọc được**: hiện rõ "Lv.2" + ổ khóa, tăng tương phản.
5. **Menu Start/Pause còn HUD gameplay phía sau**: minimap, mission card, hotbar
   vẫn hiện, rối mắt. Ẩn HUD gameplay khi menu mở, hiện lại khi đóng.
6. **Thanh trên cùng trộn địa danh + phím tắt**: tách hoặc rút gọn, phím tắt
   chỉ hiện gợi ý F1.
7. **Mission card chữ nhỏ, legend dày**: tăng cỡ chữ tối thiểu, giãn dòng.

## Phạm vi

- Chỉ sửa HUD/UX: `rpg_hud.gd`, `pause_menu.gd`, `mission_system.gd`,
  `minimap_canvas.gd`, mặc định settings trong `records.gd`/`main.gd`.
- Không đổi gameplay, balance, map, boss, jutsu.

## Kiểm chứng

- Chụp lại 4 ảnh HUD cùng pose, so trước/sau: help không tràn, menu sạch,
  Chidori đọc được, FPS tắt mặc định.
- `UNIT_TESTS_PASSED`, `TESTS_PASSED`.
- Build exe v1.93.0 gửi Đạt chơi thử trên Windows thật.
- Version bump v1.93.0 + export_presets 1.93.0.0.
