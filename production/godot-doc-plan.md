# Plan làm toàn bộ theo doc Godot 4.8
Nguyên tắc: từng sprint nhỏ, test unit+E2E, ảnh chụp, local, không đẩy git/gửi build khi Đạt chưa bảo. Animation Windows phán trước khi đổi biến lớn.

Sprint A Animation: build rawglb+F9 diag, Đạt phán; nếu STATIC sửa theo diag.
Sprint B InputMap thật: code đọc is_action/get_vector, gamepad, đổi phím trong pause menu, giữ phím cũ dự phòng.
Sprint C Navigation: NavigationAgent3D lái địch tinh anh theo navmesh, giữ lái tránh làm dự phòng ngoài vùng.
Sprint D Audio: bus SFX/BGM, AudioStreamPlayer3D định vị, AudioStreamPolyphonic.
Sprint E Save: atomic write tmp+rename, ConfigFile settings, giữ tương thích save cũ.
Sprint F Rendering: đo FPS máy thật, scaling/FSR, đường lùi Compatibility, texture streaming.
Sprint G Physics: CharacterBody3D move_and_slide từng phần, leo mái giữ logic parkour.
Sprint H Export: bỏ console wrapper, icon, version, ký số nếu Đạt duyệt chứng chỉ.
Sprint I Code: groups địch/đồ vật, giảm Dictionary, Timer/Tween thay đếm tay.
Mỗi sprint: bump version, test, báo đạt/chưa đạt.
