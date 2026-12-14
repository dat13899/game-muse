# Millbrook Hero Frame v2

Khung cảnh mẫu dựng lại theo hướng asset vẽ tay, để Đạt duyệt trước khi mở
rộng. Project Godot riêng, không đụng `game-muse-godot` (v48/web) và không
đụng repo đã clone `game-muse`. Bản v1 (texture PIL procedural) giữ ở
`textures/` + `main_v1.gd.bak`.

## Asset v2
- 4 texture sheet vẽ tay tạo bằng công cụ tạo ảnh của Muse, lưu ở
  `assets_ai/` (foliage 3x3, ground/cliff 2x2, water, props). Không dùng
  asset ngoài, không mua, không đăng ký dịch vụ; không có license bên thứ ba.
- `tools/process_ai_assets.py` cắt sheet, tách nền magenta (chroma key +
  despill), cân màu theo palette mẫu, làm tile wrap được, ghép đường đất
  (texture đất AI) vào nền cỏ AI, xuất `textures_v2/`.
- Cây = vài card lớn nguyên cụm tán vẽ tay xếp lớp (tối sau, sáng trước),
  thông xếp tầng card, đá/nhân vật sprite vẽ tay, vách đá texture strata
  be xám + cột buttress, thác/nước texture vẽ tay, cỏ sợi MultiMesh,
  nắng ấm bóng dài mềm, tilt-shift/vignette shader.

## Chạy / chụp lại
```bash
python3 tools/process_ai_assets.py      # xử lý lại asset AI -> textures_v2
./run_screenshot.sh ~/workspace/millbrook-hero-v2.png
```
Mở bằng Godot 4.3: `Godot --path ~/workspace/millbrook-hero`
(không đặt HERO_OUT thì scene đứng yên ở khung hero).

Ảnh: `~/workspace/millbrook-hero-v2.png`,
so sánh mẫu | bản mới: `~/workspace/millbrook-hero-compare-v2.png`.

## v3 — khối 3D thật phủ asset vẽ tay
- `tools/prep_v3_textures.py`: từ `textures_v2/` tạo `textures_v3/` opaque
  tileable để phủ lên khối (fill alpha, mirror-tile; vách blur dọc bỏ vân gỗ).
- `tools/build_v3_blender.py` (Blender 4.3.2 headless): sculpt terrain 2 tầng
  lip meander + gorge thác bằng heightfield noise, tán cây nhiều thùy displaced,
  thông tầng scallop, thân/cành tube, đá khối, suối/hồ ribbon bờ cong, thác
  sheet cong; phủ texture v3 + vertex color. Xuất `models/hero3.glb` (16MB,
  96k verts/174k faces) + `models/hero3.blend`.
- `main.gd` nạp GLB runtime (GLTFDocument), cỏ sợi, nhân vật, nắng ấm bóng
  dài, tilt-shift. Bản v2 giữ ở `main_v2.gd.bak`.
```bash
python3 tools/prep_v3_textures.py
~/workspace/tools/blender/blender-4.3.2-linux-x64/blender -b --python tools/build_v3_blender.py
./run_screenshot.sh ~/workspace/millbrook-hero-v3.png
```
Ảnh: `~/workspace/millbrook-hero-v3.png`,
so sánh: `~/workspace/millbrook-hero-compare-v3.png`.

## v4 — texture riêng cho phủ khối + sculpt chi tiết hơn
- `assets_ai_v4/`: 4 texture vẽ tay tạo ảnh RIÊNG cho phủ khối (foliage lá
  nhỏ dày, cliff be nâu strata, grass vàng xanh, water/waterfall), không cắt
  từ card v2. `tools/prep_v4_textures.py` làm seamless tileable, cân màu,
  sinh normal map (`textures_v4/*_n.png`, 30 file).
- `tools/build_v4_blender.py`: terrain lưới mịn hơn, cliff noise chunky,
  buttress cột đá nhô thật 2 tầng + gorge, tán 22 thùy nhỏ/cây UV repeat cao,
  thông 9 tầng, đường đất ribbon nhạt riêng, nước xanh xám sâu, vertex color
  AO sâu hơn. Xuất `models/hero4.glb` (~52MB, 202k verts/373k faces) +
  `hero4.blend`. Bản v3 giữ ở `main_v3.gd.bak` + `models/hero3.glb`.
- `main.gd`: nạp hero4, grade ấm sâu (contrast 1.10, saturation 1.04),
  nắng thấp ấm bóng dài opacity 0.96, ambient xanh lạnh giảm, cỏ sợi nhỏ/dày.
```bash
python3 tools/prep_v4_textures.py
~/workspace/tools/blender/blender-4.3.2-linux-x64/blender -b --python tools/build_v4_blender.py
./run_screenshot.sh ~/workspace/millbrook-hero-v4.png
```
Ảnh: `~/workspace/millbrook-hero-v4.png`,
so sánh: `~/workspace/millbrook-hero-compare-v4.png`.

## v5 — vách khối đá thật + rừng chồng lớp + tối ưu dung lượng
- `tools/prep_v5_textures.py`: textures_v4 -> `textures_v5/` 512px (normal
  256px), khử vân strata ngang ở cliff/gorge/rock (blur + blotch + tint be
  nâu ấm). Tổng texture 7.8MB thay ~38MB.
- `tools/build_v5_blender.py`: vách 2 tầng + gorge là khối đá chồng lấp bất
  quy tắc (block chính, vai/lip dẹt, ledge nhô, talus chân vách) thay mặt
  strata phẳng; rừng dày hơn (+16 cây lá rộng, +5 thông, bụi lấp khoảng
  trống, tán chồng nhau); bọt/churn ở chân 2 thác, mép lip và bờ hồ;
  terrain step 0.30, lobe 8x13, thùy tán 13/cây, thông 7 tầng.
  Xuất `models/hero5.glb` 17MB (v4: 50MB), 159k verts/284k faces.
  Bản v4 giữ ở `main_v4.gd.bak` + `models/hero4.glb`.
```bash
python3 tools/prep_v5_textures.py
~/workspace/tools/blender/blender-4.3.2-linux-x64/blender -b --python tools/build_v5_blender.py
./run_screenshot.sh ~/workspace/millbrook-hero-v5.png
```
Ảnh: `~/workspace/millbrook-hero-v5.png`,
so sánh: `~/workspace/millbrook-hero-compare-v5.png`.

## v6 — đá mặt phẳng gãy + tán lá nhỏ nhiều lớp
- `tools/prep_v6_textures.py`: textures_v5 -> `textures_v6/` (7.7MB);
  đá be nâu xám bớt tan, fissure mờ; lá sâu bớt lime; cỏ olive;
  nước xanh xám sâu; thác vệt dọc + foam ở chân. Normal 192px.
- `tools/build_v6_blender.py`: đá là đa diện mặt phẳng lớn bất quy tắc
  (ring jitter + notch, flat shading, tint theo hướng mặt: đỉnh sáng,
  hốc sâu tối) cho vách 2 tầng/gorge/talus/đá rời, thay lobe tròn mịn;
  tán cây 40 cụm lá nhỏ 3 lớp (váy/mid/crown) quanh lõi tối, thân cong
  thấp, váy tán che thân; thông 9 tầng rủ scallop dày; bọt thác là
  cụm đĩa churn nhỏ. Xuất `models/hero6.glb` 17.5MB (v5: 17MB),
  163k verts/226k faces. Bản v5 giữ ở `main_v5.gd.bak` + `models/hero5.glb`.
- `main.gd`: nạp hero6, grade dịu hơn (saturation 0.94, contrast 1.04),
  ambient xanh tăng, bóng mềm opacity 0.88 blur 5.
```bash
python3 tools/prep_v6_textures.py
~/workspace/tools/blender/blender-4.3.2-linux-x64/blender -b --python tools/build_v6_blender.py
./run_screenshot.sh ~/workspace/millbrook-hero-v6.png
```
Ảnh: `~/workspace/millbrook-hero-v6.png`,
so sánh: `~/workspace/millbrook-hero-compare-v6.png`.

## v8 — chi tiết vẽ tay trên vách + tán lá sâu nhiều lớp
- `assets_ai_v8/`: 2 texture vẽ tay tạo ảnh mới (cliff cột đá/gờ/nứt,
  foliage lá nhỏ nhiều lớp). `tools/prep_v8_textures.py` làm seamless thật
  (offset crossfade, xoay cliff cho strata thành cột dọc), sinh normal map
  từ height, cỏ/đường/nước/thác tinh chỉnh từ v7, xuất `textures_v8/`
  (~4,5MB sau bước hạ 384px/192px normal).
- `tools/build_v8_blender.py`: vách liền profile gờ sắc hơn, cột/rib dọc
  bất quy tắc, buttress mạnh hơn, shade theo cột; tán 7 thùy chính + 34
  cụm phụ chìm/lớp, bụng tán tối ngọn nắng ấm; thông 9 tầng rủ scallop;
  đường đất 10 cột mép cong mềm fade cỏ. Xuất `models/hero8.glb`
  13,8MB, 154k verts/244k faces + `hero8.blend`. Bản v7 giữ ở
  `main_v7.gd.bak` + `models/hero7.glb`.
- `main.gd`: nạp hero8, grade ấm trong hơn, cỏ sợi 4.600 cụm nhỏ dày.
```bash
python3 tools/prep_v8_textures.py
~/workspace/tools/blender/blender-4.3.2-linux-x64/blender -b --python tools/build_v8_blender.py
./run_screenshot.sh ~/workspace/millbrook-hero-v8.png
```
Ảnh: `~/workspace/millbrook-hero-v8.png`,
so sánh: `~/workspace/millbrook-hero-compare-v8.png`.

## v9 — texture phân giải cao không lặp + silhouette tự nhiên
- `assets_ai_v9/`: 2 texture vẽ tay tạo ảnh mới (cliff cột đá bất quy tắc,
  foliage cụm lá mềm). `tools/prep_v9_textures.py` cắt variant offset/flip
  (cliff/cliff1 768px, canopy/canopy1 640px), seamless crossfade, normal
  256/192px, nước xanh xám nhạt hơn; `textures_v9/` ~7,4MB.
- `tools/build_v9_blender.py`: vách đổi variant cliff/cliff1 + UV offset theo
  đoạn để phá lặp, silhouette lip/buttress bất quy tắc mạnh hơn, tán lệch
  tâm bất đối xứng nhiều thùy chồng, thông trôi lệch tầng, bụi tránh nhân
  vật. Xuất `models/hero9.glb` 17,0MB, 160k verts/254k faces + `hero9.blend`.
  Bản v8 giữ ở `main_v8.gd.bak` + `models/hero8.glb`.
- `main.gd`: nạp hero9, grade mềm hơn, nhân vật lớn/tiến hơn, không bị bụi che.
```bash
python3 tools/prep_v9_textures.py
~/workspace/tools/blender/blender-4.3.2-linux-x64/blender -b --python tools/build_v9_blender.py
./run_screenshot.sh ~/workspace/millbrook-hero-v9.png
```
Ảnh: `~/workspace/millbrook-hero-v9.png`,
so sánh: `~/workspace/millbrook-hero-compare-v9.png`.

## v10 — texture lá/đường/cỏ vẽ tay mềm + nén model
- `assets_ai_v10/`: 3 texture vẽ tay tạo ảnh mới (foliage cụm lá mềm,
  grass meadow vàng xanh, dirt path be ấm). Không asset ngoài/mua/đăng ký.
- `tools/prep_v10_textures.py`: seamless + variant, lá sâu bớt lime/dither,
  cỏ loang nắng bóng (blotch), đường đất ấm bớt phiến sáng, vách/nước từ v9
  làm mềm vệt dọc/loang, thác vệt bất quy tắc đa tần + foam churn + alpha
  fade mép. Texture nén 512px màu / 160px normal, tổng ~6,1MB.
- `tools/build_v10_blender.py`: đường đất densify cong mềm, vertex color
  fade mép vào cỏ, terrain loang nắng, tán tint bớt lime, giảm hình học
  (terrain/cliff step lớn hơn, cụm phụ tán 34->18, lobe/pine/bush coarser,
  foam nhỏ/ít hơn), export JPEG quality 82 (AUTO). Xuất
  `models/hero10.glb` 12,1MB (v9: 17,0MB), 98k verts/147k faces.
  Bản v9 giữ ở `main_v9.gd.bak` + `models/hero9.glb`.
- `main.gd`: nạp hero10, grade mềm ấm trong hơn, bóng mềm hơn, cỏ sợi olive.
```bash
python3 tools/prep_v10_textures.py
~/workspace/tools/blender/blender-4.3.2-linux-x64/blender -b --python tools/build_v10_blender.py
./run_screenshot.sh ~/workspace/millbrook-hero-v10.png
```
Ảnh: `~/workspace/millbrook-hero-v10.png`,
so sánh: `~/workspace/millbrook-hero-compare-v10.png`.

## v11 — thảm cỏ chiều sâu + thác trắng churn
- `tools/prep_v11_textures.py`: từ textures_v10 tạo `textures_v11/`; cỏ/ground
  olive vàng loang nắng bóng mạnh + 9.000 nét sợi cỏ tileable; thác trắng
  sáng vệt dọc đa lớp + sợi nước tối + foam churn nặng nửa dưới; vẽ sprite
  cụm lá cỏ `tuft_blades.png`. Không asset ngoài.
- `tools/build_v11_blender.py`: thác rộng hơn + lớp thác trong thứ hai,
  emission nhẹ, foam/churn dày gấp ~2,5 lần ở chân 2 thác/mép lip/bờ hồ.
  Xuất `models/hero11.glb` ~13,0MB. Bản v10 giữ ở `main_v10.gd.bak` +
  `models/hero10.glb` + `textures_v10/`.
- `main.gd`: nạp hero11; cỏ MultiMesh 15.000 cụm lá chéo (cross-quad),
  tiền cảnh lớn hơn, màu loang nắng bóng theo patch noise, mọc theo cụm;
  mist billboard mờ ở chân 2 thác.
```bash
python3 tools/prep_v11_textures.py
~/workspace/tools/blender/blender-4.3.2-linux-x64/blender -b --python tools/build_v11_blender.py
./run_screenshot.sh ~/workspace/millbrook-hero-v11.png
```
Ảnh: `~/workspace/millbrook-hero-v11.png`,
so sánh: `~/workspace/millbrook-hero-compare-v11.png`.
Chưa đẩy v11 lên GitHub (chờ Đạt duyệt).

## v12 — cỏ mềm loang bóng + thác chảy shader
- `tools/prep_v12_textures.py`: từ v11, cỏ nền sáng vàng nhạt loang nắng
  ấm/bóng xanh dương, nét sợi mịn; thác trắng xanh xám vệt mờ, bọt hạt
  mịn; sprite cụm cỏ sợi cong mỏng alpha taper. `textures_v12/`.
- `tools/build_v12_blender.py`: như v11, mặt thác cong mịn hơn (22x18),
  đĩa bọt nhỏ/mịn hơn. Xuất `models/hero12.glb` ~13,1MB.
- `main.gd`: 17.000 cụm cỏ shader `grass_tuft.gdshader` (gốc olive ->
  ngọn vàng nhạt, sway nhẹ), phân bố noise bất quy tắc, mép lip thưa;
  bóng cây loang xanh trên cỏ; 4 lớp thác cong shader
  `waterfall_flow.gdshader` (2 lớp vệt cuộn + hạt churn chân thác, alpha
  mép mềm); mist mềm hơn. Bản v11 giữ ở `main_v11.gd.bak` + hero11.glb.
```bash
python3 tools/prep_v12_textures.py
~/workspace/tools/blender/blender-4.3.2-linux-x64/blender -b --python tools/build_v12_blender.py
./run_screenshot.sh ~/workspace/millbrook-hero-v12.png
```
Ảnh: `~/workspace/millbrook-hero-v12.png`,
so sánh: `~/workspace/millbrook-hero-compare-v12.png`.

## Bản playable + Web (v12, 2026-12-14)

- Chơi: WASD/phím mũi tên dạo quanh 3 tầng cỏ; kéo vuốt trên điện thoại.
  Leo thang gỗ ở đường đất (x≈-3.6) giữa tầng giữa/tầng dưới; không đi
  xuống hồ/suối, không leo vách dốc trực tiếp. HUD: 3 tim, tên khu,
  hotbar 4 ô (trang trí, chưa gắn chức năng).
- Autotest: `./run_autotest.sh` (đi đông, leo thang xuống, tới mép hồ bị
  chặn, quay lại leo lên; chụp `~/workspace/millbrook-hero-v12-playable.png`).
- Export Web: `./export_web.sh` → `~/workspace/millbrook-hero-web-build/web/`
  (~49,3MB tải đầu). Bản tĩnh v12 giữ ở `main_v12.gd.bak`.
