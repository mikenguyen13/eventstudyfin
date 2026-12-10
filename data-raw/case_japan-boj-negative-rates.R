# Data for vignettes/articles/japan-boj-negative-rates.Rmd: daily returns
# of large stocks on the Tokyo Stock Exchange, the Nikkei 225 and a TOPIX
# ETF around two Bank of Japan decisions, the adoption of negative interest
# rates (29 January 2016) and their end (19 March 2024). Yahoo Finance
# through es_source_yahoo() (quantmod). Free, no account. Saves
# the file the article reads, vignettes/articles/data/japan-boj-negative-rates.rds.
#
# Run from the package root:
#   Rscript data-raw/case_japan-boj-negative-rates.R
library(eventstudyfin)
cache <- file.path(es_cache_dir(), "japan-boj-negative-rates")

# Large stocks listed under the same code in 2015 and 2024. Groups are our
# own, by main business. Banks whose code changed when they formed a holding
# company (Shizuoka, Iyo, Kyoto) or merged (Yokohama) are not on Yahoo under
# their 2016 codes and are left out.
firms <- read.csv(text = "
firm,name,group
8306,Mitsubishi UFJ Financial Group,Banks
8316,Sumitomo Mitsui Financial Group,Banks
8411,Mizuho Financial Group,Banks
8308,Resona Holdings,Banks
8309,Sumitomo Mitsui Trust Holdings,Banks
8331,Chiba Bank,Banks
8354,Fukuoka Financial Group,Banks
8334,Gunma Bank,Banks
8359,Hachijuni Bank,Banks
8366,Shiga Bank,Banks
8377,Hokuhoku Financial Group,Banks
8418,Yamaguchi Financial Group,Banks
8381,San-in Godo Bank,Banks
8304,Aozora Bank,Banks
8410,Seven Bank,Banks
7182,Japan Post Bank,Banks
8766,Tokio Marine Holdings,Insurers
8725,MS&AD Insurance Group,Insurers
8630,Sompo Holdings,Insurers
8750,Dai-ichi Life Holdings,Insurers
8795,T&D Holdings,Insurers
7181,Japan Post Insurance,Insurers
8604,Nomura Holdings,Other financials
8601,Daiwa Securities Group,Other financials
8591,ORIX,Other financials
8473,SBI Holdings,Other financials
8801,Mitsui Fudosan,Real estate
8802,Mitsubishi Estate,Real estate
8830,Sumitomo Realty and Development,Real estate
3289,Tokyu Fudosan Holdings,Real estate
3231,Nomura Real Estate Holdings,Real estate
3003,Hulic,Real estate
8804,Tokyo Tatemono,Real estate
1878,Daito Trust Construction,Real estate
7203,Toyota Motor,Others
7267,Honda Motor,Others
6758,Sony,Others
6501,Hitachi,Others
6954,Fanuc,Others
6861,Keyence,Others
4063,Shin-Etsu Chemical,Others
8058,Mitsubishi Corporation,Others
8031,Mitsui and Co,Others
9432,Nippon Telegraph and Telephone,Others
9433,KDDI,Others
9984,SoftBank Group,Others
4502,Takeda Pharmaceutical,Others
2914,Japan Tobacco,Others
9020,East Japan Railway,Others
9501,Tokyo Electric Power,Others
9503,Kansai Electric Power,Others
3382,Seven and i Holdings,Others
9983,Fast Retailing,Others
6098,Recruit Holdings,Others
", colClasses = "character")

# One Yahoo source for the Tokyo Stock Exchange: it adds the ".T" suffix
# and uses the exchange's index, the Nikkei 225. buffer_days covers a year
# of estimation data before each decision.
events <- data.frame(event_date = as.Date(c("2016-01-29", "2024-03-19")))
src <- es_source_yahoo(exchange = "XTKS", buffer_days = 420, cache = cache)
got <- src$fetch(events = merge(firms["firm"], events, by = NULL))
# A TOPIX ETF (NEXT FUNDS TOPIX, 1306) stands in for TOPIX, which Yahoo
# does not carry
topix <- es_source_yahoo(market = "1306.T", exchange = "XTKS", buffer_days = 420, cache = cache)$fetch(
  events = data.frame(firm = "7203", event_date = events$event_date)
)

# Keep about fourteen months before and two months after each decision
keep <- function(x) {
  in_2016 <- x$date >= as.Date("2014-12-01") & x$date <= as.Date("2016-03-31")
  in_2024 <- x$date >= as.Date("2023-01-04") & x$date <= as.Date("2024-05-31")
  x[in_2016 | in_2024, , drop = FALSE]
}
returns <- keep(got$returns)
rownames(returns) <- NULL
market <- keep(merge(
  setNames(got$market_data, c("date", "nikkei")),
  setNames(topix$market_data, c("date", "topix")),
  by = "date", all = TRUE
))

saveRDS(
  list(firms = firms, returns = returns, market = market),
  "vignettes/articles/data/japan-boj-negative-rates.rds",
  compress = "xz"
)
