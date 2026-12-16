# Godot Doc Audit — Millbrook Hokage (đợt 1, 2026-12-16)
Nguồn: https://docs.godotengine.org/en/stable/ (4.8). Đối chiếu code local, không sửa code.

## Mục lục doc chính
Getting started; Tutorials: 2D, 3D, Animation, Audio, Input, Physics, Rendering/Shaders, Scripting (GDScript), UI, Assets pipeline (import 3D), Export, Platform, Best practices; Class reference.

## Bảng đối chiếu
| Phần doc | Game đã dùng | Chưa dùng / dùng sai | Đề xuất + file |
|---|---|---|---|
| Getting started / project | Godot 4.8, GDScript, 1 scene chính | config/features ghi "Mobile" nhưng renderer forward_plus — lệch | Đồng bộ features/renderer, project.godot |
| 2D | Minimap/HUD Control, CanvasLayer x8 | UI dựng code, ít Container/Theme chuẩn (Theme x19) | Theme resource chung, rpg_hud.gd/pause_menu.gd |
| 3D | MultiMesh x10, visibility_range x20, Label3D x50, Skeleton3D, BoneAttachment3D | OccluderInstance3D 0 — thành phố lớn chưa occlusion culling | Thêm occluder nhà lớn, city_builder.gd |
| Animation | AnimationTree/BlendSpace1D/OneShot, callback_mode_process IDLE | Xem mục animation dưới | hero_controller.gd |
| Audio | AudioStreamPlayer pool tự quản, WAV tổng hợp | AudioStreamPolyphonic 0, bus hiệu ứng 0 | Polyphonic + bus SFX/BGM, sfx_manager.gd |
| Input | Keycode trực tiếp ~789 chỗ | InputMap 0, is_action_pressed 0 — không đổi phím/gamepad được | Input actions, main.gd/project.godot |
| Physics | StaticBody3D nhà, CharacterBody3D proxy, Area3D kunai, raycast camera | _physics_process 0, move_and_slide chưa lái thật, NavigationAgent3D 0 (mới có Region) | Chuyển dần movement sang physics tick, main/enemy_manager |
| Rendering | Forward+, WorldEnvironment, CameraAttributesPractical DOF, 9 shader, StandardMaterial3D x84 | Texture streaming 4.8 chưa bật, MSAA/glow cần đo máy thật | Bật streaming, đo FPS, project.godot |
| Scripting | Signal 40 chỗ, typed nhiều | _process 84 chỗ, Timer 1, create_tween 1 — hồi chiêu trừ dt tay | Timer/Tween, main.gd |
| UI | Control x78, Tween toast | Scene UI kéo thả 0, theme chưa hệ thống | Tách scene UI dần |
| Assets pipeline | GLB raw qua res:// append_from_buffer, import lại 4.8 | remove_immutable_tracks đã tắt; include_filter có models/*.glb | Giữ, kiểm tra mỗi export |
| Export | Windows embed PCK, include data/models/textures/shader | Console wrapper debug=1, chưa ký số | Tắt console release, export_presets.cfg |
| Platform | Windows x86_64 | Chưa test GPU thật ngoài máy Đạt | Bảng chẩn đoán trong game |
| Best practices | Tách module, test unit/E2E | main.gd lớn, 1 tscn, code-first toàn bộ | Tách scene/component dần, không viết lại ồ ạt |
| Class reference | Trail3D, SpringArm3D, NavigationRegion3D mới | NavigationAgent3D, Occluder, Polyphonic chưa | Theo thứ tự trên |

## Animation đứng im trên Windows — phát hiện
1. Lệch source/exe: source nạp GLB thô, exe cũ rơi xuống imported PackedScene. Đã sửa nạp bytes qua res:// (hero_controller.gd _load_glb_character), include_filter export có models/*.glb nên GLB thô có trong PCK.
2. AnimationTree active sở hữu track; lái AnimationPlayer song song là sai doc — đã gỡ direct drive, callback_mode_process IDLE chuẩn mới.
3. config/features "Mobile" lệch renderer forward_plus — cần đồng bộ, có thể ảnh hưởng đường render/skin trên Windows.
4. Chưa chứng minh gốc lỗi trên Windows; nếu rawglb vẫn đứng im, gắn bảng chẩn đoán trong game: anim list, current animation, blend_speed, bone pose thay đổi theo frame, renderer, đường nạp GLB nào thành công.

## Đợt 2 — tự kiểm chứng lại số liệu đợt 1 (2026-12-16 tối)
Đợt 1 đếm gộp cả thư mục tests nên vài con số thổi phồng. Số đúng, chỉ tính code game ở gốc repo (21 file .gd, 13.254 dòng):
- Input: KEY_ trong code game = 66 chỗ (main.gd 64, skill_tree.gd 1, pause_menu.gd 1), không phải ~789. 722 chỗ còn lại nằm trong tests. Kết luận InputMap = 0, is_action = 0 vẫn đúng, nhưng việc chuyển sang InputMap nhỏ hơn nhiều so với báo cáo đợt 1: chủ yếu 1 file main.gd.
- _process: 8 hàm thật (main, minimap, mission, pause, hud, sfx, swarm, vfx), không phải 84. _physics_process = 0, move_and_slide = 0 vẫn đúng.
- Label3D game = 15 chỗ nhắc (đợt 1 ghi x50, gộp tests). MultiMesh nhắc 24, visibility_range 20, CanvasLayer 8, Theme 18, Control 71, StandardMaterial3D 68, signal 34, GPUParticles3D 13, shader 9, scene .tscn = 1 (main.tscn).
- Audio: đã có _apply_master_bus() chỉnh bus Master (sfx_manager.gd), đợt 1 ghi "bus hiệu ứng 0" là chưa đúng hẳn; chưa có bus SFX/BGM riêng và AudioStreamPolyphonic = 0.
- Occlusion: doc Godot nói occlusion culling hợp cảnh trong nhà/phòng nhỏ, cảnh mở lớn lợi hơn từ mesh LOD + visibility_range (game đã có visibility_range x20); bake occluder không tính MultiMeshInstance3D. Thành phố mở + nhà MultiMesh của game thuộc nhóm ít lợi, tốn CPU Embree. Hạ ưu tiên OccluderInstance3D xuống cuối, không làm chỉ vì doc có.
- Renderer: project.godot config/features = ("4.8", "Mobile"), renderer/rendering_method = forward_plus, rendering_method.mobile = mobile. Đây là lệch nhãn cần đồng bộ khi chốt renderer cuối, nhưng chưa có bằng chứng nó gây đứng im animation; không sửa trước khi Đạt phán bản rawglb để tránh đổi thêm biến.
- Export: include_filter có models/*.glb (GLB thô vào PCK, đúng đường rawglb), embed_pck=true, debug/export_console_wrapper=1, codesign tắt.

## Thứ tự tối ưu đề xuất sau khi phán rawglb (chưa làm, chờ Đạt chốt)
1. Đồng bộ config/features với renderer chốt cuối + kiểm tra lại export. Rẻ, ít rủi ro.
2. InputMap cho 66 chỗ KEY_ trong main.gd: đổi phím/gamepad được, test hiện tại phải cập nhật theo. Rủi ro trung bình, lợi rõ.
3. NavigationAgent3D cho địch (đã có NavigationRegion3D). Lợi gameplay thấy được.
4. _physics_process + move_and_slide thật cho nhân vật: đụng cảm giác parkour/leo tường tự chế, rủi ro cao nhất, làm sau cùng và đo bằng chơi thử.
5. AudioStreamPolyphonic + bus SFX/BGM riêng: chỉ làm nếu pool hiện tại có vấn đề nghe được.
6. OccluderInstance3D: không khuyến nghị cho cảnh mở MultiMesh hiện tại, trừ khi đo FPS trên máy thật cho thấy nghẽn vẽ nhà bị che.
