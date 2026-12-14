# Plan tách main.gd / mission_system.gd

Trạng thái: ĐÃ CHẠY HẾT 2026-12-15. main.gd 4.831 -> 2.134 dòng, mission_system.gd 2.124 -> 1.346 dòng. Nguyên tắc: tách từng khối một, mỗi khối một commit,
test qua mới tách khối tiếp. Không đổi hành vi game.

Hiện trạng (v1.92.0): `main.gd` 4.831 dòng / 102 hàm, `mission_system.gd` 2.124 dòng.

## Bản đồ main.gd theo khối

| Khối | Dòng | Cỡ | Ghi chú |
|---|---|---|---|
| Biến/trạng thái + `_ready` | 1-313 | ~310 | Giữ ở main |
| Photo mode | 314-621 | ~310 | Tự chứa, ít dính gameplay |
| Records/save/settings | 622-965 | ~340 | Có static func, test được riêng |
| Wave/rank/reward nhỏ | 966-1114 | ~150 | Dính trạng thái game |
| `_connect_gameplay_signals` | 1115-1443 | ~330 | Dính mọi hệ, tách sau cùng |
| Environment/spawn | 1444-1532 | ~90 | Nhỏ |
| Combat actions (dash/melee/rasengan/kunai/chidori/clones) | 1540-1716 | ~180 | Dính trạng thái |
| Input | 1717-1935 | ~220 | Dính trạng thái |
| `_process` + player/drone/companion/camera/HUD update | 1936-2405 | ~470 | Lõi game, giữ ở main |
| Build character/overlay/HUD | 2406-2486 | ~80 | Nhỏ |
| `_capture` (pose QA chụp ảnh) | 2487-4546 | ~2.060 | Khối lớn nhất, chỉ dùng QA |
| Kunai/clones/updraft pads | 4547-4831 | ~285 | Updraft đang phát triển |

## Thứ tự tách đề xuất

1. **`qa_capture.gd`** — chuyển `_capture` + `_quit_capture` (~2.060 dòng).
   Lý do trước: lớn nhất, không chạy trong gameplay thường, rủi ro thấp nhất.
   main.gd còn ~2.770 dòng. Kiểm chứng: chụp lại vài pose QA, so ảnh cũ.
2. **`photo_mode.gd`** — khối 314-621 (~310 dòng). Kiểm chứng: bật/tắt photo,
   đổi mood/filter/pose, chụp screenshot.
3. **`records.gd`** — khối 622-965 (~340 dòng), gồm static func ký/chống sửa save.
   Kiểm chứng: unit test save/load, tamper notice, bảng kỷ lục.
4. **`updraft.gd`** — `_build/_update/_clear_updraft_pads`, `_sync_updraft_minimap`,
   `_reset_updraft_glide` (~150 dòng). Chỉ tách khi làm sprint đụng updraft.
5. **mission_system.gd** — tách sau main, theo cùng cách: liệt kê khối trước,
   tách khối tự chứa nhất trước.

## Không tách

- `_process`, `_update_player`, `_update_camera`, `_connect_gameplay_signals`:
  lõi điều phối, tách ra chỉ thêm dây nối.
- Combat actions: đang ổn, tách khi thêm jutsu mới.

## Kiểm chứng mỗi bước

- `tests/unit/combat_math_test.gd` → `UNIT_TESTS_PASSED`
- `tests/run_tests.gd` → `TESTS_PASSED`
- Export pack exit 0. Ảnh QA pose liên quan không đổi.
- Một khối một commit, message `refactor: extract <khối> from main.gd`.
