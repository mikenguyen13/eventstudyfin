# Data for the article "South Korea event study: martial law and the
# impeachment votes of December 2024". Prices come from Yahoo Finance
# through es_source_yahoo() (quantmod) and need no account. Saves
# the file the article reads, vignettes/articles/data/korea-martial-law.rds.
library(eventstudyfin)
cache <- es_cache_dir()
from <- as.Date("2023-10-01")
to <- as.Date("2025-01-31")

# Twenty large firms of each board, by market value in late 2024
kospi <- data.frame(
  firm = c(
    "005930", "000660", "373220", "207940", "005380", "000270", "068270", "105560", "055550",
    "086790", "005490", "035420", "035720", "012450", "028260", "012330", "006400", "051910",
    "032830", "033780"
  ),
  name = c(
    "Samsung Electronics", "SK hynix", "LG Energy Solution", "Samsung Biologics", "Hyundai Motor",
    "Kia", "Celltrion", "KB Financial", "Shinhan Financial", "Hana Financial", "POSCO Holdings",
    "NAVER", "Kakao", "Hanwha Aerospace", "Samsung C&T", "Hyundai Mobis", "Samsung SDI", "LG Chem",
    "Samsung Life", "KT&G"
  )
)
kosdaq <- data.frame(
  firm = c(
    "196170", "247540", "086520", "028300", "141080", "348370", "214150", "000250", "403870",
    "277810", "058470", "263750", "035900", "145020", "068760", "293490", "140860", "039030",
    "257720", "214450"
  ),
  name = c(
    "Alteogen", "EcoPro BM", "EcoPro", "HLB", "LigaChem Biosciences", "Enchem", "Classys",
    "Sam Chun Dang Pharm", "HPSP", "Rainbow Robotics", "Leeno Industrial", "Pearl Abyss",
    "JYP Entertainment", "Hugel", "Celltrion Pharm", "Kakao Games", "Park Systems", "EO Technics",
    "Silicon2", "PharmaResearch"
  )
)
kospi$board <- "KOSPI"
kosdaq$board <- "KOSDAQ"
firms <- rbind(kospi, kosdaq)

# Three events, each priced first on the Monday or Wednesday given here
events <- merge(firms, data.frame(
  event = c("Martial law", "Failed vote", "Impeachment"),
  event_date = as.Date(c("2024-12-04", "2024-12-09", "2024-12-16"))
))

# KOSDAQ stocks carry Yahoo's .KQ suffix and the KOSDAQ index, which the
# XKRX profile (KOSPI, .KS) does not, so they get a profile of their own
xkos <- es_exchange_profile("XKOS", "KOSDAQ", "KR", "KRW", "Asia/Seoul",
  open = "09:00", close = "15:30", yahoo_index = "^KQ11", yahoo_suffix = ".KQ"
)
got <- list(
  KOSPI = es_source_yahoo(exchange = "XKRX", cache = cache)$fetch(events = events[events$board == "KOSPI", ]),
  KOSDAQ = es_source_yahoo(exchange = xkos, cache = cache)$fetch(events = events[events$board == "KOSDAQ", ])
)
keep <- function(x) x[x$date >= from & x$date <= to, , drop = FALSE]
returns <- keep(rbind(got$KOSPI$returns, got$KOSDAQ$returns))
indices <- keep(merge(
  stats::setNames(got$KOSPI$market_data, c("date", "kospi")),
  stats::setNames(got$KOSDAQ$market_data, c("date", "kosdaq")),
  by = "date", all = TRUE
))

rownames(returns) <- rownames(events) <- NULL
saveRDS(
  list(events = events, returns = returns, indices = indices),
  "vignettes/articles/data/korea-martial-law.rds",
  compress = "xz"
)
