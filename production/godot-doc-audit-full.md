# Godot Doc Audit FULL — Millbrook Hokage 3D (2026-12-16 tối)
Nguồn: https://docs.godotengine.org/en/stable/ (Godot 4.8). Đối chiếu code local ~/workspace/game-muse: 21 file .gd gốc, 13.312 dòng, 1 scene main.tscn, 9 shader. Không sửa code, không đẩy git, không gửi build.
Trạng thái đã đổi so đợt 1-2: config/features đã đồng bộ "Forward Plus", InputMap đã có 15 action trong project.godot, NavigationAgent3D đã gắn địch tinh anh. Nhưng code chưa đọc InputMap (is_action=0, get_vector=0, joypad=0, KEY_ còn 108 chỗ nhắc), NavigationAgent mới gắn chưa lái đường đi.

## Bảng toàn diện
| Mục doc | Đã dùng đúng | Chưa dùng / dùng sai | Tối ưu đề xuất + file | Ưu tiên |
|---|---|---|---|---|
| Getting started / project organization | Godot 4.8, GDScript, main.tscn, stretch canvas_items/expand, vsync | 1 scene duy nhất, mọi thứ dựng code; không autoload; tên project "Millbrook Hero" lệch tên game | Tách scene dần hero/enemy/UI khi sửa lớn; đổi config/name; project.godot, main.gd | Trung |
| Tutorials 2D | CanvasLayer 9, Control/Container VBox/HBox, minimap vẽ tay | TileMap 0, Sprite2D/AnimatedSprite2D 0, Parallax 0 — đúng vì game 3D, không cần | Không làm 2D chỉ vì doc có | Thấp |
| Tutorials 3D | Node3D/MeshInstance3D 94, MultiMeshInstance3D 10, SurfaceTool 22 dựng thành phố, visibility_range 20, Label3D 15, Camera3D, SpringArm3D, Trail3D 5 | CSG/GridMap/Path3D/Decal/ReflectionProbe/FogVolume 0; mesh LOD tự động chưa cấu hình rõ; impostor cây xa đã tự làm | Bật mesh LOD import cho hero/props, decal biển hiệu thay hộp, city_builder.gd | Trung |
| Animation | AnimationTree/BlendSpace1D/OneShot, Skeleton3D, BoneAttachment3D, callback_mode_process IDLE chuẩn mới, GLB thô res:// | AnimationPlayer lái song song đã gỡ; IK/SkeletonModifier3D mới nhắc 1; root motion 0; animation xa chưa giảm tần suất theo doc tối ưu | Giảm update animation địch xa, hero_controller.gd/enemy_manager.gd; bảng chẩn đoán F9 đã có local | Cao |
| Audio | AudioStreamPlayer 6 pool, AudioServer chỉnh Master, WAV tổng hợp, BGM duck | AudioStreamPolyphonic 0, bus SFX/BGM riêng 0, AudioStreamPlayer3D 0 (âm thanh không định vị), AudioStreamRandomizer 0 | Bus Music/SFX + Polyphonic + Player3D cho địch/sự kiện, sfx_manager.gd | Trung |
| Input | InputMap 15 action đã khai báo, chuột xoay camera, đệm phím tự làm | Code chưa dùng is_action/get_vector (0), KEY_ 108, joypad 0, chưa đổi phím runtime, chưa touch | Chuyển main.gd sang Input.get_vector/is_action, gắn gamepad vào InputMap, project.godot/main.gd | Cao |
| Physics | StaticBody3D nhà gần tâm, CharacterBody3D proxy, Area3D kunai, PhysicsRayQueryParameters3D camera, NavigationRegion3D+Agent3D | _physics_process 0, move_and_slide 0, RayCast3D 0, collision layer/mask chưa hệ thống, nav agent chưa lái, địch chưa body | Physics tick + move_and_slide thật là rủi ro cao nhất; trước mắt cho nav agent lái địch, enemy_manager.gd/main.gd | Cao |
| Rendering / Shaders | Forward+, WorldEnvironment, ProceduralSkyMaterial, DOF CameraAttributesPractical, MSAA 2x, screen-space AA, aniso 2, shadow 1024, 9 shader riêng, StandardMaterial3D 69 | SDFGI/SSAO/SSIL/SSR/ReflectionProbe 0, scaling_3d/FSR/TAA 0, texture streaming 4.8 chưa bật, glow/ACES cần đo máy thật, vật liệu trong suốt nhiều có thể nặng | Đo FPS máy Đạt trước; thử scaling_3d 0.85 + FSR, SSAO nhẹ; project.godot/main.gd | Cao |
| Scripting GDScript | Signal 38, await, typed nhiều, RefCounted, tách module, test unit/E2E | Timer 0, create_tween 1, groups 0, autoload 0, Dictionary/Array 344 chỗ nhắc (dữ liệu địch/skill không typed class), Callable 2 | Timer/Tween cho hồi chiêu/UI, groups enemy/villager, class dữ liệu địch; main.gd/enemy_manager.gd | Trung |
| UI | CanvasLayer, PanelContainer 15, VBox/HBox, Theme 18, RichTextLabel, SubViewport cuộn 3D | Scene UI 0, GridContainer 0, focus gamepad chưa, gui/theme/custom chưa, nhiều override tay | Theme chung gui/theme/custom, focus neighbor menu, rpg_hud.gd/pause_menu.gd/skill_tree.gd | Trung |
| Assets pipeline | GLB hero/scroll, import 4.8, remove_immutable_tracks tắt, texture mipmap, CSV translation đăng ký | Raw GLB nạp runtime là đường vòng, không phải workflow chuẩn inherited scene; LOD import, named skins cần kiểm; icon export trống | Giữ raw GLB tới khi animation Windows rõ; thêm icon; models/*.import, export_presets.cfg | Cao |
| Export | Windows x86_64, embed PCK, include data/models/textures/shader, version 3.9.0.0, exclude evidence/tools | debug/export_console_wrapper=1, codesign tắt (SmartScreen), encrypt_pck tắt, application/icon trống, chỉ 1 preset | Tắt console wrapper bản phát hành, icon, ký số khi phát hành thật; export_presets.cfg | Trung |
| Platform | Windows desktop là đích chính, stretch expand | Chưa preset Linux/macOS/Web/Android; Forward+ nặng máy yếu; chưa đo GPU thật ngoài máy Đạt | Preset Compatibility cho máy yếu nếu cần; đo FPS thật | Trung |
| Networking | Không dùng — đúng game chơi đơn | HTTPRequest/WebSocket/Multiplayer 0 | Chỉ làm khi Đạt muốn online/co-op; không tối ưu thừa | Thấp |
| XR | Không dùng — đúng game màn hình thường | OpenXR/XR 0; Forward+ không tối ưu XR theo doc | Chỉ làm khi Đạt muốn VR | Thấp |
| Best practices | Tách module city/enemy/vfx/hud/skill, signal, test, visibility_range, MultiMesh | main.gd vẫn lớn, scene tổ chức code-first, coupling qua biến m. nhiều, groups 0, dữ liệu Dictionary | Tách dần theo scene/component khi động vào, không viết lại ồ ạt | Trung |
| Class reference lớp đang dùng | MeshInstance3D, MultiMesh, GPUParticles3D 13, Skeleton3D, AnimationTree, Navigation*, SpringArm3D, Trail3D, WorldEnvironment, DirectionalLight3D, OmniLight3D 2, DisplayServer, RenderingServer, AudioServer, TextServer, Geometry2D | SpotLight3D, ReflectionProbe, Decal, LightmapGI/VoxelGI, HeightMapShape3D, WorkerThreadPool, ResourceLoader async, ConfigFile/ResourceSaver 0 | Lưu game ConfigFile/ResourceSaver thay JSON tay records.gd/skill_tree.gd; tải map async nếu giật lúc mở | Trung |
| i18n / Localization | strings.csv -> .translation vi/en đăng ký project.godot, fallback vi | TranslationServer/tr() trong code 0, tự tra bảng CSV; chưa pseudolocalization, font fallback chưa rõ | Dùng tr() + set_locale, pause_menu.gd | Trung |
| Performance / Profiling | Bench prims/calls, visibility_range, MultiMesh, shadow cắt, MSAA hạ | Chưa dùng profiler/monitors trong game, chưa animation rate xa, chưa servers trực tiếp | Performance monitor overlay debug, main.gd | Trung |
| Save / File | FileAccess 18, JSON 7, user:// save skill/records | ConfigFile 0, ResourceSaver 0, chưa versioning/migration rõ, chưa atomic write | ConfigFile + ghi tạm rồi đổi tên, records.gd | Trung |

## Phát hiện mới quan trọng nhất ngoài đợt trước
1. InputMap đã khai báo nhưng code chưa đọc: is_action/get_vector/joypad đều 0, KEY_ còn 108. Khai báo chưa bằng dùng; đổi phím/gamepad vẫn chưa chạy.
2. NavigationAgent3D mới gắn node, chưa lái đường đi; địch vẫn lái tránh vật cản tự chế.
3. Âm thanh chưa định vị 3D và chưa bus riêng: địch/sự kiện xa gần nghe như nhau.
4. Lưu game JSON tay, chưa ConfigFile/ResourceSaver/atomic write — mất điện giữa lúc ghi có thể hỏng save.
5. Rendering Forward+ chưa dùng scaling/FSR/SSAO; máy yếu chưa có đường lùi Compatibility.
6. Groups = 0, dữ liệu địch/skill Dictionary nhiều: quản lý 60 địch + 360 nút bằng mảng/dict tự chế, khó mở rộng.
7. Export còn console wrapper + không icon + không ký số: bản phát hành sẽ bị SmartScreen cảnh báo.
8. Networking/XR/2D không dùng là đúng phạm vi game, không phải thiếu sót.

## Thứ tự đề xuất
1. Phán animation rawglb/F9 trên Windows trước, không đổi biến.
2. Nối InputMap vào code + gamepad.
3. Nav agent lái địch thật.
4. Bus audio + âm thanh 3D.
5. ConfigFile/atomic save.
6. Đo FPS máy thật rồi mới scaling/FSR/SSAO.
7. Physics move_and_slide thật sau cùng, rủi ro cảm giác parkour cao nhất.
