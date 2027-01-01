ERIS: CHRONICLES OF FATE - ANDROID BUILD FIX KIT

Đã đối chiếu các file công khai trên nhánh main:
- ERIS_Chronicles_of_Fate_Godot/scripts/game.gd
- ERIS_Chronicles_of_Fate_Godot/project.godot
- ERIS_Chronicles_of_Fate_Godot/export_presets.cfg
- .github/workflows/android-apk.yml

Cách áp dụng:
1) Giải nén bộ này vào thư mục gốc repository (cùng cấp với thư mục
   ERIS_Chronicles_of_Fate_Godot và .github).
2) Chạy: python apply_fix.py
   Script sửa game.gd, project.godot và export_presets.cfg. Script kiểm tra
   các file/đoạn code trước khi sửa để tránh sửa nhầm phiên bản.
3) Chép đè .github/workflows/android-apk.yml bằng file cùng đường dẫn trong
   bộ fix kit này.
4) Commit toàn bộ thay đổi lên nhánh main.
5) Vào GitHub Actions, chạy workflow Build Android APK.
6) Nếu thành công, tải artifact ERIS-Android-Debug-APK ở trang run.

Những gì bộ fix thay đổi:
- game.gd: khai báo rõ int/String cho damage, rarity, item_id và k.
- game.gd: tự loại bỏ dòng event.keycode nếu bị đặt ngoài hàm _input(event).
- project.godot: bật ETC2/ASTC texture import, điều kiện cần cho Android export.
- export_presets.cfg: dùng debug keystore đúng đường dẫn /root/debug.keystore
  do image barichello/godot-ci:4.3 cung cấp.
- workflow: cài SDK Platform 34, Build Tools 34.0.0, NDK r23c và CMake theo
  tài liệu Godot 4.3; xác nhận đúng Java/SDK/template; tạo build/ trong đúng
  thư mục project; kiểm tra APK tồn tại trước khi upload.

Lưu ý:
- Workflow dựa trên layout hiện tại: project.godot nằm trong
  ERIS_Chronicles_of_Fate_Godot/.
- Không thêm `var k = event.keycode` ở đầu game.gd. `event` chỉ tồn tại trong
  hàm _input(event: InputEvent).
- Source main đang công khai hiện có `var filter_epic := true` ở dòng 30,
  không có tham chiếu `event` ở dòng đó. Nếu log mới vẫn báo event tại dòng 30,
  hãy xác nhận run đang dùng commit SHA mới nhất.
- Bộ này chưa phải bằng chứng APK đã build thành công; phải chạy GitHub Actions
  để kiểm tra bằng chính Godot 4.3 và Android toolchain.
- Đây là debug APK, chưa phải bản release để phát hành Google Play.
