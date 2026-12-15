# Millbrook Hokage 3D

Game hành động parkour 3D cel-shaded, lấy bối cảnh phố thật từ OpenStreetMap
(mặc định Văn Miếu – Quốc Tử Giám, Hà Nội). Engine Godot 4.3, GDScript.
Bản hiện tại: **v3.3.0 (sprint 118)**.

## Chơi

- Di chuyển `WASD`, nhảy `Space` (nhảy đôi), leo tường tự động, dash `Shift`/`F`,
  trượt `C`, đỡ đòn `Ctrl`/`B`, nhìn chuột `V`.
- Đánh thường `Click`/`J`, Rasengan `E`/`1`, Kunai `Q`/`2`, Kage Bunshin `R`/`3`.
- Gom 5 Hokage Scroll, tuần 3 Landmark Beacon, đánh Ninja Lưu Vong và Boss theo đợt.
- Lên cấp tăng HP/CK/sát thương. Hồi máu ở quán Ichiraku Ramen.
- Parkour mái nhà: Chakra Updraft đệm gió + Wind Glide, waypoint trên minimap.

Chi tiết thiết kế: `design/game-brief.md`, `design/art-bible.md`, `design/gdd/`.
Lịch sử bản: `docs/release-notes-v1.0.md`.

## Chạy từ source

Mở project bằng Godot 4.3, hoặc trên Windows chạy `run_game.bat`.
Đổi bản đồ bằng `switch_map.bat` hoặc Pause Menu (`Esc`).

## Build exe Windows

Cần export templates Godot 4.3 (Editor → Manage Export Templates → Download and Install).

```powershell
Godot_v4.3-stable_win64.exe --headless --path . --export-release "Windows Desktop" build/MillbrookHokage.exe
```

Preset đã nhúng pck vào exe, một file chạy luôn.

## Test

```powershell
Godot_v4.3-stable_win64.exe --headless --path . --script tests/unit/combat_math_test.gd
Godot_v4.3-stable_win64.exe --headless --path . --script tests/run_tests.gd
```

Kỳ vọng: `UNIT_TESTS_PASSED`, `TESTS_PASSED`.
