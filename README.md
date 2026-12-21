# Tro và Đèn: bản chơi thử (Godot 4.8)

Mở `project.godot` bằng Godot rồi bấm F5.

| Phím | Việc |
|---|---|
| A / D | Đi, lái, chèo |
| Space | Nhảy (2 lần) |
| Q (hoặc Shift) | Lướt |
| Chuột trái | Dùng đồ đang cầm: chém, bắn, đặt bẫy, ăn, uống, gieo |
| Giữ chuột trái (nỏ) | Gồng, sát thương 2 lên 6 |
| 1-6 | Đổi đồ: rựa, nỏ, bẫy, đồ ăn, nước, hạt giống |
| E | Tương tác |
| F / R / G | Đặt bẫy / uống nước / gieo hạt |
| B rồi 1-9, 0 | Xây: rào, tường, súng tự động, tháp nỏ, lều, giếng, bàn chế tạo, pin mặt trời, đèn pha, bếp |
| M / H / N | Mini map / bảng phím / tắt tiếng |
| F5 | Lưu |

File lưu nằm trong `%APPDATA%\Godot\app_userdata\Tro va Den\`: `save.json` (nhân vật, đêm đang dở) và thư mục `save_map` (mọi mảnh đã đi qua, 64 mảnh một file). Muốn chơi lại từ đầu thì xóa **cả hai**.

Kiểm tra: `godot --headless --fixed-fps 60 --path . res://tests/test.tscn`

## Trồng trọt
- Chỉ trồng được trong khu an toàn (vạch xanh trên mini map). Đất bên ngoài nhiễm độc.
- G gieo hạt, E tưới, E thu hoạch. Cây chín sau 150 giây, tưới thì nhanh gấp đôi, vẫn lớn khi bạn đi xa.
- Quanh khu an toàn (2 mảnh mỗi bên) không có quái.

## Địa hình
- Đồi thoải liền mạch, không có hố. Trạm 9, khu an toàn và bờ biển bằng phẳng.

## Xăng
- Lái xe tốn xăng (bình đầy chạy khoảng 8 km). Trong xe bấm R để đổ một can (+40%).
- Can xăng nằm rải rác, nhiều ở khu phố và khu công nghiệp. Khu an toàn có cột xăng (E lấy 3 can).

## Bắt đầu
Chơi mới là tay trắng. Thùng đầu tiên lục được có rựa, sau đó tới nỏ và rìu; đồ ăn, nước, hạt giống, xăng cũng phải đi tìm. Ô đồ chỉ hiện khi đã có món đó.

## Menu
Mở game vào menu chính: Tiếp tục (bản lưu gần nhất), Chơi mới (bản cũ được đổi tên cất lại, không xoá), Thoát. Trong game bấm Esc để tạm dừng, lưu, về menu.

## Tính năng thêm
- **Độ xe** (bàn chế tạo, E): giáp, lưỡi ủi, thùng chở đồ, bình xăng lớn.
- **Người sống sót:** E để cứu, đưa về trạm, lều hoặc khu an toàn rồi bấm V. Họ làm vườn, gác hoặc nấu ăn khi bạn ở gần.
- **Chó:** cho 1 đồ hộp để nhận nuôi; sủa báo, cắn phụ, tha đồ.
- **Nhà hoang:** E vào lục 3 chỗ, có thể bị zombie phục kích.
- **Thời tiết:** mưa axit, bão cát, bão tuyết; trú trong lều, nhà, xe hoặc khu an toàn.
- **Thương nhân:** đổi nắp chai lấy đồ. **Radio:** nhiệm vụ SOS trên mini map.
- **Vũ khí:** ô 7 rìu, ô 8 súng hoa cải, ô 9 bom xăng.

## Độ bền xe
- Tông zombie, tinh anh, trùm hay bị cào đều làm xe hư và chậm lại. Hết độ bền thì xe nằm im.
- Ngồi trong xe bấm F để sửa (3 phế liệu, +40%). Giáp và lưỡi ủi giảm hư hại.

## Chòi canh và hầm
- Chòi ba tầng: nhảy đôi để leo, zombie không lên được, bắn nỏ chúc xuống theo chuột. Trên đỉnh có thùng đồ.
- Miệng hầm: E để xuống, đi lại lục đồ, trú bão. E ở thang để lên.
- Trạm 9: chòi nằm một mảnh bên trái, hầm một mảnh bên phải.

## Trạm dừng chân và dịch chuyển
- Cứ khoảng 5 mảnh đường có một cột đèn. Đi ngang là thắp, và gục sẽ tỉnh lại ở đó.
- Đứng cạnh cột bấm E để dịch chuyển tới trạm đã thắp (ban ngày). Xe ở lại chỗ cũ.

## Đêm trăng máu
- Đêm thứ 2, 5, 8...: quái săn bạn ở bất cứ đâu, 5 đợt, có tinh anh và trùm.
- Trốn được trong hầm, khu an toàn hoặc trên chòi. Sống tới sáng được thưởng lớn. Gục thì đêm sau vẫn trăng máu.

## Đồ họa
Mặc định là kiểu điện ảnh (màu trầm, sương, tia sáng). Esc > "Đồ họa" để chuyển về màu sáng.

## Totem khu an toàn
Hai đầu mỗi khu an toàn có totem. Giữa hai totem quái không sinh ra và không đi vào được.

## Đói khát và nấu ăn
- Thanh cam là no, thanh xanh là nước. Cạn một trong hai thì 20 giây mất một tim.
- Đứng cạnh thùng lửa hoặc bếp, bấm E rồi chọn số để nấu.
- Lấy nước ở giếng (E), xin Cô Mận, hoặc tìm trong thùng.

## Khu an toàn
- Sinh ngẫu nhiên, khoảng 1/25 số mảnh đất, vạch xanh trên mini map.
- Có lính canh, súng lắp sẵn, giếng, bàn chế tạo, thùng lửa, lều. Zombie không vào được, đất sạch.
- Chỉ xuất hiện ở vùng chưa từng đi qua.

## Chạy bản đã đóng gói
Mở `build/TroVaDen.exe` (giữ file `TroVaDen.pck` cạnh nó).

## Quái
- Khu thường: vài zombie. Khu đông: thêm zombie và tinh anh (vàng, máu gấp 3).
- Khu đông ở phố và khu công nghiệp có trùm (tím, 40 máu).
- Khu vắng: không có zombie, chỉ có chó và lợn rừng biến dị, hạ được lấy thịt.
- Chỉ áp dụng cho vùng đất chưa từng đi qua.

## Đi xa
- **Ô tô:** có một chiếc ở Trạm 9, thêm xe nằm rải bên đường. A/D lái (tối đa khoảng 195 km/h), Space nhún, chạy trên 34 km/h thì phóng qua được hố cọc, tông được zombie.
- **Zone:** mỗi zone dài khoảng 2 km: Phố Đổ Nát, Rừng Hoang, Vùng Biển, Vùng Tuyết, Khu Công Nghiệp, Sa Mạc, lặp lại.
- **Biển:** không đi bộ hay lái xe qua được. Cần 6 gỗ và 4 phế liệu để đóng thuyền (mỗi thùng cho 2 gỗ, 1 phế liệu). Xe phải để lại bên bờ.

Cắt lại ảnh công trình của các zone: `python tools/cut_props.py` (chạy ở thư mục gốc).

Chưa có: bom xăng, rìu, súng, các khu đặc biệt.
