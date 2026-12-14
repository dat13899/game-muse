# Generalized F4Map-Style Real-World 3D City Pipeline

Pipeline này đóng gói toàn bộ công thức, quy tắc hình học và shader để chỉ cần đưa vào **bất kỳ link F4Map / Google Maps / OSM hoặc cặp tọa độ `lat, lon` + diện tích `km²`**, hệ thống tự động tải và dựng lại bản đồ 3D sạch sẽ, không xé hình hay chập nháy, không cần chỉnh sửa code thủ công.

---

## 1. Cách đổi map nhanh

### Cách A: Click file batch
Chạy [switch_map.bat](file:///f:/game-muse/switch_map.bat), dán link F4Map / Google Maps hoặc tọa độ `lat, lon`, nhập diện tích (`1.0`, `1.5`, `2.0` km²) -> tự động tải OSM + dựng `data/hanoi_map.json` + mở game.

### Cách B: Dòng lệnh (CLI)
```bash
# Dùng trực tiếp URL từ demo.f4map.com hoặc Google Maps
python tools/fetch_osm_map.py --url "https://demo.f4map.com/#lat=21.0288&lon=105.8525&zoom=17" --area-km2 1.2 --name "Hoan Kiem Lake"

# Hoặc truyền lat/lon trực tiếp
python tools/fetch_osm_map.py --lat 10.7769 --lon 106.7009 --area-km2 1.0 --name "Ben Thanh - Saigon"
```

Sau khi chạy xong, mở [run_game.bat](file:///f:/game-muse/run_game.bat) hoặc bấm `Tab` để bay góc nhìn F4Map, `WASD` để đi bộ nhân vật chibi.

---

## 2. Các công thức và quy tắc chuẩn hóa (đã lưu vào code)

### A. Chiếu tọa độ & chia lưới chống quá tải API (`tools/fetch_osm_map.py`)
- **Chuyển đổi WGS84 `(lat, lon)` -> mét cục bộ `(x, z)`** quanh tâm `(lat0, lon0)`:
  $$x = (\text{lon} - \text{lon}_0) \cdot 111320 \cdot \cos(\text{lat}_0), \quad z = -(\text{lat} - \text{lat}_0) \cdot 110574$$
- **Quy đổi diện tích `area_km2` -> kích thước cạnh mét**:
  $$\text{size\_m} = \sqrt{\text{area\_km}^2} \times 1000$$
- **Chia tile tự động cho OSM `/api/0.6/map`** (mỗi tile `<= 500m x 500m` để không vượt giới hạn node/request, kèm retry 3 lần):
  $$\text{grid} = \max\left(2,\ \left\lceil \frac{\text{size\_m}}{500} \right\rceil\right)$$

### B. Tam giác hóa & loại trùng nhà (Ear-clipping + Hole Bridging)
- Tự nối lỗ thủng sân trong (`multipolygon inner` -> `bridge_holes()`) rồi tam giác hóa `ear_clip()` thuần Python stdlib.
- **Loại bỏ vỏ nhà cha trùng lặp**: Mọi polygon `building` (diện tích `> 80 m²`, `is_part == 0`) có tâm của một `building:part` nằm bên trong sẽ bị loại trước khi xuất JSON để triệt tiêu Z-fighting giữa khối tổng và khối chi tiết.
- **Lọc cây tự động (`tree_clear`)**: Cây xanh sinh ngẫu nhiên dọc đường chính bị loại nếu rơi vào footprint nhà (`buildings`), hồ nước (`water_rings`) hoặc sân thể thao (`sport_rings`).

### C. Xếp tầng độ cao tuyệt đối (`city_builder.gd` — triệt tiêu Z-fighting)
Mọi lớp mặt phẳng có cao độ tách biệt nghiêm ngặt (tăng đơn điệu theo thứ tự vẽ + `step_y` nhỏ theo index polygon/road):
1. Ground base: `y = 0.000` (mở rộng tự động `max(2200, size_m * 1.65)`)
2. Parks / Grass: `0.020 + 0.00028 * i`
3. Athletics tracks: `0.065 + 0.0005 * i`
4. Sport pitches: `0.080 + 0.0005 * i`
5. Historic courtyards: `0.095 + 0.0009 * i`
6. Road curbs: `0.118` (phụ) / `0.120` (chính) `+ 0.00018 * i`
7. Footpaths: `0.145 + 0.00018 * i`
8. Minor streets: `0.180 + 0.00018 * i`
9. Major streets: `0.215 + 0.00018 * i`
10. Water bodies: `0.260 + 0.001 * i` (lớp mặt nước cao hơn rìa công viên/đường ven hồ nhưng không cắt nhau; tường nhà bắt đầu từ `0.0`)

### D. Hình học Godot 4 & Shader chống tối/chập nháy
- **Thứ tự đỉnh Godot 4 CW (Clockwise)**: Mặt ngoài dùng thứ tự `(a, b, c)` và vector pháp tuyến `(c - a) x (b - a)` hướng ra ngoài để `cull_back` chỉ ẩn mặt trong, không làm rỗng tường nhà.
- **Đường nối liên tục (Mitered Polyline Ribbon)**: Bỏ hoàn toàn đĩa tròn tại khớp nối (`_add_disc`) vốn gây sọc tam giác Z-fighting; thay bằng dải băng liên tục có giới hạn miter `<= 1.8 * half_w`.
- **Chuẩn hóa pháp tuyến mặt phẳng (`NORMAL = up` trong fragment shader)**: Các mặt ngang dùng `cull_disabled` ép `NORMAL = normalize((VIEW_MATRIX * vec4(0,1,0,0)).xyz)` để tam giác ngược chiều winding không bị tối xám.
- **Camera Depth Precision (`main.gd`)**: `cam.near = 0.25` khi đi bộ sát mặt đất và tự tăng lên `cam.near = 1.8` khi bay góc nhìn F4Map (`far = 3200.0`) nhằm tối ưu độ phân giải Z-buffer.
- **Tự động tìm điểm Spawn (`spawn`) & Biên di chuyển (`map_size_m`)**: Script Python tự chọn điểm đường bộ/quảng trường gần tâm `(0, 0)` không vướng nhà/tường/hồ; Godot đọc `spawn`, `size_m`, `area_km2`, `location_name` và `steles` (chỉ có nếu vùng chứa Văn Miếu) trực tiếp từ JSON.
