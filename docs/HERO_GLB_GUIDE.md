# Quy trình thay Model 3D `.glb` & Animation cho Nhân vật Chính

Game đã chuyển sang kiến trúc **`GLTFDocument` + `Skeleton3D` + `AnimationTree` (`BlendSpace1D` + `OneShot`)** tại [hero_controller.gd](file:///f:/game-muse/hero_controller.gd).

## 1. Cách thay nhân vật bất kỳ từ VRoid Studio / Blender / Mixamo
Chỉ cần xuất nhân vật dưới dạng **`.glb`** (glTF Binary) và chép vào đường dẫn:
`f:\game-muse\models\hero.glb`

Chạy lại [run_game.bat](file:///f:/game-muse/run_game.bat) — game sẽ **tự động nạp `models/hero.glb` ngay lúc khởi động** (không cần mở Godot Editor import lại), tự căn chiều cao về `~1.38m` và tự áp cel-shader + viền mực giữ nguyên texture của model. (Nếu chưa có `hero.glb`, game dùng mặc định [hero_rigged.glb](file:///f:/game-muse/models/hero_rigged.glb) gồm 20 xương skinned + texture khuôn mặt 512×512).

## 2. Quy ước đặt tên Animation trong `.glb`
[hero_controller.gd](file:///f:/game-muse/hero_controller.gd) tự dò không phân biệt hoa/thường trong `AnimationPlayer`:
- **Đứng thở (`Idle`):** tên có chữ `idle`, `stand` hoặc `breath`
- **Đi bộ (`Walk`):** tên có chữ `walk`
- **Chạy (`Run`):** tên có chữ `run`, `sprint` hoặc `jog`
- **Nhảy (`Jump`):** tên có chữ `jump`, `air` hoặc `fall`
- **Lướt (`Dash`):** tên có chữ `dash`, `dodge` hoặc `roll`

`AnimationTree` sẽ tự nội suy mượt `Idle ↔ Walk ↔ Run` qua `AnimationNodeBlendSpace1D` theo tốc độ di chuyển thực, và kích hoạt `Jump` (`Space`) / `Dash` (`F` hoặc `Ctrl`) bằng `AnimationNodeOneShot`.

## 3. Quy ước Material để shader nhận đúng chất liệu
Shader [toon_chibi.gdshader](file:///f:/game-muse/toon_chibi.gdshader) đọc tên material trong `.glb`:
- Có chữ `face`, `eye`, `skin` → ánh sáng dịu giữ nét mặt sạch, không bị bóng loang lổ
- Có chữ `hair` → thêm vệt bóng tóc anime (*Angel Ring*)
- Có chữ `cloak`, `cape`, `scarf` → bóng đổ tông đỏ rượu đậm
- Có chữ `gold`, `sword`, `metal` → viền sáng kim loại mạnh hơn
