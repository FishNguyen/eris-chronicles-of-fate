# ERIS: Chronicles of Fate — Godot Prototype

## Đây là gì?
Bản prototype RPG 2D chạy bằng Godot 4, có thể mở bằng Godot Editor và chạy trên desktop để kiểm thử gameplay nền. Đây **chưa phải bản game hoàn chỉnh** và chưa phải APK phát hành.

## Đã có trong prototype
- Màn hình bắt đầu và chọn 1 trong 7 nghề.
- Góc nhìn top-down, di chuyển bằng WASD/phím mũi tên.
- Di chuyển cảm ứng cơ bản, nút đánh và hồi máu.
- Quái đuổi theo, đánh, rơi vàng/đồ, EXP và lên cấp.
- Luck mặc định +100 cho nhân vật.
- Checkpoint chuyển map.
- Menu nhân vật và 3 kỹ năng prototype.
- Cheat console tùy chọn.
- Lưu/tải save JSON trong user://eris_save.json.
- Giới hạn 30 FPS.

## Chạy thử
1. Cài Godot 4.3 trở lên.
2. Giải nén thư mục dự án.
3. Mở `project.godot` bằng Godot.
4. Nhấn F6/F5 để chạy.

## Android APK
Để xuất APK cần Godot Android export templates, Android SDK và JDK được cấu hình. Môi trường tạo gói hiện tại không có sẵn toolchain Android/Godot nên không thể tuyên bố đã build hoặc kiểm thử APK. Có thể mở project này trong Godot trên máy có SDK để export Android.

## Điều chưa triển khai
Đây là vertical-slice nền, không phải toàn bộ nội dung yêu cầu. Crafting, hệ thống gear +0..+15, 9 thuộc tính trang bị, boss thành phố, nhiệm vụ tuyến tính, party AI, skill tree riêng đủ 7 nghề, filter loot đầy đủ, âm thanh và hệ thống save nhiều slot cần được phát triển tiếp. Dữ liệu hiện tại dùng hình khối placeholder, chưa có sprite/art/audio cuối cùng.

## Thiết kế an toàn và ổn định
- Save có kiểm tra JSON trước khi nạp.
- Không dùng plugin ngoài.
- Không có kết nối mạng bắt buộc.
- Giới hạn FPS 30.
