# Nghiên cứu sự kiện tại Việt Nam: thông báo cổ tức tiền mặt trên HOSE

English version: [Vietnam event study: cash dividend announcements on
HOSE](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam-dividends.md).

**Tóm tắt.** Giá cổ phiếu ở Việt Nam có phản ứng với thông tin về cổ tức
tiền mặt hay không? Theo cách làm của Aharony và Swary (1980), bài viết
so sánh mỗi khoản cổ tức tiền mặt được công bố trên Sở Giao dịch Chứng
khoán Thành phố Hồ Chí Minh (HOSE) từ tháng 1/2019 đến tháng 4/2025 với
khoản cổ tức cùng loại trước đó của doanh nghiệp, phân loại thành tăng,
giữ nguyên hoặc giảm, rồi đo lợi suất bất thường quanh ngày công bố cho
một mẫu ngẫu nhiên gồm 100 doanh nghiệp. Dữ liệu thông báo và báo cáo
tài chính năm lấy từ [DataCore](https://datacore.vn), giá cổ phiếu lấy
từ Yahoo Finance, và một script duy nhất tái tạo toàn bộ dữ liệu. Trong
ngày thông báo và phiên kế tiếp, 152 thông báo tăng cổ tức có lợi suất
bất thường tích lũy 0.72% (p = 0.006), 148 thông báo giảm cổ tức có
0.31% (không có ý nghĩa thống kê), và chênh lệch giữa hai nhóm cũng
không có ý nghĩa thống kê. Phần lớn chênh lệch xuất hiện trước ngày
thông báo: trong năm phiên trước đó, nhóm tăng đạt 1.41% còn nhóm giảm
chỉ 0.12%, chênh lệch 1.29% (p = 0.014). Phản ứng vào ngày thông báo đến
từ cổ tức tạm ứng, do Hội đồng quản trị quyết định, chứ không đến từ cổ
tức đợt cuối, vốn đã được Đại hội đồng cổ đông thông qua từ trước. Bài
viết cũng xử lý những đặc thù của thị trường Việt Nam: không có chuỗi
VN-Index theo ngày miễn phí, biên độ dao động giá, giao dịch mỏng, cổ
tức bằng cổ phiếu công bố cùng lúc với cổ tức tiền mặt, và khoảng cách
giữa ngày thông báo với ngày giao dịch không hưởng quyền.

Quy ước về số: bài viết dùng dấu chấm cho phần thập phân và dấu phẩy để
ngăn cách hàng nghìn, giống như kết quả R in ra (ví dụ 0.72% và 1,275).

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
pct <- function(x, digits = 2) paste0(formatC(100 * x, format = "f", digits = digits), "%")
fmt_p <- function(p) if (p < 0.001) "p < 0.001" else sprintf("p = %.3f", p)
```

## 1. Câu hỏi nghiên cứu

Nhà quản lý biết nhiều hơn nhà đầu tư về lợi nhuận tương lai, và cắt
giảm cổ tức thì tốn kém, nên một thay đổi cổ tức có thể cho thị trường
biết kỳ vọng của nhà quản lý. Aharony và Swary (1980) kiểm định điều này
với cổ tức quý của các công ty Mỹ. Hai tác giả chỉ giữ lại những thông
báo cách ngày công bố lợi nhuận của doanh nghiệp ít nhất 11 phiên giao
dịch, để hai loại thông tin không lẫn vào nhau, và thấy rằng thay đổi cổ
tức mang thông tin vượt ra ngoài lợi nhuận: giá tăng khi cổ tức tăng và
giảm khi cổ tức giảm.

Việt Nam là một phép thử thứ hai đáng chú ý. Cổ tức được trả bằng tiền,
bằng cổ phiếu hoặc cả hai, và được công bố theo số đồng trên mỗi cổ
phiếu (thường là tỷ lệ phần trăm trên mệnh giá 10 nghìn đồng). Nhiều
doanh nghiệp tạm ứng cổ tức một hoặc nhiều đợt theo quyết định của Hội
đồng quản trị (HĐQT), rồi chi trả đợt cuối theo nghị quyết của Đại hội
đồng cổ đông (ĐHĐCĐ) thường niên. Biên độ dao động giá hằng ngày chặn
bớt những phản ứng lớn, và một số cổ phiếu giao dịch mỏng.

## 2. Dữ liệu

### 2.1 Tái tạo dữ liệu

Script `data-raw/case_vn_dividends.R` lấy thông báo cổ tức, thông báo
phát hành cổ phiếu và báo cáo tài chính năm từ cổng gateway của
DataCore, cũng là điểm truy cập mà máy chủ MCP của chính DataCore sử
dụng. Bạn cần một khóa truy cập gateway (`dck_...`, tạo theo hướng dẫn
trong [README của
datacore-a2a-mcp](https://github.com/DataCore-VietNam/datacore-a2a-mcp)),
lưu trong `~/.Renviron` để khóa không bao giờ xuất hiện trong mã nguồn:

``` r

# Add DATACORE_API_KEY=dck_... to ~/.Renviron, then restart R
usethis::edit_r_environ()
```

DataCore cho phép mỗi tài khoản một nghìn yêu cầu trong 30 ngày bất kỳ.
Phần thông báo chỉ tốn hai yêu cầu, nhưng bảng giá và bảng báo cáo tài
chính chỉ trả tối đa 10 dòng cho mỗi yêu cầu, nên không thể lấy giá theo
ngày, còn báo cáo tài chính của mọi doanh nghiệp niêm yết sẽ vượt quá
toàn bộ hạn mức. Vì vậy script lấy giá theo ngày từ Yahoo Finance, chọn
ngẫu nhiên một mẫu doanh nghiệp và chỉ hỏi DataCore báo cáo tài chính
của các doanh nghiệp đó, mỗi doanh nghiệp một yêu cầu. Mọi câu trả lời
đều được lưu đệm (cache), nên chạy lại không tốn thêm yêu cầu nào. Lần
chạy đầu tiên dùng khoảng 110 yêu cầu.

Cột `Close` của Yahoo đã được điều chỉnh theo các lần chia tách và cổ
tức bằng cổ phiếu, còn giá đóng cửa điều chỉnh (adjusted close) điều
chỉnh thêm cả cổ tức tiền mặt. Script tính lợi suất từ giá đóng cửa điều
chỉnh, và khôi phục giá thực sự giao dịch, dùng cho tỷ suất cổ tức và
giá trị vốn hóa, bằng cách đảo ngược các lần chia tách mà Yahoo ghi
nhận. Yahoo không có VN-Index, nên lợi suất thị trường được xây dựng từ
chính các cổ phiếu trong mẫu bằng
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md).
Phần cốt lõi của bước lấy giá:

``` r

# get() reads each ticker's cached Yahoo prices on HOSE trading days
src <- es_source_yahoo(exchange = "XSTC", market = "E1VFVN30.VN", get = get)
rets <- src$fetch(events = div[c("firm", "event_date")])$returns
market <- es_market_return(rets, weights = "equal")
```

Nguồn dữ liệu này đòi hỏi một mã chỉ số. Mã `^VNINDEX.VN` của Yahoo
không trả về dữ liệu lịch sử, nên hồ sơ sàn HOSE không ghi mã chỉ số
Yahoo nào, còn chuỗi giá của quỹ ETF VN30 (`E1VFVN30.VN`) thiếu gần hết
năm 2023 và 2024, nên script truyền mã ETF vào nhưng không dùng đến.
Chạy script từ thư mục gốc của package bằng lệnh
`Rscript data-raw/case_vn_dividends.R`. Script ghi ra tệp mà bài viết
này đọc:

``` r

vn <- readRDS("data/vn_dividends.rds")
vn$meta[c("source", "from", "to", "firms", "eligible", "not_listed")]
#> $source
#>          events        accounts          prices              fx 
#>      "DataCore"      "DataCore" "Yahoo Finance"      "DataCore" 
#> 
#> $from
#> [1] "2019-01-01"
#> 
#> $to
#> [1] "2025-04-28"
#> 
#> $firms
#> [1] 100
#> 
#> $eligible
#> [1] 222
#> 
#> $not_listed
#> [1] "BBC" "SVI" "TCD" "VAF" "VNE"
vn$events[1:3, c("firm", "event_date", "ex_date", "kind", "amount", "prev_amount", "news")]
#> # A tibble: 3 × 7
#>   firm  event_date ex_date    kind    amount prev_amount news    
#>   <chr> <date>     <date>     <chr>    <dbl>       <dbl> <fct>   
#> 1 VDS   2019-01-04 2019-01-16 Interim    500          NA NA      
#> 2 THG   2019-01-14 2019-01-21 Interim    800        1200 Decrease
#> 3 VCA   2019-01-23 2019-01-29 Interim   1000          NA NA
```

### 2.2 Mẫu nghiên cứu

Sự kiện là các thông báo cổ tức tiền mặt (mã sự kiện `DIV`) của cổ phiếu
trên HOSE trong dữ liệu DataCore từ năm 2019, ghi theo ngày thông báo
được công bố. Mỗi khoản chi trả được so sánh với khoản chi trả cùng loại
(tạm ứng hoặc đợt cuối) trước đó của doanh nghiệp, nếu khoản này được
công bố trong vòng 18 tháng: cao hơn là tăng, bằng là giữ nguyên, thấp
hơn là giảm. So sánh cùng loại là cần thiết vì cổ tức tạm ứng thường nhỏ
hơn cổ tức đợt cuối. Những khoản không có khoản trước để so sánh, chủ
yếu là lần chi trả đầu tiên hoặc lần chi trả trở lại sau một thời gian
gián đoạn, bị loại khỏi mẫu.

Các thông báo của DataCore bao phủ 222 doanh nghiệp trên HOSE đã công bố
cổ tức tiền mặt trong ít nhất một năm từ 2018 đến 2023, và do đó có thể
tăng cổ tức vào năm kế tiếp. Mẫu nghiên cứu gồm 100 doanh nghiệp chọn
ngẫu nhiên trong số đó (hạt giống ngẫu nhiên 1): script xếp các doanh
nghiệp theo thứ tự ngẫu nhiên và lấy 100 doanh nghiệp đầu tiên có dữ
liệu trên Yahoo, bỏ qua 5 doanh nghiệp không có. Chọn ngẫu nhiên giữ cho
mẫu đại diện cho các doanh nghiệp mà Yahoo còn lưu giữ, và chỉ làm giảm
độ chính xác. Những doanh nghiệp đã rời sàn phần lớn không còn trên
Yahoo, nên mẫu nghiêng về các doanh nghiệp còn tồn tại (thiên lệch sống
sót). Chọn từ toàn bộ doanh nghiệp từng trả cổ tức, chứ không chỉ những
doanh nghiệp có thông báo được phân loại, cũng giữ lại các doanh nghiệp
đã ngừng trả cổ tức, điều mà Mục 10 cần đến.

``` r

ev <- vn$events[!is.na(vn$events$news) & !is.na(vn$events$close), ]
table(year = format(ev$event_date, "%Y"), ev$news)
#>       
#> year   Increase No change Decrease
#>   2019       26        16       32
#>   2020       31        24       20
#>   2021       20        18       27
#>   2022       26        20       20
#>   2023       30        19       23
#>   2024       22        22       25
#>   2025        2         5        6
cal <- sort(vn$market$date)
to_ex <- findInterval(ev$ex_date, cal) - findInterval(ev$event_date, cal)
```

Mẫu có 434 thông báo được phân loại của 86 doanh nghiệp, trên tổng số
563 thông báo cổ tức tiền mặt. Ngày giao dịch không hưởng quyền đến sau
ngày thông báo với trung vị là 7 phiên, và 72% số ngày giao dịch không
hưởng quyền rơi vào hơn năm phiên sau ngày thông báo. Vì sát ngày giao
dịch không hưởng quyền như vậy, thông báo nhiều khả năng là thông báo
ngày đăng ký cuối cùng, được đưa ra sau nghị quyết HĐQT hoặc nghị quyết
ĐHĐCĐ quyết định mức cổ tức. Trung vị tỷ suất cổ tức, tính trên giá đóng
cửa gần nhất trước ngày thông báo, là 3.50%.

### 2.3 Sàn giao dịch, lịch giao dịch và danh mục thị trường

``` r

es_exchange("HOSE")
#> <es_exchange> XSTC (HOSE): Ho Chi Minh City Stock Exchange
#>   VN, VND, Asia/Ho_Chi_Minh, 09:15-14:45 local
#>   Settlement T+2; price limit 7%
#>   Index: VN-Index (symbols VNINDEX, VN30)
#>   Yahoo: suffix ".VN"
```

HOSE mở cửa bằng phiên khớp lệnh định kỳ từ 9:00, khớp lệnh liên tục từ
9:15 đến 11:30 và từ 13:00 đến 14:30, rồi đóng cửa bằng phiên khớp lệnh
định kỳ lúc 14:45, theo giờ Thành phố Hồ Chí Minh. Giao dịch được thanh
toán sau hai ngày (T+2), và biên độ dao động giá hằng ngày là 7% kể từ
năm 2013. Thời gian sự kiện được đếm theo phiên giao dịch, nên lịch giao
dịch rất quan trọng. Yahoo lấp các ngày nghỉ lễ bằng những dòng có khối
lượng bằng không và giá bằng giá đóng cửa trước đó, đồng thời thiếu một
số phiên, phần lớn trong năm 2021. Script chỉ giữ những ngày có ít nhất
một nửa số cổ phiếu trong mẫu được giao dịch, nên ngày nghỉ bị loại bỏ,
và lợi suất sau một phiên bị thiếu trải dài qua cả hai phiên.
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
không phát hiện giao dịch vào cuối tuần, không có chuỗi lợi suất thị
trường bằng không, và không có khoảng trống nào dài hơn 20 ngày:

``` r

es_check_calendar(vn$market$date, vn$market$market)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
table(format(vn$market$date, "%Y"))
#> 
#> 2018 2019 2020 2021 2022 2023 2024 2025 
#>  242  234  243  225  246  247  247  245
```

Lợi suất thị trường là lợi suất trung bình với trọng số bằng nhau của
100 cổ phiếu trong mẫu mỗi ngày. Danh mục này chứa cả chính doanh nghiệp
có sự kiện với tỷ trọng 1%, làm lợi suất bất thường của doanh nghiệp đó
nhỏ đi khoảng 1%, mức không đáng kể. Mục 4.1 lặp lại kiểm định chính với
danh mục thị trường theo giá trị vốn hóa, giới hạn tỷ trọng mỗi doanh
nghiệp ở 10%, gần với cách xây dựng VN-Index và VN30 hơn.

## 3. Thiết kế nghiên cứu

Lợi suất bình thường được ước lượng bằng mô hình thị trường (MacKinlay
1997) trên cửa sổ ước lượng từ ngày -130 đến ngày -11, tức khoảng nửa
năm giao dịch. Cửa sổ sự kiện kết thúc ở ngày 5, trước ngày giao dịch
không hưởng quyền của 72% số sự kiện (Mục 9). Hai bộ lọc xử lý giao dịch
mỏng: tối đa hai lợi suất bị thiếu trong cửa sổ sự kiện, và tối đa một
nửa số lợi suất trong cửa sổ ước lượng bằng không (cổ phiếu không có
giao dịch thì có lợi suất bằng không hoặc bị thiếu, Lesmond, Ogden và
Trzcinka 1999).

``` r

d <- es_data(vn$returns, ev,
  market_data = vn$market, market = "market",
  estimation_window = c(-130, -11), event_window = c(-10, 5),
  min_estimation = 80, max_missing_event = 2, max_zero_returns = 0.5
)
#> Dropped 21 of 434 events (thin trading: 15; insufficient estimation data: 6). See `$events` for details.
#> 132 kept events overlap another event of the same firm (see `$events$overlap`); 2316 estimation-window returns in another event window were masked.
fit <- es_fit(d, model = "market")
fit
#> <es_fit> Market model, 413 events
#>   Estimation window: (-130,-11); event window: (-10,5)
#>   Median estimation obs: 120; median sigma: 0.0180
#>   AAR(0) = 0.00120 (t = 1.11); CAAR(-10,5) = 0.01873
#>   Dropped events: 21 (see `$events`)
#>   Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()
```

Thông báo thường được công bố sau giờ đóng cửa, nên phản ứng có thể rơi
vào ngày 1, và cửa sổ chính là (0, 1). Biên độ dao động giá có thể dàn
trải một phản ứng lớn qua nhiều phiên, nên bài viết kiểm định thêm cửa
sổ (0, 3). HĐQT có thể công bố quyết định trước ngày thông báo, nên cửa
sổ (-5, -1) kiểm tra thông tin xuất hiện sớm hơn, và cửa sổ (2, 5) kiểm
tra xu hướng tiếp diễn. Các thông báo cổ tức tập trung theo thời gian,
và lợi suất bất thường trong cùng ngày tương quan với nhau, nên ngoài
kiểm định t chéo (cross-sectional) và kiểm định của Boehmer, Musumeci và
Poulsen (1991), bài viết báo cáo thêm điều chỉnh tương quan chéo của
Kolari và Pynnonen (2010) và kiểm định hạng tổng quát (Kolari và
Pynnonen 2011).

Để ước lượng lại với tập sự kiện khác hoặc với danh mục thị trường còn
lại:

``` r

# `index`, not `market`: es_data() reads a bare name that matches a column
# as that column, so `market = market` would always pick the column "market"
est <- function(events, index = "market") {
  d <- es_data(vn$returns, events,
    market_data = vn$market, market = index,
    estimation_window = c(-130, -11), event_window = c(-10, 5),
    min_estimation = 80, max_missing_event = 2, max_zero_returns = 0.5,
    quiet = TRUE
  )
  es_fit(d, model = "market")
}
```

## 4. Kết quả chính

``` r

tests <- c("t", "bmp", "kp", "grank")
by_news <- es_split(fit,
  by = "news", test = tests,
  window = list(c(-5, -1), c(0, 0), c(0, 1), c(0, 3), c(2, 5)),
  compare = c("Increase", "Decrease")
)
es_table(by_news, test = tests)
#>  Group     Window  N   CAAR (%) Median (%) % positive t       BMP t   KP t   
#>  Increase  (-5,-1) 152 1.411    0.820      63.2       3.68*** 4.31*** 4.12***
#>  Increase  (0,0)   152 0.210    0.150      59.9       1.38    1.20    1.15   
#>  Increase  (0,1)   152 0.717    0.236      57.2       2.97*** 2.94*** 2.81***
#>  Increase  (0,3)   152 0.646    0.176      51.3       2.00**  2.27**  2.17** 
#>  Increase  (2,5)   152 0.032    -0.063     48.0       0.10    -0.08   -0.08  
#>  No change (-5,-1) 113 1.118    0.851      66.4       2.79*** 3.28*** 3.18***
#>  No change (0,0)   113 0.043    -0.172     47.8       0.18    -0.03   -0.03  
#>  No change (0,1)   113 0.111    -0.126     46.9       0.32    0.36    0.35   
#>  No change (0,3)   113 0.345    0.246      55.8       0.73    1.01    0.98   
#>  No change (2,5)   113 0.020    0.294      54.9       0.03    0.50    0.48   
#>  Decrease  (-5,-1) 148 0.124    0.255      52.7       0.35    1.39    1.43   
#>  Decrease  (0,0)   148 0.085    -0.123     43.9       0.48    0.26    0.27   
#>  Decrease  (0,1)   148 0.314    -0.124     46.6       1.23    1.36    1.40   
#>  Decrease  (0,3)   148 0.661    0.258      54.7       2.04**  2.13**  2.19** 
#>  Decrease  (2,5)   148 0.251    -0.037     49.3       0.92    1.40    1.44   
#>  GRANK t
#>  4.73***
#>  2.46** 
#>  3.53***
#>  2.39** 
#>  0.33   
#>  4.27***
#>  0.15   
#>  0.15   
#>  1.87*  
#>  2.56** 
#>  1.63   
#>  -0.31  
#>  0.91   
#>  1.76*  
#>  0.93   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
by_news$difference[c("window", "comparison", "difference", "t_p_value", "w_p_value")]
#> # A tibble: 5 × 5
#>   window  comparison          difference t_p_value w_p_value
#>   <chr>   <chr>                    <dbl>     <dbl>     <dbl>
#> 1 (-5,-1) Increase - Decrease   0.0129      0.0140    0.0241
#> 2 (0,0)   Increase - Decrease   0.00125     0.593     0.0602
#> 3 (0,1)   Increase - Decrease   0.00403     0.251     0.168 
#> 4 (0,3)   Increase - Decrease  -0.000151    0.974     0.934 
#> 5 (2,5)   Increase - Decrease  -0.00219     0.599     0.584
```

Trong cửa sổ (0, 1), nhóm tăng cổ tức có lợi suất bất thường tích lũy
(CAR) trung bình là 0.72% (p = 0.006 theo kiểm định Kolari-Pynnonen),
nhóm giữ nguyên 0.11% và nhóm giảm 0.31% (p = 0.163). Giá của nhóm giảm
cổ tức không đi xuống. Chênh lệch giữa nhóm tăng và nhóm giảm là 0.40%
trong (0, 1) (kiểm định t Welch, p = 0.251) và -0.02% trong (0, 3), nên
bản thân thông báo không phân biệt được tin tốt với tin xấu.

Các phiên trước thông báo thì phân biệt được. Trong (-5, -1), nhóm tăng
đạt 1.41%, nhóm giữ nguyên 1.12% và nhóm giảm 0.12%, chênh lệch 1.29% (p
= 0.014). Hình dưới đây cho thấy cả ba nhóm đều tăng dần trong mười
phiên trước thông báo, nhóm giảm tăng ít nhất. Đây là điều có thể dự
đoán nếu thông báo mà DataCore ghi ngày không phải là thông tin đầu tiên
về khoản cổ tức. Nghiên cứu cần thời điểm công bố đầu tiên nên ghi ngày
sự kiện theo nghị quyết HĐQT hoặc ĐHĐCĐ, thông tin mà bảng sự kiện dùng
ở đây không cung cấp.

``` r

autoplot(by_news)
```

**CAAR by news**  

### 4.1 Danh mục thị trường theo giá trị vốn hóa

``` r

by_news_vw <- es_split(est(ev, index = "market_vw"),
  by = "news", test = c("t", "kp"),
  window = list(c(-5, -1), c(0, 1), c(0, 3)), compare = c("Increase", "Decrease")
)
es_table(by_news_vw, test = c("t", "kp"))
#>  Group     Window  N   CAAR (%) Median (%) % positive t       KP t   
#>  Increase  (-5,-1) 152 1.429    1.054      61.2       3.71*** 3.49***
#>  Increase  (0,1)   152 0.708    0.328      60.5       2.91*** 2.29** 
#>  Increase  (0,3)   152 0.669    0.161      52.6       2.06**  1.92*  
#>  No change (-5,-1) 113 0.998    0.887      60.2       2.36**  2.48** 
#>  No change (0,1)   113 0.197    -0.119     46.9       0.56    0.54   
#>  No change (0,3)   113 0.574    0.415      55.8       1.15    1.24   
#>  Decrease  (-5,-1) 148 0.217    0.405      57.4       0.60    1.30   
#>  Decrease  (0,1)   148 0.393    -0.036     48.0       1.51    1.58   
#>  Decrease  (0,3)   148 0.673    0.264      53.4       2.01**  1.97*  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Với danh mục thị trường theo giá trị vốn hóa có giới hạn tỷ trọng, nhóm
tăng đạt 0.71% trong (0, 1) và nhóm giảm 0.39%, chênh lệch 0.32% (p =
0.377), còn chênh lệch trong (-5, -1) là 1.21% (p = 0.023). Với cửa sổ
ngắn như vậy, lựa chọn chỉ số thị trường ít ảnh hưởng đến kết quả.

### 4.2 Mọi kiểm tra cùng lúc

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
chạy lại kết quả chính, tức CAAR trong (0, 1) của nhóm tăng cổ tức theo
mô hình thị trường, kiểm định bằng thống kê Kolari-Pynnonen, dưới mọi
lựa chọn thay thế thông dụng cùng một lúc: các kiểm định, mô hình, cửa
sổ sự kiện và cửa sổ ước lượng khác, bootstrap, ngày giả (placebo), các
chẩn đoán và mức hiệu ứng nhỏ nhất có thể phát hiện. Thông báo tăng và
giảm cổ tức không phản ứng giống nhau, nên bộ kiểm tra chỉ chạy trên
nhóm tăng:

``` r

d_inc <- es_data(vn$returns, ev[ev$news %in% "Increase", ],
  market_data = vn$market, market = "market",
  estimation_window = c(-130, -11), event_window = c(-10, 5),
  min_estimation = 80, max_missing_event = 2, max_zero_returns = 0.5,
  quiet = TRUE
)
rob <- es_robustness(d_inc,
  model = "market", test = "kp", window = c(0, 1),
  n_sims = 100, seed = 1, quiet = TRUE
)
rob
#> <es_robustness> baseline CAAR(0,1) = 0.0071 (market, kp test, p = 0.006), 153 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       7/7        
#>  models     4     4/4       3/4        
#>  windows    4     4/4       3/4        
#>  estimation 9     9/9       9/9        
#>  bootstrap  2     2/2       2/2        
#>  placebo    7     7/7       7/7        
#>   Diagnostics flag `tails`, `thin_trading`. Tests robust to them: `t`, `crude`, `patell`, `cluster`, `bmp`, `kp`, `adj_patell`, `corrado`, `cz_sign`, `sign` (+17 more)
#>   Minimum detectable CAR(0,1): 0.0068 (power 80%, alpha 0.05)
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

Kết quả cơ sở có 153 sự kiện và CAAR 0.71%, so với 152 sự kiện và 0.72%
ở Mục 4. Khi dữ liệu chỉ dựng từ nhóm tăng, các thông báo khác không còn
bị loại khỏi cửa sổ ước lượng của từng sự kiện, nên ước lượng của mô
hình thị trường thay đổi đôi chút và tập sự kiện đạt mức tối thiểu 80
ngày ước lượng cũng thay đổi theo.

Cả 33 đặc tả đều giữ dấu dương, và 31 đặc tả có ý nghĩa thống kê ở mức
5%. Các đặc tả còn lại, gồm 2 đặc tả, cho biết thêm về dữ liệu. Riêng
ngày 0 chỉ đạt 0.20% (p = 0.247): thông báo thường ra sau giờ đóng cửa,
nên phản ứng rơi vào ngày 1. Mô hình trung bình không đổi cho 0.91% (p =
0.101): không có biến thị trường, biến động chung của thị trường nằm lại
trong mọi lợi suất bất thường và lấn át hiệu ứng. Cửa sổ (-5, 5) cho mức
cao nhất, 2.13%, vì nó cộng thêm đà tăng trước thông báo.

Nhóm tăng có 153 thông báo, rơi vào 144 ngày, nên vài thông báo trùng
ngày, và phép thử placebo dời các sự kiện của cùng một ngày sang cùng
một ngày giả. Không mẫu nào trong 100 mẫu placebo cho thống kê
Kolari-Pynnonen lớn bằng mẫu thật (theo phân phối placebo, p = 0.010,
mức nhỏ nhất mà 100 mẫu cho phép). Với chừng ấy ngày, bootstrap hoang dã
(wild bootstrap) phân cụm theo ngày chạy được, và kết quả khớp với
bootstrap-t. Các chẩn đoán phát hiện đuôi dày và giao dịch mỏng, điều dễ
gặp trên HOSE, và mọi kiểm định trong bộ đều nằm trong danh sách các
kiểm định vững trước hai vấn đề này. Mức CAR hai phiên nhỏ nhất có thể
phát hiện là 0.68%, chỉ thấp hơn ước lượng một chút. Một mẫu cỡ này dễ
bỏ sót hiệu ứng nhỏ hơn nhiều so với hiệu ứng tìm thấy ở đây, nên việc
nhóm giảm không có ý nghĩa thống kê chưa cho thấy thông báo giảm cổ tức
không có tác động.

## 5. Biên độ dao động giá

Cổ phiếu đóng cửa ở giá trần hoặc giá sàn là cổ phiếu chưa phản ứng hết
với thông tin.
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
đánh dấu những phiên đó theo biên độ mà HOSE áp dụng vào từng ngày. Bài
viết đánh dấu các sự kiện chạm trần hoặc chạm sàn vào ngày 0 hoặc ngày
1, rồi theo dõi riêng các thông báo tăng và giảm cổ tức có chạm biên độ:

``` r

hits <- es_limit_hits(vn$returns, "HOSE")
hit_key <- with(hits[which(hits$limit_up | hits$limit_down), ], paste(firm, date))
day1 <- cal[match(fit$events$trading_date, cal) + 1]
hit <- paste(fit$events$firm, fit$events$trading_date) %in% hit_key |
  paste(fit$events$firm, day1) %in% hit_key
fit$events$limit <- ifelse(hit, "limit hit", "no limit hit")
ok <- fit$events$status == "ok"
table(fit$events$news[ok], fit$events$limit[ok])
#>            
#>             limit hit no limit hit
#>   Increase          9          143
#>   No change        13          100
#>   Decrease          8          140
# no-change events are left out (NA) to keep the groups to the signed news
fit$events$news_limit <- ifelse(fit$events$news == "No change", NA,
  paste(fit$events$news, fit$events$limit, sep = ", ")
)
by_limit <- es_split(fit,
  by = "news_limit", test = c("t", "kp"),
  window = list(c(0, 0), c(0, 1), c(0, 3))
)
es_table(by_limit, test = c("t", "kp"))
#>  Group                  Window N   CAAR (%) Median (%) % positive t      KP t  
#>  Decrease, limit hit    (0,0)    8 2.309    2.849      75.0       1.44   1.77  
#>  Decrease, limit hit    (0,1)    8 3.342    4.868      87.5       1.30   1.70  
#>  Decrease, limit hit    (0,3)    8 4.766    3.477      75.0       1.31   1.33  
#>  Decrease, no limit hit (0,0)  140 -0.042   -0.130     42.1       -0.26  -0.62 
#>  Decrease, no limit hit (0,1)  140 0.141    -0.143     44.3       0.64   0.72  
#>  Decrease, no limit hit (0,3)  140 0.426    0.192      53.6       1.59   1.76* 
#>  Increase, limit hit    (0,0)    9 2.575    1.553      77.8       2.24*  2.81**
#>  Increase, limit hit    (0,1)    9 5.566    7.659      77.8       2.64** 3.21**
#>  Increase, limit hit    (0,3)    9 5.047    2.832      77.8       1.55   2.05* 
#>  Increase, no limit hit (0,0)  143 0.062    0.112      58.7       0.45   0.44  
#>  Increase, no limit hit (0,1)  143 0.412    0.171      55.9       2.08** 1.86* 
#>  Increase, no limit hit (0,3)  143 0.369    -0.022     49.7       1.38   1.47  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Chỉ 30 trong số 413 sự kiện chạm biên độ. Các thông báo tăng cổ tức có
chạm biên độ đạt 2.57% vào ngày 0 và 5.57% trong (0, 1): biên độ giữ lại
một phần phản ứng sang phiên sau, nên lợi suất ngày 0 đánh giá thấp phản
ứng thực. Các thông báo giảm cổ tức có chạm biên độ cũng tăng giá, 2.31%
vào ngày 0 và 4.77% trong (0, 3), nên phần lớn các lần chạm biên độ này
là chạm trần, do thông tin khác chứ không phải do cổ tức. Các nhóm nhỏ
như vậy cho giá trị trung bình kém chính xác. Không tính các sự kiện
chạm biên độ, nhóm tăng đạt 0.41% trong (0, 1) và nhóm giảm 0.14%.

## 6. Cổ tức tạm ứng và cổ tức đợt cuối

Cổ tức đợt cuối đã được ĐHĐCĐ thông qua trước ngày thông báo, nên mức
chi trả có thể đã được biết từ trước, trong khi cổ tức tạm ứng là quyết
định của HĐQT và có thể đến với thị trường gần ngày thông báo. Bài viết
kết hợp loại cổ tức với loại tin:

``` r

fit$events$kind_news <- paste(fit$events$kind, fit$events$news, sep = ": ")
by_kind <- es_split(fit,
  by = "kind_news", test = c("t", "kp"),
  window = list(c(0, 1), c(0, 3))
)
es_table(by_kind, test = c("t", "kp"))
#>  Group              Window N   CAAR (%) Median (%) % positive t       KP t   
#>  Final: Decrease    (0,1)   44 0.478    -0.017     47.7       0.96    1.41   
#>  Final: Decrease    (0,3)   44 0.738    0.907      59.1       1.41    1.81*  
#>  Final: Increase    (0,1)   47 0.277    -0.114     48.9       0.59    1.09   
#>  Final: Increase    (0,3)   47 0.641    0.472      55.3       0.90    1.13   
#>  Final: No change   (0,1)   55 0.466    0.044      50.9       0.80    1.06   
#>  Final: No change   (0,3)   55 0.789    0.326      54.5       0.98    1.26   
#>  Interim: Decrease  (0,1)  104 0.245    -0.136     46.2       0.83    0.76   
#>  Interim: Decrease  (0,3)  104 0.629    0.070      52.9       1.55    1.51   
#>  Interim: Increase  (0,1)  105 0.915    0.302      61.0       3.27*** 2.69***
#>  Interim: Increase  (0,3)  105 0.648    -0.024     49.5       1.88*   1.91*  
#>  Interim: No change (0,1)   58 -0.225   -0.330     43.1       -0.59   -0.80  
#>  Interim: No change (0,3)   58 -0.076   0.209      56.9       -0.15   0.10   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Phản ứng với thông báo tăng cổ tức đến từ cổ tức tạm ứng: 0.91% trong
(0, 1) (p = 0.008), so với 0.28% (p = 0.282) với cổ tức đợt cuối. Chênh
lệch giữa nhóm tăng và nhóm giảm trong (0, 1) là 0.67% với cổ tức tạm
ứng và -0.20% với cổ tức đợt cuối. Đây đúng là điều mà trình tự thời
gian dự đoán: đến khi ngày đăng ký cuối cùng của cổ tức đợt cuối được
thông báo, ĐHĐCĐ đã công khai mức chi trả.

Đường CAAR của từng nhóm cho biết thêm về thời điểm:

``` r

paths <- do.call(rbind, Map(function(f, g) cbind(group = g, es_aar(f)), by_kind$fits, names(by_kind$fits)))
paths$kind <- factor(
  sub(":.*", "", paths$group),
  levels = c("Interim", "Final"), labels = c("Cổ tức tạm ứng", "Cổ tức đợt cuối")
)
paths$news <- factor(
  sub(".*: ", "", paths$group),
  levels = names(by_news$fits), labels = c("Tăng", "Giữ nguyên", "Giảm")
)
ggplot(paths, aes(event_time, 100 * caar, colour = news, fill = news)) +
  geom_hline(yintercept = 0, colour = "grey50") +
  geom_vline(xintercept = 0, linetype = "dotted", colour = "grey40") +
  geom_ribbon(aes(ymin = 100 * caar_low, ymax = 100 * caar_high), alpha = 0.12, colour = NA) +
  geom_line(linewidth = 0.8) +
  facet_wrap(~kind) +
  labs(
    x = "Phiên giao dịch so với ngày thông báo", y = "CAAR (%)", colour = NULL, fill = NULL,
    title = "CAAR của cổ tức tạm ứng và cổ tức đợt cuối, theo loại tin"
  ) +
  theme(legend.position = "bottom")
```

**CAAR của cổ tức tạm ứng và cổ tức đợt cuối, theo loại tin**  

Thông báo tăng cổ tức của cả hai loại đều có đà tăng giá trước ngày
thông báo, còn thông báo giảm cổ tức tăng ít hơn. Vào ngày thông báo,
chỉ nhóm tăng cổ tức tạm ứng tiếp tục đi lên, với CAAR từ 1.47% ở ngày
-1 lên 2.38% ở ngày 1, trong khi nhóm tăng cổ tức đợt cuối chuyển từ
2.68% sang 2.96%. Mỗi nhóm cổ tức đợt cuối có nhiều nhất 55 sự kiện, nên
dải tin cậy của chúng rộng.

## 7. Độ lớn của thay đổi

Nếu cổ tức là tín hiệu, thay đổi lớn hơn phải làm giá biến động mạnh
hơn. Bài viết hồi quy CAR (0, 1) theo mức thay đổi cổ tức chia cho giá
cổ phiếu, tính theo phần trăm, và kiểm soát tỷ suất cổ tức. Mức thay đổi
được winsorize ở phân vị thứ 1 và thứ 99 vì một số doanh nghiệp thay đổi
cổ tức gấp nhiều lần:

``` r

w <- function(x) pmin(pmax(x, stats::quantile(x, 0.01, na.rm = TRUE)), stats::quantile(x, 0.99, na.rm = TRUE))
fit$events$dchange_pct <- 100 * w(fit$events$dchange)
fit$events$yield_pct <- 100 * w(fit$events$yield)
m1 <- es_cross_section(fit, car ~ dchange_pct, window = c(0, 1))
m2 <- es_cross_section(fit, car ~ dchange_pct + yield_pct, window = c(0, 1))
m3 <- es_cross_section(fit, car ~ dchange_pct + yield_pct,
  window = c(0, 1), se = "cluster", cluster = "date"
)
es_table(list("(1) OLS" = m1, "(2) OLS" = m2, "(3) Date cluster" = m3),
  stat = "std_error", digits = 4
)
#>  Term        (1) OLS   (2) OLS   (3) Date cluster
#>  (Intercept) 0.0042*** -0.0041   -0.0041         
#>              (0.0016)  (0.0031)  (0.0030)        
#>  dchange_pct 0.0013    0.0003    0.0003          
#>              (0.0008)  (0.0009)  (0.0009)        
#>  yield_pct             0.0021*** 0.0021***       
#>                        (0.0008)  (0.0007)        
#>  N           413       413       413             
#>  R-squared   0.007     0.034     0.034           
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: HC3, cluster. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

Cột (1) và (2) dùng sai số chuẩn HC3, còn cột (3) dùng sai số chuẩn cụm
theo ngày sự kiện (Petersen 2009), vì các thông báo dồn vào cùng những
ngày. Ở cột (3), tăng cổ tức thêm 1% giá cổ phiếu đi kèm CAR hai phiên
cao hơn 0.03% (p = 0.738), nên độ lớn của thay đổi không bổ sung thông
tin gì. Tỷ suất cổ tức thì có: mỗi điểm phần trăm tỷ suất cổ tức đi kèm
CAR cao hơn 0.21% (p = 0.004). Khi ngày giao dịch không hưởng quyền chỉ
còn khoảng một tuần, kết quả này phù hợp với việc nhà đầu tư mua vào
trước một khoản cổ tức lớn, ít nhất là ngang với mức phù hợp với giả
thuyết tín hiệu.

CAR của từng sự kiện theo tỷ suất cổ tức, cùng đường hồi quy OLS của CAR
theo riêng tỷ suất cổ tức, cho thấy hệ số góc đó thoải đến mức nào so
với độ phân tán của CAR, vốn trải từ -11% đến 14%:

``` r

ggplot(cs, aes(yield_pct, 100 * car)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_point(aes(colour = news), alpha = 0.6) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "black", linewidth = 0.8) +
  labs(
    x = "Tỷ suất cổ tức theo giá đóng cửa gần nhất trước thông báo (%, đã winsorize)",
    y = "CAR (0, 1) (%)", colour = NULL,
    title = "CAR hai phiên theo tỷ suất cổ tức"
  ) +
  theme(legend.position = "bottom")
```

**CAR hai phiên theo tỷ suất cổ tức**  

## 8. Cổ tức bằng cổ phiếu công bố cùng lúc

Doanh nghiệp Việt Nam có thể công bố cổ tức tiền mặt và cổ tức bằng cổ
phiếu trong cùng một ngày. Cổ tức bằng cổ phiếu tự nó đã là một thông
tin, và còn làm thay đổi số lượng cổ phiếu, nên sau đó một mức cổ tức
tiền mặt trên mỗi cổ phiếu không đổi đồng nghĩa với tổng số tiền chi trả
lớn hơn. Trong mẫu, 25 thông báo được đưa ra trong vòng ba ngày quanh
một đợt cổ tức bằng cổ phiếu, và 23 thông báo khác có một đợt cổ tức
bằng cổ phiếu xen giữa kể từ lần chi trả trước. Loại bỏ cả hai nhóm:

``` r

clean <- ev[!(ev$stock_same | ev$stock_between), ]
by_news_clean <- es_split(est(clean),
  by = "news", test = c("t", "kp"),
  window = list(c(0, 1), c(0, 3)), compare = c("Increase", "Decrease")
)
es_table(by_news_clean, test = c("t", "kp"))
#>  Group     Window N   CAAR (%) Median (%) % positive t       KP t   
#>  Increase  (0,1)  142 0.796    0.258      59.2       3.15*** 3.04***
#>  Increase  (0,3)  142 0.699    0.176      52.1       2.05**  2.25** 
#>  No change (0,1)   93 0.153    -0.476     43.0       0.42    0.27   
#>  No change (0,3)   93 0.413    0.326      54.8       0.81    0.93   
#>  Decrease  (0,1)  132 0.252    -0.103     47.0       0.96    1.15   
#>  Decrease  (0,3)  132 0.726    0.321      56.1       2.16**  2.25** 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Khi loại các thông báo này, chênh lệch giữa nhóm tăng và nhóm giảm trong
(0, 1) là 0.54% (p = 0.135), so với 0.40% trên toàn mẫu.

## 9. Ngày thông báo và ngày giao dịch không hưởng quyền

Thông báo mới là thông tin. Ngày giao dịch không hưởng quyền là ngày cổ
phiếu không còn mang quyền nhận cổ tức, và giá phải giảm khoảng bằng mức
cổ tức vào ngày đó. Mức giảm này có hiện ra thành lợi suất âm hay không
phụ thuộc vào cách điều chỉnh giá: lợi suất tính từ giá đã điều chỉnh cổ
tức tiền mặt là lợi suất tổng và không có mức giảm đó. Hồi quy lợi suất
bất thường vào ngày giao dịch không hưởng quyền của từng sự kiện theo tỷ
suất cổ tức, không có hệ số chặn, giúp phân biệt hai trường hợp: hệ số
góc gần -1 nghĩa là toàn bộ mức giảm nằm trong lợi suất, hệ số góc gần 0
nghĩa là không có phần nào.

``` r

ex <- ev[!is.na(ev$ex_date), ]
ex$event_date <- ex$ex_date
fit_ex <- est(ex)
ex_tests <- es_test(fit_ex, test = c("t", "kp"), window = list(c(-1, -1), c(0, 0), c(1, 1)))
ex_tests[c("test", "window", "n", "estimate", "statistic", "p_value")]
#> # A tibble: 6 × 6
#>   test  window      n  estimate statistic  p_value
#>   <chr> <chr>   <int>     <dbl>     <dbl>    <dbl>
#> 1 t     (-1,-1)   412  0.000198     0.198 0.844   
#> 2 kp    (-1,-1)   412  0.000198     0.836 0.404   
#> 3 t     (0,0)     412  0.00460      3.37  0.000814
#> 4 kp    (0,0)     412  0.00460      2.78  0.00567 
#> 5 t     (1,1)     412 -0.00298     -2.52  0.0122  
#> 6 kp    (1,1)     412 -0.00298     -1.99  0.0471
m_ex <- es_cross_section(fit_ex, car ~ 0 + yield, window = c(0, 0))
tidy(m_ex, conf.int = TRUE)
#> # A tibble: 1 × 8
#>   term  estimate std.error statistic    df p.value conf.low conf.high
#>   <chr>    <dbl>     <dbl>     <dbl> <int>   <dbl>    <dbl>     <dbl>
#> 1 yield   0.0133    0.0327     0.405   411   0.685  -0.0510    0.0775
```

Nếu lợi suất còn chứa mức giảm giá, mỗi sự kiện sẽ nằm gần đường nét đứt
có hệ số góc -1 dưới đây:

``` r

ex_car <- es_car(fit_ex, window = c(0, 0))
ex_car <- ex_car[!is.na(ex_car$yield), ]
ggplot(ex_car, aes(100 * yield, 100 * car)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_abline(slope = -1, intercept = 0, linetype = "dashed", colour = "grey50") +
  geom_point(colour = "#4C72B0", alpha = 0.5) +
  geom_abline(slope = b_ex$estimate, intercept = 0, linewidth = 0.8) +
  labs(
    x = "Tỷ suất cổ tức (%)", y = "Lợi suất bất thường vào ngày\ngiao dịch không hưởng quyền (%)",
    title = "Lợi suất bất thường ngày giao dịch không hưởng quyền",
    subtitle = "Đường liền: hệ số góc ước lượng qua gốc tọa độ.
Đường nét đứt: hệ số góc -1, tức giá giảm đủ mức cổ tức"
  )
```

**Lợi suất bất thường ngày giao dịch không hưởng quyền**  
Đường liền: hệ số góc ước lượng qua gốc tọa độ. Đường nét đứt: hệ số góc
-1, tức giá giảm đủ mức cổ tức

Hệ số góc là 0.01 (khoảng tin cậy 95% từ -0.05 đến 0.08). Giá đóng cửa
điều chỉnh của Yahoo đã loại bỏ cổ tức tiền mặt: đây là lợi suất tổng,
đúng như điều một nghiên cứu về ngày thông báo cần. Vào chính ngày giao
dịch không hưởng quyền, lợi suất tổng bất thường là 0.46% (p = 0.006),
và -0.30% vào phiên kế tiếp (p = 0.047): trung bình giá giảm ít hơn mức
cổ tức một chút, và một phần chênh lệch đảo chiều vào phiên sau. Các cửa
sổ quanh ngày thông báo ở trên kết thúc ở ngày 5 nên không chứa ngày
giao dịch không hưởng quyền của 72% số sự kiện, còn các cửa sổ dài hơn
thì chứa.

## 10. Doanh nghiệp tự chọn tăng cổ tức

Doanh nghiệp tăng cổ tức vì nhà quản lý chọn làm vậy, thường dựa trên
thông tin mà thị trường chưa có, và giá phản ứng với điều mà lựa chọn đó
tiết lộ. Prabhala (1997) chỉ ra rằng CAR trung bình ở Mục 4 vẫn hợp lệ:
chúng đo phần lợi mà các doanh nghiệp đã chọn tăng cổ tức nhận được. Còn
hồi quy CAR theo đặc điểm doanh nghiệp, như ở Mục 7, thì không. Khi một
đặc điểm đồng thời ảnh hưởng đến quyết định, hồi quy bỏ sót tỷ số Mills
nghịch đảo của quyết định đó, vốn biến động cùng với đặc điểm này
(Heckman 1979). [Mục 11.6 của hướng dẫn đầy
đủ](https://mikenguyen13.github.io/eventstudyfin/articles/complete-guide.html#selection)
(tiếng Anh) minh họa độ chệch này trên dữ liệu mô phỏng. Ở đây bài viết
ước lượng cùng mô hình với dữ liệu HOSE.

### 10.1 Những năm doanh nghiệp có thể tăng cổ tức

Mô hình lựa chọn mẫu cần những năm-doanh nghiệp mà doanh nghiệp có thể
tăng cổ tức nhưng không tăng. Một doanh nghiệp trên HOSE có thể tăng cổ
tức vào năm t nếu đã công bố cổ tức tiền mặt vào năm t - 1, và được xem
là đã tăng nếu có một thông báo trong năm t được phân loại là tăng (Mục
2.2). Script dữ liệu xây dựng bảng này từ các thông báo của doanh nghiệp
trong mẫu cho các năm 2019 đến 2024 (thông báo chỉ có đến tháng 4/2025,
nên năm 2025 chưa đầy đủ), rồi ghép thêm báo cáo tài chính năm của
DataCore tại cuối năm tài chính t - 1, năm có lợi nhuận được dùng để chi
trả cổ tức đợt cuối công bố trong năm t. Vì mẫu gồm các doanh nghiệp
chọn ngẫu nhiên, tỷ lệ giữa năm-doanh nghiệp có và không tăng cổ tức
được giữ nguyên. Bài viết loại các doanh nghiệp tài chính (ngành ICB
30), vì việc chi trả của nhóm này chịu sự giám sát của cơ quan quản lý.

Các đặc điểm gồm dòng tiền tự do (dòng tiền từ hoạt động kinh doanh trừ
chi đầu tư tài sản cố định) và lợi nhuận ròng, cả hai tính theo phần
trăm tổng tài sản và được winsorize như ở Mục 7, cùng logarit tổng tài
sản tính bằng nghìn tỷ đồng. Cả ba đều được công bố trước ngày thông báo
và có thể ảnh hưởng đến cả quyết định tăng cổ tức lẫn cách thị trường
diễn giải quyết định đó. Cả hai phương trình đều có hiệu ứng cố định
theo năm, vì chính sách chi trả biến động theo nền kinh tế trong giai
đoạn nghiên cứu. Mỗi năm-doanh nghiệp nhận CAR (0, 1) của lần tăng cổ
tức đầu tiên đo được.
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
giữ lại mọi cột của bảng sự kiện, kể cả mã năm-doanh nghiệp `id`, nên
CAR được ghép vào bảng bằng
[`match()`](https://rdrr.io/r/base/match.html):

``` r

p <- vn$panel[vn$panel$financial %in% FALSE, ]
p$fcf <- 100 * w(p$fcf)
p$roa <- 100 * w(p$roa)
p$size <- log(p$assets / 1e12)
# Legal room for a dividend, as a fraction of par (Section 10.2)
p$room <- pmin(pmax(p$headroom, 0), 0.5)
p <- p[stats::complete.cases(p[c("fcf", "roa", "size", "room")]), ]
cars <- es_car(fit, window = c(0, 1))
inc <- cars[cars$news %in% "Increase", ]
inc <- inc[order(inc$event_id), ] # event ids are firm_date, so each firm's raises in date order
p$event_id <- inc$event_id[match(p$id, inc$id)]
p$car <- inc$car[match(p$id, inc$id)]
dropped <- sum(p$announce & is.na(p$car))
p <- p[!p$announce | !is.na(p$car), ] # raises that failed the screens of Section 3
table(year = p$year, raise = p$announce)
#>       raise
#> year   FALSE TRUE
#>   2019    45   23
#>   2020    41   24
#>   2021    45   17
#>   2022    38   21
#>   2023    32   24
#>   2024    38   18
```

Bảng gồm 366 năm-doanh nghiệp của 88 doanh nghiệp, và 35% trong số đó có
tăng cổ tức. 7 lần tăng cổ tức không đo được CAR đã bị loại khỏi mẫu.

### 10.2 Điều kiện loại trừ

Ước lượng hai bước cần một biến ảnh hưởng đến quyết định tăng cổ tức
nhưng không ảnh hưởng đến phản ứng của thị trường với quyết định đó. Nếu
không có biến như vậy, tỷ số Mills nghịch đảo chỉ được nhận dạng nhờ
dạng phi tuyến của mô hình probit, gần như cộng tuyến với các đặc điểm,
và kết quả ước lượng không nói lên được nhiều (Lennox, Francis và Wang
2012). Luật pháp Việt Nam gợi ý một ứng viên. Công ty cổ phần chỉ được
trả cổ tức cho cổ phần phổ thông từ lợi nhuận sau thuế đã thực hiện, và
chỉ khi đã hoàn thành nghĩa vụ thuế và bù đắp các khoản lỗ trước đó
(Luật Doanh nghiệp 2014, Điều 132, và Luật Doanh nghiệp 2020, Điều 135,
vẫn giữ quy định này). Vì vậy lợi nhuận sau thuế chưa phân phối tại cuối
năm t - 1 là mức trần pháp lý cho cổ tức đợt cuối công bố trong năm t.
Cổ tức tạm ứng trả trong năm t còn có thể lấy từ lợi nhuận của chính năm
đó, nên mức trần này ràng buộc chúng lỏng hơn. Chia cho vốn điều lệ, lợi
nhuận chưa phân phối là mức cổ tức tiền mặt lớn nhất mà sổ sách cho
phép, tính theo tỷ lệ trên mệnh giá, đơn vị mà doanh nghiệp Việt Nam
dùng để công bố cổ tức. Bài viết gọi biến này là `room` (dư địa pháp
lý), đặt bằng không khi lỗ lũy kế vượt lợi nhuận lũy kế, và giới hạn ở
mức một nửa mệnh giá, vì trên mức đó trần hiếm khi ràng buộc.

Vì sao biến này không nên ảnh hưởng đến phản ứng: `room` được in trong
báo cáo tài chính đã kiểm toán trước ngày thông báo, nên thị trường đã
biết. Điều mà việc tăng cổ tức cho nhà đầu tư biết về lợi nhuận tương
lai phụ thuộc vào dòng tiền và khả năng sinh lời của doanh nghiệp, những
biến mà hồi quy đã giữ cố định, chứ không phụ thuộc vào dư địa kế toán
còn lại. Doanh nghiệp đã gần chạm trần thì không thể tăng cổ tức, dù
thông tin của họ là gì.

Lập luận này có một điểm yếu. Lợi nhuận chưa phân phối tích lũy lợi
nhuận quá khứ, nên nó cũng đo mức độ trưởng thành của doanh nghiệp
(DeAngelo, DeAngelo và Stulz 2006), và thị trường phản ứng yếu hơn với
việc tăng cổ tức của các doanh nghiệp đã trưởng thành (Grullon, Michaely
và Swaminathan 2002). Khả năng sinh lời và quy mô trong cả hai phương
trình hấp thụ một phần ảnh hưởng này. Việc giới hạn ở một nửa mệnh giá
loại bỏ những giá trị cao, nơi `room` phản ánh độ trưởng thành nhiều hơn
là quy định pháp lý. Phần còn lại là khoảng giá trị mà luật có thể ngăn
một lần tăng cổ tức.

### 10.3 Kết quả ước lượng

Bước thứ nhất là mô hình probit cho quyết định tăng cổ tức:

``` r

probit <- stats::glm(announce ~ fcf + roa + size + room + factor(year), binomial("probit"), data = p)
round(summary(probit)$coefficients[c("fcf", "roa", "size", "room"), ], 3)
#>      Estimate Std. Error z value Pr(>|z|)
#> fcf    -0.004      0.006  -0.710    0.478
#> roa     0.073      0.015   4.955    0.000
#> size   -0.011      0.057  -0.196    0.845
#> room    0.343      0.562   0.611    0.541
```

Trong mẫu này, dư địa pháp lý không dự báo được việc tăng cổ tức (z =
0.61, p = 0.541). Khả năng sinh lời thì có (z = 4.96): doanh nghiệp có
lãi thì tăng cổ tức, bất kể sổ sách còn bao nhiêu dư địa.

Bước thứ hai so sánh OLS trên nhóm tăng cổ tức, như ở Mục 7 nhưng với
các đặc điểm này, với ước lượng hai bước của Heckman (1979) từ package
sampleSelection (Toomet và Henningsen 2008), một lần loại `room` khỏi
phương trình CAR và một lần không có điều kiện loại trừ nào:

``` r

raisers <- p[p$announce, c("event_id", "fcf", "roa", "size", "year")]
ols_raise <- es_cross_section(fit, car ~ fcf + roa + size + factor(year),
  window = c(0, 1), data = raisers
)
heck_room <- sampleSelection::selection(
  announce ~ fcf + roa + size + room + factor(year), car ~ fcf + roa + size + factor(year),
  data = p, method = "2step"
)
heck_none <- sampleSelection::selection(
  announce ~ fcf + roa + size + factor(year), car ~ fcf + roa + size + factor(year),
  data = p, method = "2step"
)
outcome <- function(h) cbind(coef(h, part = "outcome"), sqrt(diag(vcov(h, part = "outcome"))))
terms <- c("(Intercept)", "fcf", "roa", "size", "invMillsRatio")
b_ols <- as.matrix(ols_raise$coef[c("estimate", "std_error")])
tab <- cbind(
  b_ols[match(terms, ols_raise$coef$term), ],
  outcome(heck_room)[terms, ], outcome(heck_none)[terms, ]
)
dimnames(tab) <- list(terms, c("OLS", "se", "Heckman, room excluded", "se", "Heckman, no exclusion", "se"))
round(tab, 4)
#>                   OLS     se Heckman, room excluded     se
#> (Intercept)    0.0097 0.0054                 0.0118 0.0406
#> fcf           -0.0003 0.0002                -0.0003 0.0003
#> roa           -0.0001 0.0003                -0.0002 0.0012
#> size          -0.0016 0.0026                -0.0016 0.0020
#> invMillsRatio      NA     NA                -0.0014 0.0276
#>               Heckman, no exclusion     se
#> (Intercept)                 -0.0010 0.0454
#> fcf                         -0.0004 0.0003
#> roa                          0.0002 0.0013
#> size                        -0.0015 0.0020
#> invMillsRatio                0.0074 0.0309
```

Lennox, Francis và Wang (2012) đề nghị báo cáo tương quan giữa tỷ số
Mills nghịch đảo và các đặc điểm trong nhóm tăng cổ tức, cùng hệ số
phóng đại phương sai (VIF) của nó:

``` r

imr <- heck_room$invMillsRatio[p$announce]
x_raise <- p[p$announce, c("fcf", "roa", "size")]
round(stats::cor(imr, x_raise), 2)
#>        fcf   roa size
#> [1,] -0.47 -0.94 0.22
vif_imr <- 1 / (1 - summary(stats::lm(imr ~ fcf + roa + size + factor(year), p[p$announce, ]))$r.squared)
round(vif_imr, 1)
#> [1] 18.4
```

Tỷ số Mills nghịch đảo gần như là một hàm của khả năng sinh lời: hệ số
tương quan giữa hai biến trong nhóm tăng cổ tức là -0.94, và VIF là
18.4, vượt ngưỡng thông thường là 10. Với điều kiện loại trừ yếu như
vậy, ước lượng hai bước không tách được hiệu ứng lựa chọn khỏi tác động
của các đặc điểm, và không đáng tin cậy. Hệ số của tỷ số Mills nghịch
đảo là -0.0014 với sai số chuẩn 0.0276 (p = 0.958). Điều mà dữ liệu thực
sự cho biết hẹp hơn. Không hệ số góc OLS nào trong nhóm tăng cổ tức có ý
nghĩa ở mức 5% (nhỏ nhất là p = 0.094), và các hệ số góc hai bước cũng
nhỏ tương tự, nên trong mẫu này phản ứng với việc tăng cổ tức không có
quan hệ với dòng tiền, khả năng sinh lời hay quy mô, dù có hiệu chỉnh
hay không. Sai số chuẩn của ước lượng hai bước coi các năm-doanh nghiệp
là độc lập, trong khi quyết định của một doanh nghiệp qua các năm liên
tiếp thì không. Tham số `method = "ml"` trong
[`sampleSelection::selection()`](https://r-forge.r-project.org/projects/sampleselection/reference/selection.html)
cho ước lượng hợp lý cực đại. Một kiểm định mạnh hơn về mức trần pháp lý
cần nhiều năm-doanh nghiệp ở gần mức trần hơn so với số mà một mẫu 100
doanh nghiệp có được.

## 11. Giá trị tính bằng đồng và bằng đô la

CAR hai phiên 1% có giá trị nhỏ với doanh nghiệp nhỏ và lớn với doanh
nghiệp lớn.
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
chuyển lợi suất bất thường của mỗi sự kiện thành thay đổi tài sản của cổ
đông: lợi suất bất thường mua và nắm giữ (BHAR) trong (0, 1) nhân với
giá trị vốn hóa của doanh nghiệp vào phiên cuối cùng trước ngày thông
báo. Giá trị vốn hóa bằng giá giao dịch của phiên đó nhân với số cổ
phiếu đang lưu hành tại cuối năm tài chính trước, mà với doanh nghiệp
Việt Nam là vốn điều lệ chia cho mệnh giá 10 nghìn đồng. Giá lấy từ
Yahoo, vốn điều lệ lấy từ DataCore.

Người đọc Việt Nam có thể dừng ở đơn vị đồng. Người đọc muốn so sánh với
các nghiên cứu ở Mỹ cần đô la, nhưng DataCore không có tỷ giá theo ngày.
Bảng GDP của DataCore cho GDP của mỗi quốc gia theo nội tệ và theo đô la
Mỹ, và tỷ số giữa hai chuỗi là tỷ giá bình quân năm mà IMF dùng để quy
đổi. Bảng CPI cho mức giá của Mỹ, nên giá trị bằng đô la có thể quy về
mức giá của một năm. Mỗi sự kiện được quy đổi theo tỷ giá và mức giá của
năm xảy ra sự kiện:

``` r

vn$fx
#> # A tibble: 8 × 3
#>   date       currency   rate
#>   <date>     <chr>     <dbl>
#> 1 2018-01-01 VND      23020.
#> 2 2019-01-01 VND      23227.
#> 3 2020-01-01 VND      23229.
#> 4 2021-01-01 VND      22934.
#> 5 2022-01-01 VND      23406.
#> 6 2023-01-01 VND      23834.
#> 7 2024-01-01 VND      25055.
#> 8 2025-01-01 VND      26122.
v_vnd <- es_value(fit,
  window = c(0, 1), mcap = "mcap_vnd", currency = "VND",
  by = "news", cluster = "date", quiet = TRUE
)
v_usd <- es_value(fit,
  window = c(0, 1), mcap = "mcap_vnd", currency = "VND",
  to = "USD", fx = vn$fx, deflator = vn$cpi,
  by = "news", cluster = "date", quiet = TRUE
)
v_vnd
#> <es_value> BHAR(0,1) x market value on day -1, in VND
#>  group     n   total  ci              mean  median top5 ew_ar vw_ar 
#>  All       413 3.29T  [-36.9T, 43.5T] 7.97B 92.1M  37%  0.41% 0.09% 
#>  Decrease  148 6.06T  [-10.6T, 22.7T]   41B -833M  67%  0.31% 0.55% 
#>  Increase  152 9.54T  [-7.05T, 26.1T] 62.7B 1.67B  64%  0.72% 0.63% 
#>  No change 113 -12.3T [-38.7T, 14.1T] -109B -1.59B 65%  0.11% -1.15%
#>   95% t intervals, standard errors clustered by date.
v_usd
#> <es_value> BHAR(0,1) x market value on day -1, in USD at 2025-01-01 prices
#>  group     n   total ci              mean   median top5 ew_ar vw_ar 
#>  All       413  156M [-1.75B, 2.06B]  377K  4.94K  36%  0.41% 0.09% 
#>  Decrease  148  246M [-563M, 1.05B]  1.66M   -37K  68%  0.31% 0.44% 
#>  Increase  152  483M [-309M, 1.28B]  3.18M  89.8K  64%  0.72% 0.67% 
#>  No change 113 -573M [-1.82B,  674M] -5.07M -81.7K 65%  0.11% -1.11%
#>   95% t intervals, standard errors clustered by date.
```

413 trong số 413 sự kiện có giá trị vốn hóa. Trong (0, 1), các thông báo
tăng cổ tức làm tài sản cổ đông tăng 483 triệu USD tính theo giá năm
2025 (khoảng tin cậy 95% từ -309 đến 1,275 triệu USD), và các thông báo
giảm cổ tức làm tăng 246 triệu USD (từ -563 đến 1,054 triệu USD). Cả hai
khoảng tin cậy đều chứa giá trị không. Năm sự kiện lớn nhất chiếm 36%
tổng giá trị gộp, nên một vài doanh nghiệp lớn quyết định các con số
tổng, và sự kiện ở mức trung vị có giá trị khoảng 5 nghìn USD. Quy đổi
chỉ thay đổi đơn vị, không thay đổi kết quả. Lợi suất bất thường theo
trọng số vốn hóa là 0.09% tính bằng đồng và 0.09% tính bằng đô la theo
giá cố định, và hai con số chỉ có thể khác nhau vì các sự kiện ở những
năm khác nhau được quy đổi theo tỷ giá và mức giá khác nhau.

Biểu đồ dưới đây xếp các sự kiện trong mỗi nhóm theo giá trị tuyệt đối
rồi cộng dồn, bắt đầu từ sự kiện lớn nhất. Riêng thông báo tăng cổ tức
lớn nhất đã có giá trị 241 triệu USD, khoảng một nửa tổng của nhóm, và ở
hai nhóm còn lại, riêng sự kiện lớn nhất đã gần bằng tổng:

``` r

autoplot(v_usd) +
  facet_wrap(~ factor(group, levels = names(by_news$fits), labels = c("Tăng", "Giữ nguyên", "Giảm")), scales = "free") +
  labs(
    x = "Sự kiện, xếp từ giá trị tuyệt đối lớn nhất",
    y = sprintf("Giá trị cộng dồn (USD, giá năm %s)", base_year),
    title = "Tài sản cổ đông trong (0, 1), sự kiện lớn nhất trước"
  )
```

**Tài sản cổ đông trong (0, 1), sự kiện lớn nhất trước**  

Hai phép xấp xỉ đi kèm các con số này. Tỷ giá bình quân năm bỏ qua biến
động trong năm, và tỷ giá lệch 2% làm giá trị đô la lệch 2%. Tỷ giá đồng
Việt Nam được điều hành bám theo đô la Mỹ, và tỷ giá bình quân năm chỉ
thay đổi từ 22,934 đến 26,122 đồng mỗi đô la trong giai đoạn 2019 đến
2025, nên sai số vài phần trăm là mức có thể dự kiến. Sai số này nhỏ so
với các khoảng tin cậy ở trên, nên tỷ giá năm đủ dùng cho giá trị tiền
tệ. Nhưng nó không dùng được cho lợi suất:
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)
cần tỷ giá theo ngày, và tỷ giá năm sẽ dồn biến động tỷ giá của cả năm
vào ngày 1 tháng 1. Ngoài ra, số cổ phiếu được lấy tại cuối năm trước,
nên cổ tức bằng cổ phiếu trả sau thời điểm đó không được tính, và giá
trị vốn hóa bị đánh giá thấp tối đa bằng tỷ lệ chia cổ tức bằng cổ
phiếu.

## 12. Tóm tắt và lưu ý cho nghiên cứu của bạn

- Trong (0, 1), nhóm tăng cổ tức đạt 0.72% và nhóm giảm 0.31%, chênh
  lệch 0.40% không có ý nghĩa thống kê (p = 0.251). Trong năm phiên
  trước thông báo, chênh lệch là 1.29% (p = 0.014). Nếu có thể, hãy ghi
  ngày sự kiện theo lần công bố đầu tiên (nghị quyết HĐQT hoặc ĐHĐCĐ),
  hoặc kiểm định các phiên trước thông báo.
- Thông báo làm giá biến động với các đợt tăng cổ tức tạm ứng do HĐQT
  quyết định, nhưng không với cổ tức đợt cuối mà ĐHĐCĐ đã thông qua
  trước đó.
- Biên độ dao động giá có thể làm chậm một phần phản ứng, nên cần kiểm
  định (0, 1) và (0, 3) bên cạnh ngày 0, và báo cáo số sự kiện chạm biên
  độ.
- So sánh cổ tức với lần trước cùng loại, và tách cổ tức tiền mặt khỏi
  cổ tức bằng cổ phiếu công bố cùng lúc, làm thay đổi mẫu và cần được
  báo cáo.
- Kiểm tra cách điều chỉnh giá xử lý cổ tức tiền mặt trước khi nghiên
  cứu ngày giao dịch không hưởng quyền. Giá đóng cửa điều chỉnh của
  Yahoo cho lợi suất tổng.
- CAR trung bình của nhóm tăng cổ tức không cần hiệu chỉnh cho việc tự
  chọn tăng cổ tức, nhưng hồi quy CAR theo đặc điểm doanh nghiệp thì
  cần. Quy định chỉ được trả cổ tức từ lợi nhuận giữ lại là một ứng viên
  cho điều kiện loại trừ, nhưng trong mẫu này nó quá yếu để sử dụng.
- Khi không có VN-Index miễn phí, danh mục thị trường xây dựng từ mẫu
  bằng
  [`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md)
  đủ dùng cho các cửa sổ ngắn. Hãy kiểm tra lịch giao dịch của danh mục
  đó, vì Yahoo lấp ngày nghỉ và thiếu một số phiên.
- Giá trị tiền tệ cần giá trị vốn hóa và, với người đọc ngoài Việt Nam,
  một đồng tiền báo cáo. Bảng GDP và CPI của DataCore cho tỷ giá VND/USD
  bình quân năm và mức giá của Mỹ, đủ cho
  [`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
  nhưng không đủ cho lợi suất quy đổi tiền tệ.

Để cập nhật kết quả, hãy chạy lại `data-raw/case_vn_dividends.R` và dựng
lại bài viết này.

## Tài liệu tham khảo

Aharony, J., and Swary, I. (1980). Quarterly dividend and earnings
announcements and stockholders’ returns: An empirical analysis. *Journal
of Finance*, 35(1), 1-12.
<https://doi.org/10.1111/j.1540-6261.1980.tb03466.x>

Boehmer, E., Musumeci, J., and Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.
<https://doi.org/10.1016/0304-405X(91)90032-F>

DeAngelo, H., DeAngelo, L., and Stulz, R. M. (2006). Dividend policy and
the earned/contributed capital mix: A test of the life-cycle theory.
*Journal of Financial Economics*, 81(2), 227-254.
<https://doi.org/10.1016/j.jfineco.2005.07.005>

Grullon, G., Michaely, R., and Swaminathan, B. (2002). Are dividend
changes a sign of firm maturity? *Journal of Business*, 75(3), 387-424.
<https://doi.org/10.1086/339889>

Heckman, J. J. (1979). Sample selection bias as a specification error.
*Econometrica*, 47(1), 153-161. <https://doi.org/10.2307/1912352>

Kolari, J. W., and Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

Kolari, J. W., and Pynnonen, S. (2011). Nonparametric rank tests for
event studies. *Journal of Empirical Finance*, 18(5), 953-971.
<https://doi.org/10.1016/j.jempfin.2011.08.003>

Lennox, C. S., Francis, J. R., and Wang, Z. (2012). Selection models in
accounting research. *The Accounting Review*, 87(2), 589-616.
<https://doi.org/10.2308/accr-10195>

Lesmond, D. A., Ogden, J. P., and Trzcinka, C. A. (1999). A new estimate
of transaction costs. *Review of Financial Studies*, 12(5), 1113-1141.
<https://doi.org/10.1093/rfs/12.5.1113>

Luật Doanh nghiệp số 68/2014/QH13 (2014). Quốc hội nước Cộng hòa xã hội
chủ nghĩa Việt Nam. Có hiệu lực từ 1/7/2015 đến 31/12/2020. Điều 132.

Luật Doanh nghiệp số 59/2020/QH14 (2020). Quốc hội nước Cộng hòa xã hội
chủ nghĩa Việt Nam. Có hiệu lực từ 1/1/2021. Điều 135.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Petersen, M. A. (2009). Estimating standard errors in finance panel data
sets. *Review of Financial Studies*, 22(1), 435-480.
<https://doi.org/10.1093/rfs/hhn053>

Prabhala, N. R. (1997). Conditional methods in event studies and an
equilibrium justification for standard event-study procedures. *Review
of Financial Studies*, 10(1), 1-38. <https://doi.org/10.1093/rfs/10.1.1>

Toomet, O., and Henningsen, A. (2008). Sample selection models in R:
Package sampleSelection. *Journal of Statistical Software*, 27(7), 1-23.
<https://doi.org/10.18637/jss.v027.i07>
