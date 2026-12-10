# Data for vignettes/articles/china-trade-war.Rmd: daily prices of large
# A shares on the Shanghai and Shenzhen stock exchanges and the two exchange
# indices, February 2017 to October 2018, from Yahoo Finance through
# quantmod. Free, no account. Saves vignettes/articles/data/china-trade-war.rds.
#
# Run from the package root:
#   Rscript data-raw/case_china-trade-war.R
library(eventstudyfin)
cache <- file.path(es_cache_dir(), "china-trade-war")
dir.create(cache, recursive = TRUE, showWarnings = FALSE)
from <- as.Date("2017-02-15") # 250 trading days before the first event, and some
to <- as.Date("2018-10-12") # ten trading days after the last

# Large A shares listed before 2017, by six-digit code. The sector is our own
# classification from each company's main business, not an official one.
# Haitong Securities (600837), which has since merged into Guotai Junan
# (now Guotai Haitong), is no longer on Yahoo and is left out.
firms <- read.csv(text = "
firm,name,sector
600000,Shanghai Pudong Development Bank,Banks
600015,Hua Xia Bank,Banks
600016,China Minsheng Bank,Banks
600036,China Merchants Bank,Banks
601009,Bank of Nanjing,Banks
601166,Industrial Bank,Banks
601169,Bank of Beijing,Banks
601288,Agricultural Bank of China,Banks
601328,Bank of Communications,Banks
601398,Industrial and Commercial Bank of China,Banks
601818,China Everbright Bank,Banks
601939,China Construction Bank,Banks
601988,Bank of China,Banks
601998,China CITIC Bank,Banks
000001,Ping An Bank,Banks
002142,Bank of Ningbo,Banks
600030,CITIC Securities,Insurers and brokers
600999,China Merchants Securities,Insurers and brokers
601211,Guotai Junan Securities,Insurers and brokers
601688,Huatai Securities,Insurers and brokers
000166,Shenwan Hongyuan,Insurers and brokers
000776,GF Securities,Insurers and brokers
300059,East Money Information,Insurers and brokers
601318,Ping An Insurance,Insurers and brokers
601336,New China Life Insurance,Insurers and brokers
601601,China Pacific Insurance,Insurers and brokers
601628,China Life Insurance,Insurers and brokers
600048,Poly Real Estate,Property and construction
600340,China Fortune Land Development,Property and construction
600383,Gemdale,Property and construction
600606,Greenland Holdings,Property and construction
601186,China Railway Construction,Property and construction
601390,China Railway Group,Property and construction
601668,China State Construction Engineering,Property and construction
601800,China Communications Construction,Property and construction
000002,China Vanke,Property and construction
000069,Overseas Chinese Town,Property and construction
001979,China Merchants Shekou,Property and construction
600019,Baoshan Iron and Steel,Energy and materials
600028,Sinopec,Energy and materials
600111,China Northern Rare Earth,Energy and materials
600309,Wanhua Chemical,Energy and materials
600362,Jiangxi Copper,Energy and materials
600585,Anhui Conch Cement,Energy and materials
601088,China Shenhua Energy,Energy and materials
601225,Shaanxi Coal Industry,Energy and materials
601600,Aluminum Corporation of China,Energy and materials
601857,PetroChina,Energy and materials
601899,Zijin Mining,Energy and materials
000786,Beijing New Building Materials,Energy and materials
002001,Zhejiang NHU,Energy and materials
002271,Oriental Yuhong,Energy and materials
002460,Ganfeng Lithium,Energy and materials
002466,Tianqi Lithium,Energy and materials
600009,Shanghai International Airport,Transport and utilities
600011,Huaneng Power International,Transport and utilities
600018,Shanghai International Port,Transport and utilities
600029,China Southern Airlines,Transport and utilities
600050,China United Network Communications,Transport and utilities
600115,China Eastern Airlines,Transport and utilities
600900,China Yangtze Power,Transport and utilities
601006,Daqin Railway,Transport and utilities
601111,Air China,Transport and utilities
601919,COSCO Shipping Holdings,Transport and utilities
601985,China National Nuclear Power,Transport and utilities
002352,S.F. Holding,Transport and utilities
600031,Sany Heavy Industry,Machinery and autos
600066,Yutong Bus,Machinery and autos
600104,SAIC Motor,Machinery and autos
600660,Fuyao Glass,Machinery and autos
600741,Huayu Automotive Systems,Machinery and autos
600893,AECC Aviation Power,Machinery and autos
601012,LONGi Green Energy,Machinery and autos
601633,Great Wall Motor,Machinery and autos
601727,Shanghai Electric,Machinery and autos
601766,CRRC,Machinery and autos
000157,Zoomlion,Machinery and autos
000338,Weichai Power,Machinery and autos
000425,XCMG,Machinery and autos
000625,Changan Automobile,Machinery and autos
002008,Han's Laser,Machinery and autos
002594,BYD,Machinery and autos
300124,Inovance Technology,Machinery and autos
600703,Sanan Optoelectronics,Electronics and appliances
600690,Qingdao Haier,Electronics and appliances
000063,ZTE,Electronics and appliances
000100,TCL,Electronics and appliances
000333,Midea Group,Electronics and appliances
000651,Gree Electric Appliances,Electronics and appliances
000725,BOE Technology,Electronics and appliances
000977,Inspur Electronic Information,Electronics and appliances
002050,Zhejiang Sanhua,Electronics and appliances
002236,Dahua Technology,Electronics and appliances
002241,GoerTek,Electronics and appliances
002415,Hikvision,Electronics and appliances
002456,O-film Tech,Electronics and appliances
002475,Luxshare Precision,Electronics and appliances
300408,Chaozhou Three-Circle,Electronics and appliances
600519,Kweichow Moutai,Consumer and health
600887,Inner Mongolia Yili,Consumer and health
600809,Shanxi Xinghuacun Fen Wine,Consumer and health
601888,China International Travel Service,Consumer and health
000858,Wuliangye Yibin,Consumer and health
000568,Luzhou Laojiao,Consumer and health
002304,Jiangsu Yanghe Brewery,Consumer and health
000895,Henan Shuanghui Investment,Consumer and health
002714,Muyuan Foodstuff,Consumer and health
300498,Wens Foodstuff,Consumer and health
002024,Suning.com,Consumer and health
002027,Focus Media,Consumer and health
600276,Jiangsu Hengrui Medicine,Consumer and health
600196,Shanghai Fosun Pharmaceutical,Consumer and health
600436,Zhangzhou Pientzehuang,Consumer and health
000538,Yunnan Baiyao,Consumer and health
000963,Huadong Medicine,Consumer and health
300015,Aier Eye Hospital,Consumer and health
300003,Lepu Medical,Consumer and health
", colClasses = "character")
# Shanghai codes start with 6, Shenzhen codes with 0 or 3 (300: ChiNext)
firms$exchange <- ifelse(startsWith(firms$firm, "6"), "XSHG", "XSHE")
firms$board <- ifelse(startsWith(firms$firm, "300"), "ChiNext", "main")

# Open, high, low, close, volume and adjusted close, one symbol at a time
ohlcv <- function(symbol) {
  path <- file.path(cache, paste0(symbol, ".rds"))
  if (file.exists(path)) {
    return(readRDS(path))
  }
  Sys.sleep(1) # gently: Yahoo throttles bursts
  x <- tryCatch(quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to + 1, auto.assign = FALSE),
    error = function(e) NULL
  )
  if (is.null(x)) {
    return(NULL)
  }
  cols <- c("open", "high", "low", "close", "volume", "adjusted")
  x <- data.frame(date = as.Date(zoo::index(x)), setNames(as.data.frame(x), cols))
  saveRDS(x, path)
  x
}

suffix <- vapply(firms$exchange, function(m) es_exchange(m)$yahoo_suffix, "")
prices <- do.call(rbind, lapply(seq_len(nrow(firms)), function(i) {
  p <- ohlcv(paste0(firms$firm[i], suffix[i]))
  if (is.null(p)) {
    message("Not on Yahoo: ", firms$firm[i], " ", firms$name[i])
    return(NULL)
  }
  p <- p[!is.na(p$adjusted), ]
  data.frame(
    firm = firms$firm[i], date = p$date[-1],
    ret = p$adjusted[-1] / p$adjusted[-nrow(p)] - 1,
    # millions of shares, rounded up so that any trade stays above zero
    volume = as.integer(ceiling(p$volume[-1] / 1e6)),
    # one price all day: the stock opened and stayed at its close
    one_price = p$high[-1] == p$low[-1]
  )
}))
prices <- prices[prices$date >= from & prices$date <= to, ]
rownames(prices) <- NULL

# Yahoo lacks the Shenzhen index on two trading days of 2017. Its return
# that day and the next stay missing, so neither enters the calendar.
index <- function(m) {
  p <- ohlcv(es_exchange(m)$yahoo_index)
  setNames(data.frame(p$date[-1], p$adjusted[-1] / p$adjusted[-nrow(p)] - 1), c("date", m))
}
indices <- merge(index("XSHG"), index("XSHE"), by = "date", all = TRUE)
indices <- indices[indices$date >= from & indices$date <= to, ]

# ZTE's H shares in Hong Kong, which has no daily price limit, around the
# A and H shares' common trading halt of April to June 2018
zte_h <- ohlcv(paste0("0763", es_exchange("XHKG")$yahoo_suffix))
zte_h <- zte_h[zte_h$date >= as.Date("2018-04-02") & zte_h$date <= as.Date("2018-07-13"), c("date", "close", "volume")]

saveRDS(
  list(firms = firms, prices = prices, indices = indices, zte_h = zte_h),
  "vignettes/articles/data/china-trade-war.rds",
  compress = "xz"
)
