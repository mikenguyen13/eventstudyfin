# Nghiên cứu sự kiện tại Việt Nam: thông báo cổ tức tiền mặt trên HOSE

English version: [Vietnam event study: cash dividend announcements on
HOSE](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam-dividends.md).

**Tóm tắt.** Giá cổ phiếu ở Việt Nam có phản ứng với thông tin về cổ tức
tiền mặt hay không? Theo cách làm của Aharony và Swary (1980), bài viết
phân loại mỗi khoản cổ tức tiền mặt được công bố trên Sở Giao dịch Chứng
khoán Thành phố Hồ Chí Minh (HOSE) từ tháng 1/2019 đến tháng 2/2025
thành tăng, giữ nguyên hoặc giảm so với đợt chi trả tương ứng của năm
tài chính trước, rồi đo lợi suất bất thường quanh ngày thông báo cho một
mẫu ngẫu nhiên gồm 100 doanh nghiệp. Toàn bộ dữ liệu lấy từ
[DataCore](https://datacore.vn), và một script duy nhất tái tạo toàn bộ
dữ liệu. Kết quả trên 312 thông báo được phân loại không cho thấy hiệu
ứng tín hiệu: trong ngày thông báo và phiên kế tiếp, chênh lệch giữa
nhóm tăng và nhóm giảm là 0.33% (p = 0.57), và không cửa sổ nào phân
biệt được hai nhóm. Thay vào đó, giá phản ứng với độ lớn của khoản cổ
tức. Từ ngày -5 đến ngày 3, mỗi điểm phần trăm tỷ suất cổ tức làm lợi
suất bất thường tăng thêm khoảng 1%, một phần ba số thông báo có tỷ suất
cổ tức cao nhất đạt 6.8%, và đà tăng này đảo chiều sau ngày giao dịch
không hưởng quyền, càng mạnh khi khoản cổ tức càng lớn: đó là áp lực giá
do nhà đầu tư mua vào để nhận cổ tức. Ba kiểm định ủng hộ cách giải
thích này. Hệ số theo tỷ suất cổ tức lớn hơn hệ số của bất kỳ cửa sổ nào
trong 112 cửa sổ chín phiên bình thường của cùng các doanh nghiệp, dốc
hơn ở doanh nghiệp nhỏ, và phần đảo chiều sau ngày giao dịch không hưởng
quyền đi theo khoản cổ tức chứ không theo mức tăng trước đó của chính cổ
phiếu. Bài viết cũng xử lý những đặc thù của thị trường Việt Nam: biên
độ dao động giá hằng ngày, giao dịch mỏng, cổ tức chi trả theo nhiều
đợt, doanh nghiệp chuyển sàn, cổ tức bằng cổ phiếu công bố cùng lúc với
cổ tức tiền mặt, và khoảng cách giữa ngày thông báo với ngày giao dịch
không hưởng quyền.

Quy ước về số: bài viết dùng dấu chấm cho phần thập phân và dấu phẩy để
ngăn cách hàng nghìn, giống như kết quả R in ra (ví dụ 0.33% và 2,100).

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

Script `data-raw/case_vn_dividends.R` lấy mọi dữ liệu đầu vào từ API dữ
liệu của DataCore: thông báo cổ tức và thông báo phát hành cổ phiếu, giá
theo ngày và VN-Index, báo cáo tài chính năm, cùng tỷ giá năm và mức giá
của Mỹ dùng ở Mục 12. Script cần một khóa API dữ liệu, tạo trong mục API
keys trên datacore.vn và lưu trong `~/.Renviron` để khóa không bao giờ
xuất hiện trong mã nguồn:

``` r

# Add DATACORE_DATA_KEY=<key> to ~/.Renviron, then restart R
usethis::edit_r_environ()
```

API dữ liệu trả tối đa 100 dòng cho mỗi yêu cầu, nên giá theo ngày của
một cổ phiếu từ năm 2018 tốn khoảng 19 yêu cầu. Script chọn ngẫu nhiên
một mẫu doanh nghiệp, chỉ hỏi giá và báo cáo tài chính của các doanh
nghiệp đó, và lưu đệm (cache) mọi trang dữ liệu nhận được, nên chạy lại
không tốn thêm yêu cầu nào. Lần chạy đầu tiên dùng khoảng 2,100 yêu cầu.

Cột `close_price` của DataCore là giá thực sự giao dịch, tính bằng nghìn
đồng, còn `adj_ratio` là một hệ số tích lũy giảm một bậc vào mỗi ngày
giao dịch không hưởng quyền. Giá đóng cửa điều chỉnh là
`close_price / adj_ratio`, đã điều chỉnh theo cổ tức tiền mặt, cổ tức
bằng cổ phiếu và các lần chia tách, nên lợi suất tính từ giá này là lợi
suất tổng.
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
đọc hai bảng và
[`es_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md)
trả về lợi suất theo ngày của các cổ phiếu trong mẫu và của VN-Index:

``` r

# px holds the rows of dataset_historical_price for the sample and VNINDEX
prices <- es_prices(es_source_tables(function(table) px, exchange = "HOSE"), indices = TRUE)
```

Chạy script từ thư mục gốc của package bằng lệnh
`Rscript data-raw/case_vn_dividends.R`. Script ghi ra tệp mà bài viết
này đọc:

``` r

vn <- readRDS("data/vn_dividends.rds")
vn$meta[c("source", "market", "from", "to", "prices_to", "firms", "eligible", "no_prices")]
#> $source
#> [1] "DataCore"
#> 
#> $market
#> [1] "VNINDEX"
#> 
#> $from
#> [1] "2019-01-01"
#> 
#> $to
#> [1] "2025-02-25"
#> 
#> $prices_to
#> [1] "2025-05-12"
#> 
#> $firms
#> [1] 100
#> 
#> $eligible
#> [1] 326
#> 
#> $no_prices
#> character(0)
vn$events[1:3, c("firm", "event_date", "ex_date", "kind", "amount", "prev_amount", "news")]
#> # A tibble: 3 × 7
#>   firm  event_date ex_date    kind    amount prev_amount news     
#>   <chr> <date>     <date>     <chr>    <dbl>       <dbl> <fct>    
#> 1 VDS   2019-01-04 2019-01-16 Interim    500          NA NA       
#> 2 HU1   2019-01-09 2019-01-14 Final     1600          NA NA       
#> 3 SSC   2019-01-10 2019-01-22 Interim   2000        2000 No change
```

### 2.2 Mẫu nghiên cứu

Sự kiện là các thông báo cổ tức tiền mặt của DataCore (mã sự kiện `DIV`)
cho cổ phiếu trên HOSE từ năm 2019, ghi theo ngày thông báo được công
bố. Mỗi thông báo nêu đợt chi trả và năm tài chính mà khoản cổ tức đó
thuộc về, như “Pays Interim 2, 2021 cash dividend at VND1000/share” hoặc
“Pay cash dividend 2023 - Year at VND 1500/share”, trong đó “Year” là cổ
tức đợt cuối. Doanh nghiệp Việt Nam chia cổ tức của một năm thành các
đợt với độ lớn tùy ý, nên đợt tạm ứng thứ hai nhỏ hơn đợt thứ nhất không
phải là cắt giảm. Vì vậy mỗi khoản chi trả được so sánh với đợt tương
ứng của năm tài chính trước, tạm ứng đợt 2 năm 2021 với tạm ứng đợt 2
năm 2020 và đợt cuối năm 2021 với đợt cuối năm 2020: cao hơn là tăng,
bằng là giữ nguyên, thấp hơn là giảm. Những khoản không có đợt tương ứng
để so sánh (lần chi trả đầu tiên, lần chi trả trở lại, một đợt mà năm
trước doanh nghiệp không trả) và số ít thông báo nêu cùng lúc hai đợt bị
loại khỏi mẫu. Hai thông báo trong cùng một ngày được xem là một sự
kiện, phân loại theo tổng của chúng so với tổng của các đợt tương ứng.

Các thông báo của DataCore bao phủ 326 doanh nghiệp trên HOSE đã công bố
cổ tức tiền mặt trong ít nhất một năm từ 2018 trở đi, và do đó có thể
tăng cổ tức vào năm kế tiếp. Mẫu nghiên cứu gồm 100 doanh nghiệp chọn
ngẫu nhiên trong số đó (hạt giống ngẫu nhiên 1): script xếp các doanh
nghiệp theo thứ tự ngẫu nhiên và lấy 100 doanh nghiệp đầu tiên có dữ
liệu giá, bỏ qua 0 doanh nghiệp không có. DataCore vẫn lưu giá của các
doanh nghiệp đã rời sàn, nên mẫu không nghiêng về các doanh nghiệp còn
tồn tại. Chọn từ toàn bộ doanh nghiệp từng trả cổ tức, chứ không chỉ
những doanh nghiệp có thông báo được phân loại, cũng giữ lại các doanh
nghiệp đã ngừng trả cổ tức, điều mà Mục 11 cần đến. Dữ liệu giá kết thúc
vào ngày 12/05/2025, nên mẫu chỉ giữ các thông báo có cửa sổ nằm trong
phạm vi dữ liệu giá.

``` r

ev <- vn$events[!is.na(vn$events$news) & !is.na(vn$events$close), ]
table(year = format(ev$event_date, "%Y"), ev$news)
#>       
#> year   Increase No change Decrease
#>   2019       16        16       16
#>   2020       20        26       11
#>   2021       16        26       12
#>   2022       20        26       12
#>   2023       17        17       13
#>   2024       10        20       16
#>   2025        0         1        1
cal <- sort(vn$market$date)
to_ex <- findInterval(ev$ex_date, cal) - findInterval(ev$event_date, cal)
```

Mẫu có 312 thông báo được phân loại của 76 doanh nghiệp, trên tổng số
458 thông báo cổ tức tiền mặt. Ngày giao dịch không hưởng quyền đến sau
ngày thông báo với trung vị là 7 phiên, và 68% số ngày giao dịch không
hưởng quyền rơi vào hơn năm phiên sau ngày thông báo. Vì sát ngày giao
dịch không hưởng quyền như vậy, thông báo nhiều khả năng là thông báo
ngày đăng ký cuối cùng, được đưa ra sau nghị quyết HĐQT hoặc nghị quyết
ĐHĐCĐ quyết định mức cổ tức. Trung vị tỷ suất cổ tức, tính trên giá đóng
cửa gần nhất trước ngày thông báo, là 4.11%.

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
dịch rất quan trọng. Danh mục thị trường là VN-Index, và các ngày giao
dịch của VN-Index tạo thành lịch giao dịch.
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
#>  247  250  252  250  249  249  250   84
```

Lợi suất ngày vượt quá biên độ cho thấy dữ liệu sai, thiếu một lần điều
chỉnh giá, hoặc một ngày cổ phiếu giao dịch ở sàn khác. Bảng sự kiện của
DataCore ghi sàn hiện tại của mỗi doanh nghiệp, nên một doanh nghiệp
chuyển sang HOSE từ UPCoM (biên độ 15%) hoặc HNX (10%) mang theo các
thông báo trước đó như thể đó là thông báo trên HOSE, và trong năm 2021
một số doanh nghiệp trên HOSE chuyển sang HNX trong vài tháng khi HOSE
nâng cấp hệ thống giao dịch. Script đọc các lần chuyển sàn từ thông báo
niêm yết của DataCore và chỉ giữ một thông báo nếu doanh nghiệp giao
dịch trên HOSE từ đầu cửa sổ ước lượng đến một tháng sau ngày giao dịch
không hưởng quyền. Phần còn lại nằm trong biên độ:

``` r

lim <- 0.07 + 0.005 # the limit, with room for rounding to the tick
beyond <- abs(vn$returns$ret) > lim & !is.na(vn$returns$ret)
c(returns = nrow(vn$returns), beyond_limit = sum(beyond))
#>      returns beyond_limit 
#>        71204            4
```

Có 4 trường hợp ngoại lệ, đều là những ngày đơn lẻ có lợi suất khoảng
10%, quá ít để làm thay đổi các giá trị trung bình.

Mục 4.2 lặp lại kiểm định chính với danh mục thị trường có trọng số bằng
nhau gồm 100 cổ phiếu trong mẫu.

## 3. Thiết kế nghiên cứu

Lợi suất bình thường được ước lượng bằng mô hình thị trường (MacKinlay
1997) trên cửa sổ ước lượng từ ngày -130 đến ngày -11, tức khoảng nửa
năm giao dịch. Cửa sổ sự kiện kết thúc ở ngày 5, trước ngày giao dịch
không hưởng quyền của 68% số sự kiện (Mục 9). Hai bộ lọc xử lý giao dịch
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
#> Dropped 17 of 312 events (thin trading: 17). See `$events` for details.
#> 46 kept events overlap another event of the same firm (see `$events$overlap`); 737 estimation-window returns in another event window were masked.
fit <- es_fit(d, model = "market")
fit
#> <es_fit> Market model, 295 events
#>   Estimation window: (-130,-11); event window: (-10,5)
#>   Median estimation obs: 120; median sigma: 0.0210
#>   AAR(0) = 0.00162 (t = 1.15); CAAR(-10,5) = 0.02705
#>   Dropped events: 17 (see `$events`)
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
#>  Increase  (-5,-1)  94 1.261    0.424      57.4       2.67*** 2.55**  2.18** 
#>  Increase  (0,0)    94 -0.037   0.029      51.1       -0.15   0.22    0.19   
#>  Increase  (0,1)    94 0.477    0.314      54.3       1.22    1.47    1.26   
#>  Increase  (0,3)    94 1.309    0.427      56.4       2.64*** 2.73*** 2.33** 
#>  Increase  (2,5)    94 0.689    0.345      53.2       1.40    0.99    0.85   
#>  No change (-5,-1) 128 2.072    1.419      62.5       4.36*** 4.79*** 3.73***
#>  No change (0,0)   128 0.597    0.081      53.9       2.75*** 2.65*** 2.06** 
#>  No change (0,1)   128 1.071    0.599      57.8       3.34*** 3.40*** 2.65***
#>  No change (0,3)   128 1.901    0.875      62.5       4.37*** 4.73*** 3.68***
#>  No change (2,5)   128 1.041    0.452      57.0       2.72*** 3.20*** 2.50** 
#>  Decrease  (-5,-1)  73 0.311    -0.062     47.9       0.54    0.44    0.41   
#>  Decrease  (0,0)    73 -0.343   -0.262     42.5       -1.25   -1.39   -1.30  
#>  Decrease  (0,1)    73 0.144    -0.144     47.9       0.33    0.40    0.37   
#>  Decrease  (0,3)    73 0.416    0.701      58.9       0.65    1.56    1.45   
#>  Decrease  (2,5)    73 -0.103   -0.248     47.9       -0.16   1.02    0.94   
#>  GRANK t
#>  2.42** 
#>  0.81   
#>  1.49   
#>  2.71***
#>  1.39   
#>  5.06***
#>  3.08***
#>  3.42***
#>  4.92***
#>  3.19***
#>  0.53   
#>  -0.88  
#>  0.45   
#>  1.94*  
#>  0.71   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
by_news$difference[c("window", "comparison", "difference", "t_p_value", "w_p_value")]
#> # A tibble: 5 × 5
#>   window  comparison          difference t_p_value w_p_value
#>   <chr>   <chr>                    <dbl>     <dbl>     <dbl>
#> 1 (-5,-1) Increase - Decrease    0.00950     0.204     0.250
#> 2 (0,0)   Increase - Decrease    0.00306     0.404     0.451
#> 3 (0,1)   Increase - Decrease    0.00333     0.568     0.589
#> 4 (0,3)   Increase - Decrease    0.00893     0.274     0.641
#> 5 (2,5)   Increase - Decrease    0.00792     0.332     0.261
```

Trong cửa sổ (0, 1), nhóm tăng cổ tức có lợi suất bất thường tích lũy
(CAR) trung bình là 0.48% (p = 0.212 theo kiểm định Kolari-Pynnonen),
nhóm giữ nguyên 1.07% (p = 0.009) và nhóm giảm 0.14% (p = 0.711). Chênh
lệch giữa nhóm tăng và nhóm giảm là 0.33% trong (0, 1) (kiểm định t
Welch, p = 0.568) và 0.89% trong (0, 3) (p = 0.274). Aharony và Swary
(1980) thấy giá tăng ở nhóm tăng cổ tức và giảm ở nhóm giảm cổ tức. Ở
đây giá của nhóm giảm cổ tức không đi xuống, và không cửa sổ nào cho
thấy nhóm tăng vượt nhóm giảm một cách có ý nghĩa thống kê.

Thay vào đó, dữ liệu cho thấy giá tăng quanh ngày thông báo ở mọi nhóm
trừ nhóm giảm. Trong năm phiên trước thông báo, nhóm tăng đạt 1.26%,
nhóm giữ nguyên 2.07% và nhóm giảm 0.31%, và nhóm giữ nguyên đạt mức cao
nhất ở mọi cửa sổ. Một khoản cổ tức chỉ bằng năm trước không thể là tin
tốt về lợi nhuận, nên đà tăng giá này cần một cách giải thích khác. Hình
dưới đây cho thấy đường đi của ba nhóm:

``` r

autoplot(by_news)
```

**CAAR by news**  

### 4.1 Không phải mười phiên bất kỳ

Bản thân mô hình thị trường có thể để lại một xu hướng trong lợi suất
bất thường, chẳng hạn khi các cổ phiếu có lợi suất quá khứ cao tiếp tục
vượt chỉ số. Phép thử placebo của Brown và Warner (1985) kiểm tra điều
này.
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md)
dời các thông báo của cùng một ngày sang một ngày ngẫu nhiên, cách xa
mọi thông báo của chính các doanh nghiệp đó, ước lượng lại, và lặp lại
100 lần:

``` r

pl_news <- es_placebo(d,
  n_sims = 100, test = c("t", "kp"), window = list(c(-5, -1), c(0, 3)),
  cluster = "date", seed = 1
)
pl_news$actual[c("test", "window", "n", "estimate", "p_value", "empirical_p")]
#> # A tibble: 4 × 6
#>   test  window      n estimate    p_value empirical_p
#>   <chr> <chr>   <int>    <dbl>      <dbl>       <dbl>
#> 1 t     (-5,-1)   295   0.0138 0.00000438     0.00990
#> 2 kp    (-5,-1)   295   0.0138 0.000973       0.00990
#> 3 t     (0,3)     295   0.0134 0.00000717     0.00990
#> 4 kp    (0,3)     295   0.0134 0.000396       0.00990
```

Gộp tất cả các thông báo, lợi suất bất thường đạt 1.38% trong (-5, -1)
và 1.34% trong (0, 3), và không mẫu placebo nào đạt gần mức đó (theo
phân phối placebo, p = 0.010 và p = 0.010, mức nhỏ nhất mà 100 mẫu cho
phép). Đà tăng giá này thuộc về các thông báo cổ tức, không phải do mô
hình. Mục 7 cho thấy điều gì tạo ra nó.

### 4.2 Danh mục thị trường có trọng số bằng nhau

``` r

by_news_ew <- es_split(est(ev, index = "market_ew"),
  by = "news", test = c("t", "kp"),
  window = list(c(-5, -1), c(0, 1), c(0, 3)), compare = c("Increase", "Decrease")
)
es_table(by_news_ew, test = c("t", "kp"))
#>  Group     Window  N   CAAR (%) Median (%) % positive t       KP t   
#>  Increase  (-5,-1)  94 1.050    0.557      56.4       2.21**  2.10** 
#>  Increase  (0,1)    94 0.521    0.289      54.3       1.34    1.64   
#>  Increase  (0,3)    94 1.441    0.547      59.6       3.07*** 3.18***
#>  No change (-5,-1) 128 2.074    1.064      60.9       4.32*** 4.64***
#>  No change (0,1)   128 0.988    0.307      57.0       3.05*** 3.11***
#>  No change (0,3)   128 1.764    0.765      65.6       4.01*** 4.42***
#>  Decrease  (-5,-1)  73 0.369    0.060      50.7       0.63    0.50   
#>  Decrease  (0,1)    73 0.158    -0.021     49.3       0.37    0.36   
#>  Decrease  (0,3)    73 0.537    0.418      58.9       0.84    1.84*  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Với danh mục thị trường có trọng số bằng nhau gồm các cổ phiếu trong
mẫu, nhóm tăng đạt 0.52% trong (0, 1) và nhóm giảm 0.16%, chênh lệch
0.36% (p = 0.528), còn chênh lệch trong (-5, -1) là 0.68% (p = 0.366).
Với cửa sổ ngắn như vậy, lựa chọn chỉ số thị trường ít ảnh hưởng đến kết
quả.

### 4.3 Mọi kiểm tra cùng lúc

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
chạy lại kết quả chính theo cách của Aharony và Swary, tức CAAR trong
(0, 1) của nhóm tăng cổ tức theo mô hình thị trường, kiểm định bằng
thống kê Kolari-Pynnonen, dưới mọi lựa chọn thay thế thông dụng cùng một
lúc: các kiểm định, mô hình, cửa sổ sự kiện và cửa sổ ước lượng khác,
bootstrap, ngày giả (placebo), các chẩn đoán và mức hiệu ứng nhỏ nhất có
thể phát hiện. Bộ kiểm tra chỉ chạy trên nhóm tăng:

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
#> <es_robustness> baseline CAAR(0,1) = 0.0048 (market, kp test, p = 0.211), 94 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       0/7        
#>  models     4     4/4       0/4        
#>  windows    4     3/4       1/4        
#>  estimation 9     9/9       0/9        
#>  bootstrap  2     2/2       0/2        
#>  placebo    7     7/7       0/7        
#>   Diagnostics flag `kp_calibration`, `thin_trading`. Tests robust to them: `t`, `crude`, `patell`, `cluster`, `bmp`, `adj_patell`, `corrado`, `cz_sign`, `sign`, `gen_sign` (+17 more)
#>   Minimum detectable CAR(0,1): 0.0111 (power 80%, alpha 0.05)
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

Kết quả cơ sở có 94 sự kiện và CAAR 0.48% (p = 0.211). Kết quả này được
dựng từ riêng nhóm tăng, nên các thông báo khác không còn bị loại khỏi
cửa sổ ước lượng của từng sự kiện, làm các ước lượng thay đổi đôi chút.
Trong 33 đặc tả, 32 đặc tả giữ dấu dương, nhưng chỉ 1 đặc tả có ý nghĩa
thống kê ở mức 5%, và chỉ khi nới rộng cửa sổ thành (-5,5), tức là cộng
thêm các phiên quanh ngày thông báo. Mức CAR hai phiên nhỏ nhất có thể
phát hiện là 1.11%, cao hơn ước lượng: với 94 thông báo tăng cổ tức,
kiểm định không phân biệt được một phản ứng hai phiên cỡ này với không.
Vì vậy dữ liệu không xác nhận cũng không bác bỏ một phản ứng vừa phải
với chính việc tăng cổ tức. Điều dữ liệu thực sự cho thấy, ở mọi nhóm
trừ nhóm giảm và vượt xa mức mà kiểm định này có thể bỏ sót, là đà tăng
giá ở Mục 4.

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
#>   Increase          9           85
#>   No change        14          114
#>   Decrease          9           64
# no-change events are left out (NA) to keep the groups to the signed news
fit$events$news_limit <- ifelse(fit$events$news == "No change", NA,
  paste(fit$events$news, fit$events$limit, sep = ", ")
)
by_limit <- es_split(fit,
  by = "news_limit", test = c("t", "kp"),
  window = list(c(0, 0), c(0, 1), c(0, 3))
)
es_table(by_limit, test = c("t", "kp"))
#>  Group                  Window N  CAAR (%) Median (%) % positive t      
#>  Decrease, limit hit    (0,0)   9 0.488    0.709      66.7       0.30   
#>  Decrease, limit hit    (0,1)   9 1.314    6.058      66.7       0.46   
#>  Decrease, limit hit    (0,3)   9 -1.565   1.591      66.7       -0.41  
#>  Decrease, no limit hit (0,0)  64 -0.460   -0.293     39.1       -2.03**
#>  Decrease, no limit hit (0,1)  64 -0.020   -0.206     45.3       -0.07  
#>  Decrease, no limit hit (0,3)  64 0.695    0.505      57.8       1.34   
#>  Increase, limit hit    (0,0)   9 0.367    -0.271     44.4       0.43   
#>  Increase, limit hit    (0,1)   9 3.852    5.535      77.8       1.98*  
#>  Increase, limit hit    (0,3)   9 3.770    4.986      66.7       1.16   
#>  Increase, no limit hit (0,0)  85 -0.080   0.029      51.8       -0.32  
#>  Increase, no limit hit (0,1)  85 0.119    0.038      51.8       0.33   
#>  Increase, no limit hit (0,3)  85 1.048    0.335      55.3       2.42** 
#>  KP t   
#>  0.42   
#>  0.55   
#>  -0.29  
#>  -2.02**
#>  -0.02  
#>  1.89*  
#>  0.51   
#>  1.81   
#>  0.84   
#>  0.07   
#>  0.75   
#>  2.38** 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Chỉ 32 trong số 295 sự kiện chạm biên độ vào ngày 0 hoặc ngày 1. Các
thông báo tăng cổ tức có chạm biên độ đạt 3.85% trong (0, 1) và các
thông báo giảm cổ tức có chạm biên độ đạt 1.31%, là trung bình của lần
lượt 9 và 9 sự kiện, với khoảng tin cậy rộng. Không tính các sự kiện
chạm biên độ, nhóm tăng đạt 0.12% trong (0, 1) và nhóm giảm -0.02%. Ở
đây các lần chạm biên độ quá hiếm để che giấu một phản ứng có thể phân
biệt hai nhóm.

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
#>  Group              Window N  CAAR (%) Median (%) % positive t       KP t   
#>  Final: Decrease    (0,1)  42 0.281    -0.171     47.6       0.44    0.26   
#>  Final: Decrease    (0,3)  42 0.063    0.277      54.8       0.06    0.53   
#>  Final: Increase    (0,1)  49 0.431    0.038      53.1       0.70    0.95   
#>  Final: Increase    (0,3)  49 1.610    0.335      53.1       2.16**  2.25** 
#>  Final: No change   (0,1)  71 1.162    0.416      56.3       2.63**  2.01** 
#>  Final: No change   (0,3)  71 2.058    0.799      62.0       3.33*** 2.77***
#>  Interim: Decrease  (0,1)  31 -0.041   -0.122     48.4       -0.08   0.26   
#>  Interim: Decrease  (0,3)  31 0.895    0.760      64.5       1.49    1.86*  
#>  Interim: Increase  (0,1)  45 0.527    0.605      55.6       1.11    0.95   
#>  Interim: Increase  (0,3)  45 0.981    0.441      60.0       1.51    1.19   
#>  Interim: No change (0,1)  57 0.958    0.620      59.6       2.04**  2.06** 
#>  Interim: No change (0,3)  57 1.705    1.010      63.2       2.81*** 2.87***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Nếu ĐHĐCĐ đã công khai mức cổ tức đợt cuối trước ngày thông báo, thông
báo tăng cổ tức đợt cuối phải có phản ứng yếu hơn thông báo tăng cổ tức
tạm ứng. Kiểm định trực tiếp so sánh hai loại cổ tức trong nhóm tăng:

``` r

inc_kind <- fit
inc_kind$events$kind[!inc_kind$events$news %in% "Increase"] <- NA
by_inc_kind <- es_split(inc_kind,
  by = "kind", test = c("t", "kp"),
  window = list(c(-5, -1), c(0, 1), c(0, 3)), compare = c("Interim", "Final")
)
by_inc_kind$difference[c("window", "comparison", "difference", "t_p_value", "w_p_value")]
#> # A tibble: 3 × 5
#>   window  comparison      difference t_p_value w_p_value
#>   <chr>   <chr>                <dbl>     <dbl>     <dbl>
#> 1 (-5,-1) Interim - Final  -0.00816      0.387     0.477
#> 2 (0,1)   Interim - Final   0.000960     0.902     0.728
#> 3 (0,3)   Interim - Final  -0.00630      0.526     0.809
```

Thông báo tăng cổ tức tạm ứng đạt 0.53% trong (0, 1) (p = 0.347) và
thông báo tăng cổ tức đợt cuối đạt 0.43% (p = 0.345), chênh lệch 0.10%
(p = 0.902). Thời điểm ra quyết định không thể hiện trong phản ứng giá.
Ở cả hai loại, nhóm giữ nguyên đạt mức ngang bằng hoặc cao hơn nhóm
tăng, như ở Mục 4.

Đường CAAR của từng nhóm:

``` r

paths <- do.call(rbind, Map(function(f, g) cbind(group = g, es_aar(f)), by_kind$fits, names(by_kind$fits)))
paths$kind <- factor(sub(":.*", "", paths$group), levels = c("Interim", "Final"))
paths$news <- factor(sub(".*: ", "", paths$group), levels = names(by_news$fits))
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

Mỗi nhóm có nhiều nhất 71 sự kiện, nên dải tin cậy rộng.

## 7. Độ lớn của thay đổi và độ lớn của khoản cổ tức

Nếu cổ tức là tín hiệu, thay đổi lớn hơn phải làm giá biến động mạnh
hơn. Bài viết hồi quy CAR theo mức thay đổi cổ tức chia cho giá cổ phiếu
và theo tỷ suất cổ tức, cả hai tính theo phần trăm giá đóng cửa gần nhất
trước ngày thông báo và được winsorize ở phân vị thứ 1 và thứ 99 vì một
số doanh nghiệp thay đổi cổ tức gấp nhiều lần. Cột (2) thêm tỷ suất cổ
tức, cột (3) nới rộng cửa sổ thành (-5, 3) để bao gồm đà tăng trước ngày
thông báo, và cột (4) thay mức thay đổi bằng các nhóm tin:

``` r

w <- function(x) pmin(pmax(x, stats::quantile(x, 0.01, na.rm = TRUE)), stats::quantile(x, 0.99, na.rm = TRUE))
fit$events$dchange_pct <- 100 * w(fit$events$dchange)
fit$events$yield_pct <- 100 * w(fit$events$yield)
cl <- function(f, win) es_cross_section(fit, f, window = win, se = "cluster", cluster = "date")
m1 <- cl(car ~ dchange_pct, c(0, 1))
m2 <- cl(car ~ dchange_pct + yield_pct, c(0, 1))
m3 <- cl(car ~ dchange_pct + yield_pct, c(-5, 3))
m4 <- cl(car ~ yield_pct + news, c(-5, 3))
es_table(list("(1) (0,1)" = m1, "(2) (0,1)" = m2, "(3) (-5,3)" = m3, "(4) (-5,3)" = m4),
  stat = "std_error", digits = 4
)
#>  Term          (1) (0,1) (2) (0,1) (3) (-5,3) (4) (-5,3)
#>  (Intercept)   0.0064*** -0.0045   -0.0204**  -0.0351***
#>                (0.0022)  (0.0045)  (0.0080)   (0.0093)  
#>  dchange_pct   0.0006    -0.0004   -0.0008              
#>                (0.0011)  (0.0012)  (0.0018)             
#>  yield_pct               0.0024*** 0.0102***  0.0106*** 
#>                          (0.0009)  (0.0015)   (0.0014)  
#>  newsNo change                                0.0291*** 
#>                                               (0.0090)  
#>  newsDecrease                                 0.0005    
#>                                               (0.0097)  
#>  N             295       295       295        295       
#>  R-squared     0.001     0.030     0.152      0.190     
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: cluster. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

Sai số chuẩn được phân cụm theo ngày sự kiện (Petersen 2009), vì các
thông báo dồn vào cùng những ngày. Tăng cổ tức thêm 1% giá cổ phiếu làm
CAR hai phiên thay đổi -0.04% (p = 0.710): độ lớn của thay đổi không bổ
sung thông tin gì. Độ lớn của khoản cổ tức thì có. Mỗi điểm phần trăm tỷ
suất cổ tức đi kèm CAR cao hơn 0.24% trong (0, 1) (p = 0.008) và 1.02%
trong (-5, 3) (p \< 0.001). Khi giữ cố định tỷ suất cổ tức ở cột (4),
nhóm giảm đạt 0.05% so với nhóm tăng (p = 0.959). Nhóm tăng có tỷ suất
cổ tức cao nhất, trung vị 5.1% so với 3.1% của nhóm giảm, nên điều phân
biệt hai nhóm ở Mục 4 là độ lớn của khoản cổ tức, không phải chiều thay
đổi của nó. Ở cùng mức tỷ suất cổ tức, nhóm giữ nguyên đạt cao hơn nhóm
tăng 2.91% (p = 0.001), điều mà không cách giải thích nào dựa trên tín
hiệu dự đoán được. Nhà đầu tư ưa chuộng các doanh nghiệp trả cổ tức ổn
định có thể tạo ra kết quả này, nhưng mẫu này không tách được cách giải
thích đó khỏi những cách giải thích khác.

Tỷ suất cổ tức được đo trên giá đóng cửa ngày -1, nên chia sẻ nhiễu của
ngày đó với cửa sổ. Giá giảm trong các ngày -5 đến -1 làm tăng tỷ suất
cổ tức và làm giảm CAR, nên độ chệch đi ngược chiều với hệ số góc trong
(-5, 3), nhưng có thể đi theo cả hai chiều trong (0, 1). Đo tỷ suất cổ
tức trên giá đóng cửa ngày -11, trước cửa sổ sự kiện, không làm thay đổi
kết quả:

``` r

ar <- es_ar(fit)
pre <- ar[ar$event_time %in% -10:-1, ]
growth <- tapply(1 + pre$ret, pre$event_id, prod, na.rm = TRUE) # close on day -1 over close on day -11
fit$events$yield11_pct <- 100 * w(fit$events$yield * growth[fit$events$event_id])
m5 <- cl(car ~ yield11_pct + news, c(-5, 3))
tidy(m5)[c("term", "estimate", "std.error", "p.value")]
#> # A tibble: 4 × 4
#>   term          estimate std.error  p.value
#>   <chr>            <dbl>     <dbl>    <dbl>
#> 1 (Intercept)   -0.0385    0.00881 1.82e- 5
#> 2 yield11_pct    0.0108    0.00128 2.50e-15
#> 3 newsNo change  0.0299    0.00876 7.47e- 4
#> 4 newsDecrease   0.00228   0.00951 8.11e- 1
```

Chia các sự kiện thành ba nhóm đều nhau theo tỷ suất cổ tức ngày -11 cho
thấy độ lớn của hiệu ứng:

``` r

cs <- es_car(fit, window = c(-5, 3))
cs <- cs[!is.na(cs$yield11_pct), ]
cs$yield_third <- cut(cs$yield11_pct, stats::quantile(cs$yield11_pct, 0:3 / 3),
  include.lowest = TRUE, labels = c("Low", "Middle", "High")
)
cs$news <- factor(cs$news, levels = names(by_news$fits))
thirds <- do.call(rbind, lapply(split(cs, cs$yield_third), function(x) {
  data.frame(
    yield_third = x$yield_third[1], n = nrow(x), yield_pct = round(median(x$yield11_pct), 1),
    car_pct = round(100 * mean(x$car), 2), median_car_pct = round(100 * median(x$car), 2),
    t = round(mean(x$car) / (stats::sd(x$car) / sqrt(nrow(x))), 2)
  )
}))
thirds
#>        yield_third  n yield_pct car_pct median_car_pct    t
#> Low            Low 99       1.9    0.57           0.25 0.85
#> Middle      Middle 98       4.2    0.85           1.37 1.33
#> High          High 98       7.9    6.78           5.10 9.48
table(cs$yield_third, cs$news)
#>         
#>          Increase No change Decrease
#>   Low          14        50       35
#>   Middle       34        44       20
#>   High         46        34       18
```

Một phần ba số sự kiện có tỷ suất cổ tức cao nhất, trung vị 7.9%, đạt
6.78% trong (-5, 3) (t = 9.48), trong khi hai nhóm còn lại đạt 0.57% và
0.85%. Ngày giao dịch không hưởng quyền đến sau ngày thông báo với trung
vị là 7 phiên, nên đây là đà tăng giá trong những ngày trước khi cổ
phiếu không còn mang quyền nhận một khoản cổ tức lớn. Kết quả này phù
hợp với việc nhà đầu tư mua vào trước ngày giao dịch không hưởng quyền
để nhận cổ tức, điều mà Mục 9 theo dõi tiếp sau ngày giao dịch không
hưởng quyền, hơn là với một tín hiệu: độ lớn của thay đổi không giải
thích được gì khi đã biết độ lớn của khoản cổ tức (cột 3).

``` r

ggplot(cs, aes(yield11_pct, 100 * car)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_point(aes(colour = news), alpha = 0.6) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "black", linewidth = 0.8) +
  labs(
    x = "Tỷ suất cổ tức theo giá đóng cửa ngày -11 (%, đã winsorize)",
    y = "CAR (-5, 3) (%)", colour = NULL,
    title = "CAR quanh ngày thông báo theo tỷ suất cổ tức"
  ) +
  theme(legend.position = "bottom")
```

**CAR quanh ngày thông báo theo tỷ suất cổ tức**  

## 8. Cổ tức bằng cổ phiếu công bố cùng lúc

Doanh nghiệp Việt Nam có thể công bố cổ tức tiền mặt và cổ tức bằng cổ
phiếu trong cùng một ngày. Cổ tức bằng cổ phiếu tự nó đã là một thông
tin, và còn làm thay đổi số lượng cổ phiếu, nên sau đó một mức cổ tức
tiền mặt trên mỗi cổ phiếu không đổi đồng nghĩa với tổng số tiền chi trả
lớn hơn. Trong mẫu, 36 thông báo được đưa ra trong vòng ba ngày quanh
một đợt cổ tức bằng cổ phiếu, và 22 thông báo khác có một đợt cổ tức
bằng cổ phiếu xen giữa kể từ lần chi trả trước. Loại bỏ cả hai nhóm:

``` r

clean <- ev[!(ev$stock_same | ev$stock_between), ]
by_news_clean <- es_split(est(clean),
  by = "news", test = c("t", "kp"),
  window = list(c(0, 1), c(0, 3)), compare = c("Increase", "Decrease")
)
es_table(by_news_clean, test = c("t", "kp"))
#>  Group     Window N  CAAR (%) Median (%) % positive t       KP t   
#>  Increase  (0,1)  86 0.401    0.198      53.5       0.96    1.07   
#>  Increase  (0,3)  86 1.353    0.584      57.0       2.52**  2.27** 
#>  No change (0,1)  93 1.001    0.277      53.8       2.50**  2.01** 
#>  No change (0,3)  93 1.871    0.842      62.4       3.51*** 3.20***
#>  Decrease  (0,1)  58 0.343    -0.001     50.0       0.70    0.61   
#>  Decrease  (0,3)  58 1.004    1.166      60.3       1.37    1.96*  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Khi loại các thông báo này, chênh lệch giữa nhóm tăng và nhóm giảm trong
(0, 1) là 0.06% (p = 0.928), so với 0.33% trên toàn mẫu.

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
#>   test  window      n estimate statistic   p_value
#>   <chr> <chr>   <int>    <dbl>     <dbl>     <dbl>
#> 1 t     (-1,-1)   294  0.00238      1.91 0.0567   
#> 2 kp    (-1,-1)   294  0.00238      1.28 0.203    
#> 3 t     (0,0)     294  0.00427      2.58 0.0104   
#> 4 kp    (0,0)     294  0.00427      1.98 0.0487   
#> 5 t     (1,1)     294 -0.00617     -4.05 0.0000666
#> 6 kp    (1,1)     294 -0.00617     -2.91 0.00385
m_ex <- es_cross_section(fit_ex, car ~ 0 + yield, window = c(0, 0))
tidy(m_ex, conf.int = TRUE)
#> # A tibble: 1 × 8
#>   term  estimate std.error statistic    df p.value conf.low conf.high
#>   <chr>    <dbl>     <dbl>     <dbl> <int>   <dbl>    <dbl>     <dbl>
#> 1 yield   0.0315    0.0356     0.882   293   0.378  -0.0387     0.102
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
    subtitle = paste(
      "Đường liền: hệ số góc ước lượng qua gốc tọa độ.",
      "Đường nét đứt: hệ số góc -1, tức giá giảm đủ mức cổ tức",
      sep = "\n"
    )
  )
```

**Lợi suất bất thường ngày giao dịch không hưởng quyền**  
Đường liền: hệ số góc ước lượng qua gốc tọa độ. Đường nét đứt: hệ số góc
-1, tức giá giảm đủ mức cổ tức

Hệ số góc là 0.03 (khoảng tin cậy 95% từ -0.04 đến 0.10). Giá đóng cửa
điều chỉnh của DataCore đã loại bỏ cổ tức tiền mặt: đây là lợi suất
tổng, đúng như điều một nghiên cứu về ngày thông báo cần. Vào chính ngày
giao dịch không hưởng quyền, lợi suất tổng bất thường là 0.43% (p =
0.049), và -0.62% vào phiên kế tiếp (p = 0.004): trung bình giá giảm ít
hơn mức cổ tức một chút, và một phần chênh lệch đảo chiều vào phiên sau.
Các cửa sổ quanh ngày thông báo ở trên kết thúc ở ngày 5 nên không chứa
ngày giao dịch không hưởng quyền của 68% số sự kiện, còn các cửa sổ dài
hơn thì chứa.

Nếu nhà đầu tư đẩy giá lên để nhận một khoản cổ tức lớn (Mục 7), đà tăng
phải tự đảo ngược khi cổ phiếu giao dịch không hưởng quyền, và càng mạnh
khi khoản cổ tức càng lớn. Đo quanh ngày giao dịch không hưởng quyền,
trong mười phiên trước và năm phiên sau ngày đó:

``` r

fit_ex$events$yield_pct <- 100 * w(fit_ex$events$yield)
around_ex <- es_test(fit_ex, test = c("t", "kp"), window = list(c(-10, -1), c(1, 5)))
around_ex[c("test", "window", "n", "estimate", "statistic", "p_value")]
#> # A tibble: 4 × 6
#>   test  window       n estimate statistic      p_value
#>   <chr> <chr>    <int>    <dbl>     <dbl>        <dbl>
#> 1 t     (-10,-1)   294   0.0216      4.71 0.00000384  
#> 2 kp    (-10,-1)   294   0.0216      3.74 0.000224    
#> 3 t     (1,5)      294  -0.0185     -5.75 0.0000000229
#> 4 kp    (1,5)      294  -0.0185     -3.72 0.000238
m_after <- es_cross_section(fit_ex, car ~ yield_pct, window = c(1, 5), se = "cluster", cluster = "date")
tidy(m_after)[c("term", "estimate", "std.error", "p.value")]
#> # A tibble: 2 × 4
#>   term         estimate std.error p.value
#>   <chr>           <dbl>     <dbl>   <dbl>
#> 1 (Intercept) -0.000451   0.00590 0.939  
#> 2 yield_pct   -0.00384    0.00122 0.00183
```

Trước ngày giao dịch không hưởng quyền, lợi suất bất thường là 2.16% (p
\< 0.001), và trong năm phiên sau ngày đó là -1.85% (p \< 0.001). Mỗi
điểm phần trăm tỷ suất cổ tức làm lợi suất sau ngày giao dịch không
hưởng quyền giảm thêm 0.38% (p = 0.002). Giá tăng trước khi cổ phiếu
giao dịch không hưởng quyền và giảm trở lại sau đó, càng mạnh khi khoản
cổ tức càng lớn. Điều này giống áp lực giá tạm thời do mua vào để nhận
cổ tức, không phải sự định giá lại lâu dài đối với doanh nghiệp. Mục 10
kiểm định cách giải thích này.

## 10. Mua vào để nhận cổ tức

Hartzmark và Solomon (2013) cho thấy cổ phiếu Mỹ có lợi suất cao hơn
trong những tháng dự kiến trả cổ tức, và càng cao khi khoản cổ tức càng
lớn. Hai tác giả quy hiện tượng này cho những nhà đầu tư mua cổ phiếu vì
chính khoản cổ tức, một nhu cầu đến theo lịch và không phụ thuộc vào tin
tức. Nếu chính nhu cầu đó tạo ra đà tăng ở Mục 7 và Mục 9, ba điều phải
đúng. Tỷ suất cổ tức phải dự báo lợi suất quanh ngày thông báo nhưng
không dự báo được lợi suất trong những ngày bình thường. Đà tăng phải
lớn hơn ở nơi cùng một lượng lệnh mua đẩy giá đi xa hơn. Và mức giảm sau
ngày giao dịch không hưởng quyền phải đi theo khoản cổ tức, thứ quyết
định nhu cầu, chứ không theo mức tăng trước đó của chính cổ phiếu.

### 10.1 Tỷ suất cổ tức trong những ngày bình thường

Cổ phiếu có tỷ suất cổ tức cao có thể vượt mô hình thị trường vào bất kỳ
ngày nào, chẳng hạn khi tỷ suất cổ tức phản ánh phần bù giá trị. Cửa sổ
ước lượng của mỗi sự kiện gồm 120 phiên giao dịch bình thường của cùng
doanh nghiệp. Trượt một cửa sổ chín phiên qua các phiên này và hồi quy
CAR của từng cửa sổ theo tỷ suất cổ tức cho một hệ số placebo ứng với
mỗi ngày bắt đầu, với cùng các doanh nghiệp và cùng tỷ suất cổ tức như
hệ số trong (-5, 3). Cùng lượt tính đó cũng ghi lại tương tác giữa tỷ
suất cổ tức và quy mô doanh nghiệp mà Mục 10.2 sử dụng:

``` r

ar_est <- es_ar(fit, estimation = TRUE)
ar_mat <- with(ar_est, tapply(ar, list(event_id, event_time), sum))
evs <- fit$events[fit$events$status == "ok", ]
evs$log_mv <- log(evs$mcap_vnd / 1e12)
# the yield on the close of day -131, before every placebo window
before <- ar_est$event_time <= -1
g131 <- tapply(1 + ar_est$ret[before], ar_est$event_id[before], prod, na.rm = TRUE)
evs$yield131_pct <- 100 * w(evs$yield * g131[evs$event_id])
window_slopes <- function(from) {
  evs$car <- rowSums(ar_mat[evs$event_id, as.character(from + 0:8)])
  c(
    yield = coef(stats::lm(car ~ yield11_pct, evs))[[2]],
    yield_131 = coef(stats::lm(car ~ yield131_pct, evs))[[2]],
    yield_x_size = coef(stats::lm(car ~ yield11_pct * log_mv, evs))[["yield11_pct:log_mv"]]
  )
}
actual <- window_slopes(-5)
placebo <- t(vapply(-130:-19, window_slopes, numeric(3)))
ranks <- colSums(abs(placebo) >= rep(abs(actual), each = nrow(placebo))) + 1
data.frame(
  actual = round(100 * actual, 3), placebo_max = round(100 * apply(abs(placebo), 2, max), 3),
  rank = ranks, of = nrow(placebo) + 1
)
#>              actual placebo_max rank  of
#> yield         1.021       0.417    1 113
#> yield_131     0.528       0.331    1 113
#> yield_x_size -0.188       0.231    2 113
```

Trong (-5, 3), mỗi điểm tỷ suất cổ tức làm CAR tăng thêm 1.02%. Trong
những ngày bình thường, hệ số gần bằng không, với trung vị -0.011%, và
hệ số lớn nhất trong 112 hệ số placebo là 0.42%. Cửa sổ sự kiện xếp hạng
1 trên 113. Tỷ suất cổ tức đo trên giá đóng cửa ngày -11 đến sau các cửa
sổ placebo, nên một cửa sổ placebo có giá tăng sẽ làm nó thấp đi. Đo
trên giá đóng cửa ngày -131, trước tất cả các cửa sổ đó, hệ số là 0.53%
và vẫn xếp hạng 1. Các cửa sổ placebo chồng lên nhau, và lợi suất bất
thường của chúng là phần dư của mô hình ước lượng trên chính những ngày
đó, nên thứ hạng chỉ mang tính tham khảo chứ không phải một giá trị p
chính xác. Dù vậy, cổ phiếu có tỷ suất cổ tức cao không tăng giá trong
những ngày bình thường. Đà tăng gắn với khoản cổ tức.

### 10.2 Doanh nghiệp nhỏ biến động mạnh hơn

Cùng một lượng lệnh mua đẩy giá cổ phiếu của doanh nghiệp nhỏ đi xa hơn
so với doanh nghiệp lớn. Nếu đà tăng là áp lực giá, hệ số theo tỷ suất
cổ tức phải dốc hơn ở doanh nghiệp nhỏ. Thước đo là logarit của giá trị
vốn hóa vào phiên trước ngày thông báo, tính bằng nghìn tỷ đồng. Cột (2)
thay bằng tỷ lệ phiên có lợi suất bằng không trong cửa sổ ước lượng,
thước đo giao dịch mỏng của Mục 3:

``` r

fit$events$log_mv <- log(fit$events$mcap_vnd / 1e12)
est_rows <- ar_est$window == "estimation"
zero <- tapply(ar_est$ret[est_rows] == 0, ar_est$event_id[est_rows], mean, na.rm = TRUE)
fit$events$zero_pct <- 100 * zero[fit$events$event_id]
m_size <- cl(car ~ yield11_pct * log_mv, c(-5, 3))
m_zero <- cl(car ~ yield11_pct * zero_pct, c(-5, 3))
es_table(list("(1) size" = m_size, "(2) zero returns" = m_zero), stat = "std_error", digits = 4)
#>  Term                 (1) size   (2) zero returns
#>  (Intercept)          -0.0251**  -0.0260**       
#>                       (0.0105)   (0.0105)        
#>  yield11_pct          0.0100***  0.0076***       
#>                       (0.0016)   (0.0021)        
#>  log_mv               0.0062**                   
#>                       (0.0030)                   
#>  yield11_pct:log_mv   -0.0019***                 
#>                       (0.0006)                   
#>  zero_pct                        0.0005          
#>                                  (0.0005)        
#>  yield11_pct:zero_pct            0.0001          
#>                                  (0.0001)        
#>  N                    295        295             
#>  R-squared            0.199      0.209           
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: cluster. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

Một doanh nghiệp ở phân vị thứ 25 về quy mô, giá trị vốn hóa 471 tỷ
đồng, tăng thêm 1.14% cho mỗi điểm tỷ suất cổ tức, còn một doanh nghiệp
ở phân vị thứ 75, giá trị vốn hóa 4,465 tỷ đồng, tăng 0.72% (tương tác p
= 0.002). Trong những ngày bình thường, hệ số tương tác xếp hạng 2 trên
113 (Mục 10.1), nên đây không phải là khác biệt thường trực giữa doanh
nghiệp nhỏ và lớn. Tỷ lệ phiên có lợi suất bằng không không làm thay đổi
hệ số (p = 0.281). Bộ lọc ở Mục 3 đã loại những cổ phiếu ít giao dịch
nhất, nên thước đo này còn ít biến thiên. Quy mô cũng khớp với Mục 12:
đà tăng tạo ra ít giá trị tài sản cho cổ đông vì nó thuộc về các doanh
nghiệp nhỏ hơn.

### 10.3 Điều gì đảo chiều sau ngày giao dịch không hưởng quyền

Nếu đà tăng là phản ứng thái quá với tin tức, những cổ phiếu tăng nhiều
nhất trước ngày giao dịch không hưởng quyền phải giảm nhiều nhất sau
ngày đó. Nếu đó là nhu cầu mà khoản cổ tức đặt lịch, mức giảm phải đi
theo khoản cổ tức. Mô hình quanh ngày giao dịch không hưởng quyền ở Mục
9 cho mỗi sự kiện mức tăng trong mười phiên trước ngày đó, và cả hai
biến cùng vào hồi quy cho năm phiên sau:

``` r

pre_ex <- es_car(fit_ex, window = c(-10, -1))
fit_ex$events$runup <- pre_ex$car[match(fit_ex$events$event_id, pre_ex$event_id)]
m_mirror <- es_cross_section(fit_ex, car ~ runup + yield_pct,
  window = c(1, 5), se = "cluster", cluster = "date"
)
tidy(m_mirror)[c("term", "estimate", "std.error", "p.value")]
#> # A tibble: 3 × 4
#>   term        estimate std.error p.value
#>   <chr>          <dbl>     <dbl>   <dbl>
#> 1 (Intercept) -0.00101   0.00595 0.865  
#> 2 runup       -0.0254    0.0506  0.617  
#> 3 yield_pct   -0.00361   0.00125 0.00434
```

Mỗi điểm tăng trước đó dự báo -0.025 điểm lợi suất sau ngày giao dịch
không hưởng quyền (p = 0.617), còn mỗi điểm tỷ suất cổ tức dự báo -0.36%
(p = 0.004). Khoảng tin cậy 95% của hệ số theo mức tăng trước đó chỉ
xuống tới -0.12, nên ngoài phần mà khoản cổ tức đã dự báo, một cổ phiếu
trả lại nhiều nhất khoảng một phần tám mức tăng của chính nó. Mức giảm
đi theo độ lớn của khoản cổ tức, không theo việc cổ phiếu đã tăng bao
xa.

Ba kiểm định cùng ủng hộ cách giải thích mua vào để nhận cổ tức. Tỷ suất
cổ tức giải thích lợi suất quanh ngày thông báo nhưng không giải thích
được lợi suất trong những ngày bình thường, tác động lớn hơn ở doanh
nghiệp nhỏ, và phần đảo chiều do khoản cổ tức quyết định. Một phần bù
thường trực của cổ phiếu có tỷ suất cổ tức cao sẽ xuất hiện cả trong
những ngày bình thường, còn tin tức về lợi nhuận sẽ không tự mất đi sau
ngày giao dịch không hưởng quyền. Các kiểm định này không cho biết ai là
người mua. Điều đó cần dữ liệu giao dịch theo từng tài khoản, mà
DataCore không có.

## 11. Doanh nghiệp tự chọn tăng cổ tức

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

### 11.1 Những năm doanh nghiệp có thể tăng cổ tức

Mô hình lựa chọn mẫu cần những năm-doanh nghiệp mà doanh nghiệp có thể
tăng cổ tức nhưng không tăng. Một doanh nghiệp trên HOSE có thể tăng cổ
tức vào năm t nếu đã công bố cổ tức tiền mặt vào năm t - 1, và được xem
là đã tăng nếu có một thông báo trong năm t được phân loại là tăng (Mục
2.2). Script dữ liệu xây dựng bảng này từ các thông báo của doanh nghiệp
trong mẫu cho các năm 2019 đến 2024 (giá chỉ có đến tháng 5/2025, nên
năm 2025 chưa đầy đủ), rồi ghép thêm báo cáo tài chính năm của DataCore
tại cuối năm tài chính t - 1, năm có lợi nhuận được dùng để chi trả cổ
tức đợt cuối công bố trong năm t. Vì mẫu gồm các doanh nghiệp chọn ngẫu
nhiên, tỷ lệ giữa năm-doanh nghiệp có và không tăng cổ tức được giữ
nguyên. Bài viết loại các doanh nghiệp tài chính (ngành ICB 30), vì việc
chi trả của nhóm này chịu sự giám sát của cơ quan quản lý.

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
# Legal room for a dividend, as a fraction of par (Section 11.2)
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
#>   2019    37   13
#>   2020    44   16
#>   2021    42   13
#>   2022    45   17
#>   2023    36   14
#>   2024    39    6
```

Bảng gồm 322 năm-doanh nghiệp của 77 doanh nghiệp, và 25% trong số đó có
tăng cổ tức. 5 lần tăng cổ tức không đo được CAR đã bị loại khỏi mẫu.

### 11.2 Điều kiện loại trừ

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

### 11.3 Kết quả ước lượng

Bước thứ nhất là mô hình probit cho quyết định tăng cổ tức:

``` r

probit <- stats::glm(announce ~ fcf + roa + size + room + factor(year), binomial("probit"), data = p)
round(summary(probit)$coefficients[c("fcf", "roa", "size", "room"), ], 3)
#>      Estimate Std. Error z value Pr(>|z|)
#> fcf     0.003      0.007   0.496    0.620
#> roa     0.027      0.013   2.109    0.035
#> size   -0.027      0.061  -0.441    0.659
#> room    0.158      0.555   0.284    0.776
```

Trong mẫu này, dư địa pháp lý không dự báo được việc tăng cổ tức (z =
0.28, p = 0.776). Khả năng sinh lời thì có (z = 2.11): doanh nghiệp có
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
#> (Intercept)    0.0018 0.0114                 0.0021 0.2791
#> fcf           -0.0001 0.0004                -0.0001 0.0006
#> roa            0.0001 0.0006                 0.0001 0.0039
#> size          -0.0032 0.0043                -0.0032 0.0046
#> invMillsRatio      NA     NA                -0.0002 0.1953
#>               Heckman, no exclusion     se
#> (Intercept)                  0.0381 0.5062
#> fcf                         -0.0002 0.0009
#> roa                         -0.0004 0.0071
#> size                        -0.0028 0.0068
#> invMillsRatio               -0.0254 0.3541
```

Lennox, Francis và Wang (2012) đề nghị báo cáo tương quan giữa tỷ số
Mills nghịch đảo và các đặc điểm trong nhóm tăng cổ tức, cùng hệ số
phóng đại phương sai (VIF) của nó:

``` r

imr <- heck_room$invMillsRatio[p$announce]
x_raise <- p[p$announce, c("fcf", "roa", "size")]
round(stats::cor(imr, x_raise), 2)
#>        fcf   roa size
#> [1,] -0.56 -0.84 0.12
vif_imr <- 1 / (1 - summary(stats::lm(imr ~ fcf + roa + size + factor(year), p[p$announce, ]))$r.squared)
round(vif_imr, 1)
#> [1] 94.4
```

Tỷ số Mills nghịch đảo gần như là một hàm của khả năng sinh lời: hệ số
tương quan giữa hai biến trong nhóm tăng cổ tức là -0.84, và VIF là
94.4, vượt ngưỡng thông thường là 10. Với điều kiện loại trừ yếu như
vậy, ước lượng hai bước không tách được hiệu ứng lựa chọn khỏi tác động
của các đặc điểm, và không đáng tin cậy. Hệ số của tỷ số Mills nghịch
đảo là -0.0002 với sai số chuẩn 0.1953 (p = 0.999). Điều mà dữ liệu thực
sự cho biết hẹp hơn. Không hệ số góc OLS nào trong nhóm tăng cổ tức có ý
nghĩa ở mức 5% (nhỏ nhất là p = 0.462), và các hệ số góc hai bước cũng
nhỏ tương tự, nên trong mẫu này phản ứng với việc tăng cổ tức không có
quan hệ với dòng tiền, khả năng sinh lời hay quy mô, dù có hiệu chỉnh
hay không. Sai số chuẩn của ước lượng hai bước coi các năm-doanh nghiệp
là độc lập, trong khi quyết định của một doanh nghiệp qua các năm liên
tiếp thì không. Tham số `method = "ml"` trong
[`sampleSelection::selection()`](https://rdrr.io/pkg/sampleSelection/man/selection.html)
cho ước lượng hợp lý cực đại. Một kiểm định mạnh hơn về mức trần pháp lý
cần nhiều năm-doanh nghiệp ở gần mức trần hơn so với số mà một mẫu 100
doanh nghiệp có được.

## 12. Giá trị tính bằng đồng và bằng đô la

CAR hai phiên 1% có giá trị nhỏ với doanh nghiệp nhỏ và lớn với doanh
nghiệp lớn.
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
chuyển lợi suất bất thường của mỗi sự kiện thành thay đổi tài sản của cổ
đông: lợi suất bất thường mua và nắm giữ (BHAR) trong (0, 1) nhân với
giá trị vốn hóa của doanh nghiệp vào phiên cuối cùng trước ngày thông
báo. Giá trị vốn hóa bằng giá giao dịch của phiên đó nhân với số cổ
phiếu đang lưu hành tại cuối năm tài chính trước, mà với doanh nghiệp
Việt Nam là vốn điều lệ chia cho mệnh giá 10 nghìn đồng. Cả giá lẫn vốn
điều lệ đều lấy từ DataCore.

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
#>  group     n   total  ci              mean   median top5 ew_ar vw_ar 
#>  All       295 -6.88T [ -55T, 41.3T]  -23.3B 2.08B  41%  0.66% -0.14%
#>  Decrease   73 -4.61T [-15.8T, 6.56T] -63.2B -527M  78%  0.16% -0.46%
#>  Increase   94 6.45T  [-27.3T, 40.2T] 68.6B  1.53B  76%  0.48% 0.41% 
#>  No change 128 -8.72T [-37.1T, 19.6T] -68.1B 3.57B  61%  1.08% -0.37%
#>   95% t intervals, standard errors clustered by date.
v_usd
#> <es_value> BHAR(0,1) x market value on day -1, in USD at 2025-01-01 prices
#>  group     n   total ci              mean   median top5 ew_ar vw_ar 
#>  All       295 -463M [-2.81B, 1.89B] -1.57M  108K  41%  0.66% -0.19%
#>  Decrease   73 -207M [-750M,  336M]  -2.84M -26.1K 78%  0.16% -0.43%
#>  Increase   94  278M [-1.42B, 1.97B] 2.96M  75.5K  78%  0.48% 0.37% 
#>  No change 128 -534M [-1.87B,  807M] -4.17M  182K  60%  1.08% -0.46%
#>   95% t intervals, standard errors clustered by date.
```

295 trong số 295 sự kiện có giá trị vốn hóa. Trong (0, 1), tính bằng đô
la theo giá năm 2025, tài sản cổ đông thay đổi 278 triệu USD với các
thông báo tăng cổ tức (khoảng tin cậy 95% từ -1,418 đến 1,974 triệu
USD), -534 triệu USD với các thông báo giữ nguyên và -207 triệu USD với
các thông báo giảm (từ -750 đến 336 triệu USD). Mọi khoảng tin cậy đều
chứa giá trị không. Năm sự kiện lớn nhất chiếm 41% tổng giá trị gộp, nên
một vài doanh nghiệp lớn quyết định các con số tổng, và sự kiện ở mức
trung vị có giá trị khoảng 108 nghìn USD. Lợi suất bất thường theo trọng
số bằng nhau của mọi sự kiện là 0.66% và theo trọng số vốn hóa là
-0.19%: đà tăng giá ở Mục 4 thuộc về các doanh nghiệp nhỏ hơn và gộp lại
chỉ tạo thêm ít tài sản. Quy đổi chỉ thay đổi đơn vị, không thay đổi kết
quả. Lợi suất theo trọng số vốn hóa là -0.14% tính bằng đồng và -0.19%
tính bằng đô la theo giá cố định, và hai con số chỉ có thể khác nhau vì
các sự kiện ở những năm khác nhau được quy đổi theo tỷ giá và mức giá
khác nhau.

Biểu đồ dưới đây xếp các sự kiện trong mỗi nhóm theo giá trị tuyệt đối
rồi cộng dồn, bắt đầu từ sự kiện lớn nhất. Riêng thông báo tăng cổ tức
lớn nhất làm tài sản cổ đông thay đổi -672 triệu USD, so với 278 triệu
USD của cả nhóm:

``` r

autoplot(v_usd) +
  facet_wrap(~ factor(group, levels = names(by_news$fits)), scales = "free") +
  labs(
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

## 13. Tóm tắt và lưu ý cho nghiên cứu của bạn

- Nhóm tăng và nhóm giảm không khác nhau: chênh lệch trong (0, 1) là
  0.33% (p = 0.568), và không cửa sổ nào phân biệt được hai nhóm. Trong
  mẫu này, giá cổ phiếu Việt Nam không xem thay đổi cổ tức là thông tin
  về lợi nhuận.
- Thay vào đó, giá tăng theo độ lớn của khoản cổ tức. Trong (-5, 3), mỗi
  điểm phần trăm tỷ suất cổ tức làm CAR tăng thêm 1.02%, một phần ba số
  sự kiện có tỷ suất cao nhất đạt 6.78%, và đà tăng đảo chiều sau ngày
  giao dịch không hưởng quyền. Hãy kiểm soát tỷ suất cổ tức trước khi
  xem thay đổi cổ tức là tín hiệu, và dùng cả những cửa sổ kéo dài qua
  ngày giao dịch không hưởng quyền.
- Tác động của tỷ suất cổ tức là áp lực giá. Nó xếp hạng 1 trên 113 cửa
  sổ của cùng các doanh nghiệp trong những ngày bình thường, dốc hơn ở
  doanh nghiệp nhỏ, và mức giảm sau ngày giao dịch không hưởng quyền đi
  theo khoản cổ tức. Cửa sổ ước lượng cho mỗi sự kiện sẵn một tập cửa sổ
  placebo, nên hãy kiểm định một cơ chế ứng viên với chúng trước khi xem
  nó là tin tức.
- Thông báo tăng cổ tức tạm ứng và đợt cuối có phản ứng như nhau, nên
  thời điểm ra quyết định không thể hiện trong phản ứng giá.
- Biên độ dao động giá có thể làm chậm một phần phản ứng, nên cần kiểm
  định (0, 1) và (0, 3) bên cạnh ngày 0, và báo cáo số sự kiện chạm biên
  độ.
- Doanh nghiệp Việt Nam chia cổ tức của một năm thành các đợt với độ lớn
  tùy ý. Hãy so sánh mỗi khoản chi trả với đợt tương ứng của năm tài
  chính trước, không phải với lần chi trả liền trước. Hãy báo cáo quy
  tắc đó và việc loại cổ tức bằng cổ phiếu công bố cùng lúc với cổ tức
  tiền mặt làm mẫu thay đổi ra sao.
- Kiểm tra cách điều chỉnh giá xử lý cổ tức tiền mặt trước khi nghiên
  cứu ngày giao dịch không hưởng quyền. Giá đóng cửa điều chỉnh của
  DataCore cho lợi suất tổng.
- CAR trung bình của nhóm tăng cổ tức không cần hiệu chỉnh cho việc tự
  chọn tăng cổ tức, nhưng hồi quy CAR theo đặc điểm doanh nghiệp thì
  cần. Quy định chỉ được trả cổ tức từ lợi nhuận giữ lại là một ứng viên
  cho điều kiện loại trừ, nhưng trong mẫu này nó quá yếu để sử dụng.
- Hãy đối chiếu lợi suất với biên độ hằng ngày. Lợi suất vượt biên độ là
  dữ liệu sai, thiếu một lần điều chỉnh, hoặc một ngày cổ phiếu giao
  dịch ở sàn khác. Hãy xác định sàn của mỗi doanh nghiệp vào ngày sự
  kiện từ các thông báo chuyển sàn, không phải từ sàn niêm yết hiện tại.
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

Brown, S. J., and Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.
<https://doi.org/10.1016/0304-405X(85)90042-X>

DeAngelo, H., DeAngelo, L., and Stulz, R. M. (2006). Dividend policy and
the earned/contributed capital mix: A test of the life-cycle theory.
*Journal of Financial Economics*, 81(2), 227-254.
<https://doi.org/10.1016/j.jfineco.2005.07.005>

Grullon, G., Michaely, R., and Swaminathan, B. (2002). Are dividend
changes a sign of firm maturity? *Journal of Business*, 75(3), 387-424.
<https://doi.org/10.1086/339889>

Hartzmark, S. M., and Solomon, D. H. (2013). The dividend month premium.
*Journal of Financial Economics*, 109(3), 640-660.
<https://doi.org/10.1016/j.jfineco.2013.02.015>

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
