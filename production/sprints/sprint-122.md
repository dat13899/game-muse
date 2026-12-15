# Rà soát cây kỹ năng v3.6.0 — chỉ số nào chạy thật

Kiểm tra code tại HEAD `a16c14e` (2026-12-15 tối): `skill_data.gd` có 360 nút, 12 loại chỉ số.
Trong `main.gd` chỉ có 3 chỗ đọc `skill_tree.stat(...)`:

## Đã áp dụng thật (3/12)
- `dmg` — sát thương đánh thường (main.gd:1270). Lưu ý: Rasengan/Chidori/kỹ năng chưa nhân hệ số này.
- `speed` — tốc độ chạy (main.gd:1790)
- `regen` — hồi máu/s (main.gd:2044)

## Chưa áp dụng — mở nút chỉ hiện số, game không đổi (9/12)
| Chỉ số | Nút chứa | Điểm gắn dự kiến |
|---|---|---|
| hp | 60 (stat2) | cộng vào max_hp khi mở nút / khi load save, tránh cộng lặp khi lên cấp (main.gd:536) |
| ck | 60 (stat) | cộng vào max_ck tương tự |
| crit | 60 (stat) | quay xác suất chí mạng trong đòn đánh thường, x1.5 dmg + chữ CRIT |
| armor | 90 | nhân (1 - armor/100) vào actual_dmg (main.gd:1052), trần 60% |
| cdr | 60 (stat2, giá trị âm) | nhân hệ số vào mọi skill_cds khi gán (rasengan/chidori/clones/amaterasu/susanoo/kunai) |
| exp | 90 | nhân trong _gain_exp (main.gd:527) |
| bijuu | 30 (stat) | nhân trong _gain_bijuu (main.gd:603) |
| dash | 30 (stat) | giảm dash_cd 0.50s (main.gd:1230), trần sàn 0.25s |
| score | 30 (stat) | nhân điểm hạ địch (main.gd:898) |

## Đề xuất sprint 122 (một sprint, không tách nhỏ)
1. Gắn đủ 9 chỉ số trên + dmg áp cho cả Rasengan/Chidori/Amaterasu.
2. Test tự động từng chỉ số: mở nút -> giá trị trong game đổi đúng số ghi trên nút (12 test).
3. HUD cây kỹ năng hiện tổng đủ 12 chỉ số, không chỉ 4 như hiện tại.
4. Chụp ảnh + đẩy git như thường lệ. Chưa gửi file build (theo dặn của anh).

Chưa code, chưa đẩy git — chờ anh duyệt.
