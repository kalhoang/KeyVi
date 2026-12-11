# Nhật ký thay đổi

Mọi thay đổi đáng chú ý của KeyVi được ghi trong file này. Phiên bản 1.0.0 là bản phát hành công khai đầu tiên; các bản thử nghiệm riêng trước đó không được liệt kê.

Đây là bản tiếng Việt của [CHANGELOG.md](CHANGELOG.md), có cùng các tiêu đề phiên bản, và là nguồn của trang nhật ký thay đổi tiếng Việt trên website. Định dạng theo [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/); số phiên bản theo [Semantic Versioning](https://semver.org/) (QA-R26).

Mỗi phiên bản ghi đầy đủ các thay đổi ở đây. Cửa sổ cập nhật chỉ hiện ghi chú phát hành ngắn, tối đa năm dòng cho mỗi ngôn ngữ (mục danh sách và đoạn văn; tiêu đề nhóm không tính, PRD-R51). Phần nào có từ năm dòng trở xuống thì được dùng luôn làm ghi chú phát hành, như bản 1.0.0; phần dài hơn thì ghi chú phát hành là một file ngắn tóm tắt lại, truyền bằng `--notes-vi`, và cửa sổ cập nhật có liên kết tới phần đầy đủ ở đây. Nội dung viết bằng lời người dùng hiểu được và nêu tên ứng dụng liên quan (QA-R66, QA-R67). Các nhóm dùng tiêu đề tiếng Việt: Thêm, Thay đổi, Sắp bỏ, Đã bỏ, Sửa lỗi, Bảo mật và Lỗi đã biết (ứng với Added, Changed, Deprecated, Removed, Fixed, Security và Known issues của bản tiếng Anh).

## [Unreleased]

## [1.1.1] - 2026-12-11

### Thêm

- KeyVi nay tự sửa một từ tiếng Anh bạn gõ nhầm khi bạn gõ xong từ đó và chỉ có đúng một từ phù hợp: "androdi" thành "android", "gramar" thành "grammar". Từ tiếng Việt, từ viết hoa toàn bộ và chữ gõ trong Terminal hay trình soạn mã không bao giờ bị đổi. Nhấn Escape ngay sau đó để lấy lại từ bạn đã gõ. Tùy chọn "Tự sửa từ gõ nhầm" trong Cài đặt > Kiểu gõ được bật sẵn.
- Từ bạn lấy lại bằng phím Escape được thêm vào danh sách mới "Không tự sửa" trong Cài đặt > Kiểu gõ và không bao giờ bị sửa nữa. Bạn có thể thêm hay xóa từ trong danh sách này, và danh sách được xuất và nhập cùng các cài đặt khác.
- Khi một bản cập nhật đã tải xong và đang chờ bạn thoát KeyVi hoặc khởi động lại máy để cài, menu KeyVi nay cho biết; chọn "Cài ngay và mở lại" để cài ngay.
- Trong 24 giờ sau khi cập nhật, menu KeyVi cho biết bạn đang dùng bản nào; chọn "Xem có gì mới" để đọc những thay đổi của bản đó.

### Thay đổi

- KeyVi nay kiểm tra cập nhật mỗi 6 giờ thay vì mỗi ngày một lần, ở cả kênh ổn định lẫn kênh beta. Khi "Tự động cài cập nhật" đang tắt, bản cập nhật bạn để lại sau sẽ được đề nghị lại ở mỗi lần kiểm tra cho tới khi bạn cài hoặc bỏ qua bản đó.

### Sửa lỗi

- Nhấn Escape ngay sau một từ nay trả lại từ tiếng Việt khi KeyVi đổi từ đó sang tiếng Anh chỉ vì các từ đứng trước là tiếng Anh: trong "Thanks Giving bả với", dấu cách sau "bả" làm từ này thành "bar" và Escape không lấy lại được "bả"; nay thì được. Điều này cũng áp dụng cho các từ thông dụng như "there" và "this" gõ sau từ tiếng Anh, nên nhấn Escape ngay sau một từ như vậy sẽ đổi từ đó; nhấn Escape thêm lần nữa để dùng như bình thường. Từ tự nó đã là tiếng Anh, như "best", không bị ảnh hưởng.
- Từ bắt đầu bằng chữ w mà bạn gõ thành ww, theo thói quen gõ hai lần phím w để ra chữ w, nay ra đúng chữ bạn muốn gõ khi gõ xong: "wwebview" thành "webview" thay vì "wwebview", "WwordPress" thành "WordPress", và từ có chữ cái đầu viết hoa vẫn giữ chữ hoa: "Wwade" thành "Wade". Xóa lùi vào từ đó rồi gõ xong lần nữa vẫn giữ đúng chữ bạn đang thấy.
- Nhật ký sức khỏe ứng dụng nay ghi đúng kênh cập nhật bạn chọn khi KeyVi khởi động; trước đây luôn ghi "stable".

### Lỗi đã biết

- Ngay sau khi bạn bấm chuột vào giữa một dòng, từ gõ liền sau #, @ hay / có thể bị sửa ("#androdi" thành "#android"). Nhấn Escape để lấy lại từ đó.
- Từ gõ nhầm đứng trước dấu chấm được sửa ngay khi bạn gõ dấu chấm, kể cả khi sau đó là một địa chỉ web: "googel.com" thành "google.com".
- Nếu bạn đã chọn một chế độ tương thích cho Microsoft Word trong Cài đặt > Ứng dụng, hoặc đã giữ kết quả thử tự động cho Word, KeyVi vẫn có thể tạm dừng trong Word khi không thấy ô nhập chữ. Hãy chọn "Vẫn gõ tiếng Việt trong Microsoft Word" trong menu KeyVi, hoặc đặt lại chế độ tương thích của Word về Tự động.

## [1.1.0-beta.2] - 2026-11-23

### Sửa lỗi

- Nhấn Escape ngay sau một từ nay trả lại từ tiếng Việt khi KeyVi đổi từ đó sang tiếng Anh chỉ vì các từ đứng trước là tiếng Anh: trong "Thanks Giving bả với", dấu cách sau "bả" làm từ này thành "bar" và Escape không lấy lại được "bả"; nay thì được. Điều này cũng áp dụng cho các từ thông dụng như "there" và "this" gõ sau từ tiếng Anh, nên nhấn Escape ngay sau một từ như vậy sẽ đổi từ đó; nhấn Escape thêm lần nữa để dùng như bình thường. Từ tự nó đã là tiếng Anh, như "best", không bị ảnh hưởng.

## [1.1.0-beta.1] - 2026-11-22

### Thêm

- KeyVi nay tự sửa một từ tiếng Anh bạn gõ nhầm khi bạn gõ xong từ đó và chỉ có đúng một từ phù hợp: "androdi" thành "android", "gramar" thành "grammar". Từ tiếng Việt, từ viết hoa toàn bộ và chữ gõ trong Terminal hay trình soạn mã không bao giờ bị đổi. Nhấn Escape ngay sau đó để lấy lại từ bạn đã gõ. Tùy chọn "Tự sửa từ gõ nhầm" trong Cài đặt > Kiểu gõ được bật sẵn.
- Từ bạn lấy lại bằng phím Escape được thêm vào danh sách mới "Không tự sửa" trong Cài đặt > Kiểu gõ và không bao giờ bị sửa nữa. Bạn có thể thêm hay xóa từ trong danh sách này, và danh sách được xuất và nhập cùng các cài đặt khác.

### Sửa lỗi

- Từ bắt đầu bằng chữ w mà bạn gõ thành ww, theo thói quen gõ hai lần phím w để ra chữ w, nay ra đúng chữ bạn muốn gõ khi gõ xong: "wwebview" thành "webview" thay vì "wwebview", "WwordPress" thành "WordPress", và từ có chữ cái đầu viết hoa vẫn giữ chữ hoa: "Wwade" thành "Wade" thay vì "wade". Xóa lùi vào từ đó rồi gõ xong lần nữa vẫn giữ đúng chữ bạn đang thấy.

### Lỗi đã biết

- Ngay sau khi bạn bấm chuột vào giữa một dòng, từ gõ liền sau #, @ hay / có thể bị sửa ("#androdi" thành "#android"). Nhấn Escape để lấy lại từ đó.
- Từ gõ nhầm đứng trước dấu chấm được sửa ngay khi bạn gõ dấu chấm, kể cả khi sau đó là một địa chỉ web: "googel.com" thành "google.com".

## [1.0.2] - 2026-12-02

### Thay đổi

- Nhật ký sức khỏe ứng dụng nay ghi mã định danh của ứng dụng bạn đang dùng mỗi khi KeyVi đổi trạng thái, và khi KeyVi tạm dừng vì không thấy ô nhập chữ, hoặc vẫn gõ tiếp trong Microsoft Word dù Word không báo ô nhập chữ, thì ghi thêm loại ô nhập đang được chọn, để báo lỗi về một ứng dụng như Microsoft Word cho thấy con trỏ đang ở đâu. Nhật ký vẫn không chứa nội dung bạn gõ.

### Sửa lỗi

- Trong Microsoft Word, bạn nay gõ được tiếng Việt ngay cả khi KeyVi không nhận ra con trỏ đang nằm trong văn bản. Trước đây chữ có thể bị mất dấu cho tới khi bạn khởi động lại KeyVi.
- Bản KeyVi bạn tự biên dịch từ mã nguồn không còn kiểm tra cập nhật hay tự thay bằng bản phát hành chính thức; chỉ bản phát hành tải từ trang web mới tự cập nhật.
- Khi KeyVi tạm dừng trong một ứng dụng vì không thấy ô nhập chữ, ví dụ trong Finder, dòng "Vẫn gõ tiếng Việt trong <ứng dụng>" trong menu KeyVi không còn biến mất ngay khi bạn mở menu, nên bạn chỉ cần bấm một lần để KeyVi gõ tiếng Việt lại trong ứng dụng đó. "Báo lỗi..." chọn từ menu đó nay mô tả đúng lần tạm dừng bạn đã thấy.

### Lỗi đã biết

- Nếu bạn đã chọn một chế độ tương thích cho Microsoft Word trong Cài đặt > Ứng dụng, hoặc đã giữ kết quả thử tự động cho Word, KeyVi vẫn có thể tạm dừng trong Word khi không thấy ô nhập chữ. Hãy chọn "Vẫn gõ tiếng Việt trong Microsoft Word" trong menu KeyVi, hoặc đặt lại chế độ tương thích của Word về Tự động.

## [1.0.1] - 2026-11-22

### Thay đổi

- Khi phím cuối cùng của một từ là phím xóa dấu (z trong Telex, 0 trong VNI), chữ không dấu bạn đang thấy được giữ nguyên khi kết thúc từ, ví dụ "duong", thay vì trở lại các phím đã gõ.
- Các cụm tiếng Anh "day off", "sale off" và "a mess" nay giữ đúng từ bạn gõ, không còn bị đổi thành "day of", "sale of" và "a mes".

### Sửa lỗi

- Trong Terminal, iTerm2 và các trình soạn mã, các lệnh như chown, awk và ps -ef nay giữ nguyên như bạn gõ, không còn bị đổi thành chữ tiếng Việt (chơn, ăk, è); trong câu tiếng Việt, chúng vẫn được gõ thành tiếng Việt.
- Khi một ứng dụng tự chuyển sang ô nhập khác, từ đầu tiên bạn gõ ở đó ít bị mất dấu hay sai dấu hơn ("tieengs" thay vì "tiếng").
- KeyVi nay tiếp tục theo dõi một ứng dụng đã từ chối thông báo chuyển ô nhập trong vài giây đầu sau khi mở, nên các lần chuyển ô trong ứng dụng đó không còn bị bỏ sót cho tới khi bạn chuyển sang ứng dụng khác.
- Trong các ứng dụng phản hồi chậm, từ bạn gõ ít bị tách đôi hay mất dấu hơn, chẳng hạn sau khi ngừng gõ một lúc hoặc ngay sau khi một phím tắt như Command+S hay Command+K mở hộp thoại lưu hay khung tìm kiếm ("nguyeẽn" thay vì "nguyễn", "đuơngf" thay vì "đường").

## [1.0.1-beta.2] - 2026-11-19

### Sửa lỗi

- Khi một ứng dụng tự chuyển sang ô nhập khác, từ đầu tiên bạn gõ ở đó ít bị mất dấu hay sai dấu hơn ("tieengs" thay vì "tiếng").
- KeyVi nay tiếp tục theo dõi một ứng dụng đã từ chối thông báo chuyển ô nhập trong vài giây đầu sau khi mở, nên các lần chuyển ô trong ứng dụng đó không còn bị bỏ sót cho tới khi bạn chuyển sang ứng dụng khác.
- Trong các ứng dụng phản hồi chậm, từ bạn gõ ít bị tách đôi hay mất dấu hơn, chẳng hạn sau khi ngừng gõ một lúc hoặc ngay sau khi một phím tắt như Command+S hay Command+K mở hộp thoại lưu hay khung tìm kiếm ("nguyeẽn" thay vì "nguyễn", "đuơngf" thay vì "đường").

## [1.0.1-beta.1] - 2026-11-18

### Thay đổi

- Khi phím cuối cùng của một từ là phím xóa dấu (z trong Telex, 0 trong VNI), chữ không dấu bạn đang thấy được giữ nguyên khi kết thúc từ, ví dụ "duong", thay vì trở lại các phím đã gõ.
- Các cụm tiếng Anh "day off", "sale off" và "a mess" nay giữ đúng từ bạn gõ, không còn bị đổi thành "day of", "sale of" và "a mes".

### Sửa lỗi

- Trong Terminal, iTerm2 và các trình soạn mã, các lệnh như chown, awk và ps -ef nay giữ nguyên như bạn gõ, không còn bị đổi thành chữ tiếng Việt (chơn, ăk, è); trong câu tiếng Việt, chúng vẫn được gõ thành tiếng Việt.

## [1.0.0] - 2026-11-18

- Bản phát hành công khai đầu tiên của KeyVi: gõ tiếng Việt (Telex hoặc VNI) và tiếng Anh trong cùng một câu mà không cần chuyển chế độ. Từ tiếng Anh như "file" hay "server" giữ đúng như bạn gõ, dù từ kết thúc bằng phím nào, còn những từ có thể là cả hai, như as hay á, được chọn theo các từ xung quanh.
- Nhấn Escape ngay sau một từ để lấy lại đúng các phím bạn đã gõ; nhấn thêm lần nữa thì Escape hoạt động như bình thường. KeyVi không dùng Escape trong cửa sổ dòng lệnh, trình soạn mã, trò chơi, ứng dụng điều khiển máy tính từ xa và các trình khởi chạy như Spotlight, Raycast và Alfred.
- KeyVi học từ những lần bạn sửa từ trong từng ứng dụng: một từ bạn sửa giống nhau hai lần trong một ứng dụng sẽ được gõ như vậy trong ứng dụng đó từ lần sau. Cài đặt > Kiểu gõ liệt kê các từ đã học kèm tên ứng dụng để bạn xem lại, cho một từ áp dụng trong mọi ứng dụng hoặc xóa từ đó.
- Mỗi ứng dụng nhớ chế độ tiếng Việt hay tiếng Anh riêng và có thể có quy tắc riêng. Viết tắt giúp bạn gõ nhanh những đoạn chữ dài, và hai danh sách từ "Giữ nguyên như đã gõ" và "Giữ là tiếng Việt" quyết định cách những từ bạn thêm vào đó hiện ra.
- Có sẵn cài đặt cho các ứng dụng thông dụng, trong đó có Safari, Google Chrome, Slack, Zalo, Microsoft Office, Spotlight, Terminal, iTerm2 và Visual Studio Code. Những gì bạn gõ không bao giờ rời khỏi máy Mac: kết nối mạng tự động duy nhất là kiểm tra cập nhật.
