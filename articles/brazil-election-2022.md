# Brazil event study: state-controlled firms and the 2022 presidential election

**Abstract.** Brazil’s 2022 presidential election had two rounds that
surprised the market in opposite directions. In the first round, on 2
October, Jair Bolsonaro did far better than the polls predicted. In the
runoff, on 30 October, Luiz Inácio Lula da Silva won. With daily Yahoo
Finance prices for 60 large stocks on B3, the São Paulo exchange, this
case study asks whether the owner of a firm decided how it reacted. On
the Monday after the runoff, the four firms controlled by the federal
government, such as Petrobras and Banco do Brasil, lost 4.0% against the
Ibovespa while private firms gained 1.8%. Net of the average gap between
the raw returns of the same firms on 199 earlier days, the federal gap
is 6.1 percentage points and larger than on any of those days (placebo p
= 0.005), which settles a disagreement among tests that treat four firms
as independent. Firms owned by state governments, which answer to
governors elected on the same ballots, moved on the other day. They beat
private firms by 5.1 points after the first round (p = 0.005). After the
runoff they trailed private firms by 2.3 points on the day (p = 0.035),
a gap gone by the next session. The two rounds are not mirror images,
though. The first round barely moved the federal firms, and a firm’s
reaction to it does not predict its reaction to the runoff (correlation
-0.05). Along the way the page handles Sunday elections, two rounds four
weeks apart, the choice of share class, and an index that contains the
treated firms.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
pct <- function(v, digits = 1) sprintf(paste0("%.", digits, "f%%"), 100 * v)
```

## 1. The election

Brazil votes on Sundays. In the first round, on 2 October 2022, Lula won
48.4% of the valid votes and the incumbent Bolsonaro 43.2% (Tribunal
Superior Eleitoral 2022). The final polls of Datafolha and Ipec, two of
the most followed pollsters, had put Bolsonaro at 36% and 37% of the
valid votes (Bloomberg 2022). Since no candidate passed 50%, the two met
again on Sunday 30 October, and Lula won with 50.9% against 49.1%. The
electoral court declared the result that evening. Day 0 is therefore the
Monday after each vote: 3 October and 31 October.

The same ballots elected state governors. In São Paulo, Tarcísio de
Freitas, a former minister in Bolsonaro’s government, finished first
with 42.3% against 35.7% for Fernando Haddad of Lula’s party, and won
the runoff. Minas Gerais and Paraná re-elected their governors in the
first round. These three states control five of the firms in the sample:
the water companies Sabesp, Copasa and Sanepar and the power companies
Cemig and Copel.

Pantzalis, Stangeland and Turtle (2000) find abnormal index returns
around national elections in many countries, and Białkowski, Gottschalk
and Wisniewski (2008) find that index volatility rises around them.
Musacchio and Lazzarini (2014) study the Brazilian state as the
controlling or minority owner of listed firms, with Petrobras and Banco
do Brasil among their main cases. The question here is narrower. If
investors expected a Lula government to run the firms it controls with
less weight on minority shareholders, then news that raised his chances
should lower the value of federally controlled firms relative to private
ones, and news that lowered his chances should raise it. We found no
peer-reviewed event study of the 2022 election in Crossref.

## 2. Data

| Data | Source | How |
|----|----|----|
| Daily adjusted closes, 60 B3 stocks and PETR3 | Yahoo Finance (`.SA` tickers) | `es_source_yahoo(exchange = "BVMF")` |
| Ibovespa | Yahoo Finance (`^BVSP`) | the same call |

The sample is 60 large B3 firms of 2022 that Yahoo still carries, one
share class each. Control is coded as of October 2022. Four firms were
controlled by the federal government: Petrobras and Banco do Brasil
directly, BB Seguridade through Banco do Brasil and Caixa Seguridade
through the federal bank Caixa. Six were controlled by state
governments. Eletrobras is coded as private: a share offering in June
2022 cut the federal government below half of the voting shares. Copel
(privatized in 2023) and Sabesp (later) were still state-controlled. The
script `data-raw/case_brazil-election-2022.R` downloads everything and
saves the file this article reads:

``` r

# Data for the article "Brazil event study: state-controlled firms and the
# 2022 presidential election". Daily prices of large B3 stocks and the
# Ibovespa come from Yahoo Finance through es_source_yahoo() (quantmod).
# Nothing needs an account. Run from the package root. Saves
# vignettes/articles/data/brazil-election-2022.rds.
library(eventstudyfin)
from <- as.Date("2021-08-01") # a year of estimation data before October 2022
to <- as.Date("2022-12-30")

# Large B3 firms of 2022 that Yahoo still carries, by their current tickers
# (CCR is now Motiva, Embraer trades as EMBJ3, Eletrobras is now Axia).
# Control is the controlling shareholder in October 2022: the federal
# government (directly or through Banco do Brasil and Caixa), a state
# government, or private. Eletrobras stopped being federally controlled when
# its share offering of June 2022 diluted the government below half of the
# votes. One share class per firm: Petrobras's common shares (PETR3) are kept
# apart, to compare with its preferred shares (PETR4).
firms <- read.csv(text = "
firm,name,control,sector
PETR4,Petrobras,Federal,Oil and fuel
BBAS3,Banco do Brasil,Federal,Financial
BBSE3,BB Seguridade,Federal,Financial
CXSE3,Caixa Seguridade,Federal,Financial
SBSP3,Sabesp (Sao Paulo),State,Utility
CMIG4,Cemig (Minas Gerais),State,Utility
CPLE3,Copel (Parana),State,Utility
SAPR11,Sanepar (Parana),State,Utility
CSMG3,Copasa (Minas Gerais),State,Utility
BRSR6,Banrisul (Rio Grande do Sul),State,Financial
AXIA3,Eletrobras (now Axia),Private,Utility
EQTL3,Equatorial,Private,Utility
EGIE3,Engie Brasil,Private,Utility
TAEE11,Taesa,Private,Utility
ENGI11,Energisa,Private,Utility
ENEV3,Eneva,Private,Utility
ITUB4,Itau Unibanco,Private,Financial
BBDC4,Bradesco,Private,Financial
SANB11,Santander Brasil,Private,Financial
BPAC11,BTG Pactual,Private,Financial
B3SA3,B3,Private,Financial
PRIO3,PetroRio,Private,Oil and fuel
VBBR3,Vibra Energia,Private,Oil and fuel
UGPA3,Ultrapar,Private,Oil and fuel
CSAN3,Cosan,Private,Oil and fuel
VALE3,Vale,Private,Other
ABEV3,Ambev,Private,Other
WEGE3,WEG,Private,Other
RENT3,Localiza,Private,Other
SUZB3,Suzano,Private,Other
RDOR3,Rede D'Or,Private,Other
RADL3,Raia Drogasil,Private,Other
GGBR4,Gerdau,Private,Other
LREN3,Lojas Renner,Private,Other
HAPV3,Hapvida,Private,Other
RAIL3,Rumo,Private,Other
KLBN11,Klabin,Private,Other
MOTV3,CCR (now Motiva),Private,Other
TOTS3,Totvs,Private,Other
EMBJ3,Embraer,Private,Other
CSNA3,CSN,Private,Other
MGLU3,Magazine Luiza,Private,Other
HYPE3,Hypera,Private,Other
CMIN3,CSN Mineracao,Private,Other
USIM5,Usiminas,Private,Other
ASAI3,Assai,Private,Other
CYRE3,Cyrela,Private,Other
MULT3,Multiplan,Private,Other
SLCE3,SLC Agricola,Private,Other
TIMS3,TIM Brasil,Private,Other
VIVT3,Telefonica Brasil,Private,Other
SMTO3,Sao Martinho,Private,Other
BEEF3,Minerva,Private,Other
YDUQ3,Yduqs,Private,Other
COGN3,Cogna,Private,Other
EZTC3,EZTec,Private,Other
MRVE3,MRV,Private,Other
DXCO3,Dexco,Private,Other
FLRY3,Fleury,Private,Other
ECOR3,EcoRodovias,Private,Other
")

# es_source_yahoo() adds the B3 suffix (PETR4 -> PETR4.SA) and uses the
# Ibovespa as the market. Its downloader is replaced only to wait a second
# between requests.
gently <- function(symbol, from, to) {
  Sys.sleep(1)
  p <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to, auto.assign = FALSE)
  data.frame(date = as.Date(zoo::index(p)), adjusted = as.numeric(quantmod::Ad(p)))
}
src <- es_source_yahoo(exchange = "BVMF", get = gently, cache = es_cache_dir())
got <- src$fetch(events = data.frame(firm = c(firms$firm, "PETR3"), event_date = as.Date("2022-10-02")))
keep <- function(x) x[x$date >= from & x$date <= to, , drop = FALSE]
returns <- keep(got$returns)
market <- keep(stats::setNames(got$market_data, c("date", "ibovespa")))

rownames(returns) <- rownames(market) <- NULL
saveRDS(
  list(firms = firms, returns = returns, market = market),
  "vignettes/articles/data/brazil-election-2022.rds",
  compress = "xz"
)
```

``` r

x <- readRDS("data/brazil-election-2022.rds")
table(x$firms$sector, x$firms$control)
#>               
#>                Federal Private State
#>   Financial          3       5     1
#>   Oil and fuel       1       4     0
#>   Other              0      35     0
#>   Utility            0       6     5
x$firms[x$firms$control != "Private", c("firm", "name", "control")]
#>      firm                         name control
#> 1   PETR4                    Petrobras Federal
#> 2   BBAS3              Banco do Brasil Federal
#> 3   BBSE3                BB Seguridade Federal
#> 4   CXSE3             Caixa Seguridade Federal
#> 5   SBSP3           Sabesp (Sao Paulo)   State
#> 6   CMIG4         Cemig (Minas Gerais)   State
#> 7   CPLE3               Copel (Parana)   State
#> 8  SAPR11             Sanepar (Parana)   State
#> 9   CSMG3        Copasa (Minas Gerais)   State
#> 10  BRSR6 Banrisul (Rio Grande do Sul)   State
```

## 3. What makes B3 different

``` r

b3 <- es_exchange("BVMF")
b3
#> <es_exchange> BVMF (B3): B3 S.A. - Brasil, Bolsa, Balcao
#>   BR, BRL, America/Sao_Paulo, 10:00-18:00 local
#>   Settlement T+2; price limit none
#>   Index: Ibovespa
#>   Yahoo: index ^BVSP, suffix ".SA"
b3$settlement
#>         from days
#> 1 2019-05-27    2
```

The profile gives today’s rules. Under the current schedule, trading
runs from 10:00 to 18:00 São Paulo time while the United States is on
standard time and ends an hour earlier while it is on daylight saving
time. The profile does not cover earlier schedules, so check the close
in force on your event dates. Both votes here fell on Sundays, so the
close does not matter. Settlement moved from T+3 to T+2 on 27 May 2019.
Prices are in reais, and with every firm on one exchange no currency
conversion is needed.

B3 has no daily price limit on stocks. Instead, a circuit breaker halts
trading when the Ibovespa falls 10%, 15% or 20% from the previous close.
The index’s largest daily fall in this sample was 3.8%, so no halt cuts
a window short.

The digits at the end of a B3 ticker give the share class: 3 for common
shares (ON, with votes), 4 for preferred shares (PN, no vote, priority
in dividends), 5 and 6 for further preferred classes, and 11 for units
that bundle both. The federal government controls Petrobras through a
majority of its common shares (PETR3), and its preferred shares (PETR4)
carry no vote. A study of control has to pick a class. The sample uses
PETR4, and Section 7.2 compares the two.

### 3.1 Holidays

Two national holidays fall inside the windows: Our Lady of Aparecida on
Wednesday 12 October and All Souls’ Day on Wednesday 2 November. Unlike
some exchanges, Yahoo has no rows for B3 holidays, so the weekdays
missing from the data are exactly these:

``` r

days <- seq(as.Date("2022-09-26"), as.Date("2022-11-07"), by = "day")
days[!days %in% x$market$date & !format(days, "%u") %in% c("6", "7")]
#> [1] "2022-10-12" "2022-11-02"
es_check_calendar(x$market$date, market = x$market$ibovespa)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
```

## 4. The event study

Before any model, the raw prices. Each series below is set to 100 at the
close of Friday 30 September, the last close before the first round:

``` r

lvl <- function(r, series) {
  r <- r[r$date >= as.Date("2022-09-15") & r$date <= as.Date("2022-11-11"), ]
  r <- r[order(r$date), ]
  v <- cumprod(1 + r$ret)
  data.frame(date = r$date, series, value = 100 * v / v[r$date == as.Date("2022-09-30")])
}
firm_ret <- function(f) x$returns[x$returns$firm == f, ]
lev <- rbind(
  lvl(data.frame(date = x$market$date, ret = x$market$ibovespa), "Ibovespa"),
  lvl(firm_ret("PETR4"), "Petrobras (federal)"),
  lvl(firm_ret("BBAS3"), "Banco do Brasil (federal)"),
  lvl(firm_ret("SBSP3"), "Sabesp (São Paulo state)")
)
lev$series <- factor(lev$series, unique(lev$series))
ggplot(lev, aes(date, value, colour = series)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = as.Date(c("2022-10-02", "2022-10-30")), linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = c("grey30", "#1b7837", "#7fbf7b", "#e08214")) +
  labs(
    x = NULL, y = "Close of 30 September 2022 = 100", colour = NULL,
    title = "The Ibovespa and three government-controlled firms around the two rounds"
  ) +
  theme(legend.position = "bottom")
```

**The Ibovespa and three government-controlled firms around the two
rounds**  

Sabesp gained 16.9% on the Monday after the first round and was still
21.2% above its level of 30 September on the Monday after the runoff.
Petrobras rose as much as 26.6% above that level, on 21 October, and on
31 October closed just 0.03% above it. Both federal firms lost more from
their peak in the week before the runoff than on 31 October, a point
Section 7.3 returns to.

Each firm has two events, one per round. The event date is the Sunday of
the vote, and
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
moves an event on a non-trading day to the next session:

``` r

rounds <- c("First round" = "2022-10-02", "Runoff" = "2022-10-30")
ev <- do.call(rbind, lapply(names(rounds), function(r) {
  cbind(x$firms, round = r, event_date = as.Date(rounds[[r]]))
}))
ev$federal <- ev$control == "Federal"
ev$state_gov <- ev$control == "State"
d <- es_data(x$returns[x$returns$firm != "PETR3", ], ev,
  market_data = x$market, market = "ibovespa", exchange = "BVMF", event_window = c(-5, 5)
)
#> 60 kept events overlap another event of the same firm (see `$events$overlap`); 660 estimation-window returns in another event window were masked.
table(d$events$round, d$events$trading_date)
#>              
#>               2022-10-03 2022-10-31
#>   First round         60          0
#>   Runoff               0         60
```

The rounds are four weeks apart. The runoff’s estimation window, 240
trading days ending 11 days before day 0, contains the whole first-round
event window. With the default `overlap = "mask"`,
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
drops those 11 days from the runoff’s estimation, so the first-round
shock does not inflate the runoff’s variance estimate:

``` r

table(d$events$round, d$events$overlap)
#>              
#>               contaminated_estimation none
#>   First round                       0   60
#>   Runoff                           60    0
tapply(d$events$n_estimation, d$events$round, unique)
#> First round      Runoff 
#>         240         229
```

The market model uses the Ibovespa. The tests are the cross-sectional t
test, the standardized test of Boehmer, Musumeci and Poulsen (1991) and
its correction for cross-correlation by Kolari and Pynnonen (2010),
which matters here because every firm shares the same event day:

``` r

fit <- es_fit(d, "market")
by_round <- es_split(fit, by = "round", test = c("t", "bmp", "kp"), window = list(c(-5, -1), c(0, 0), c(0, 1)))
es_table(by_round)
#>  Group       Window  N  CAAR (%) Median (%) % positive t       BMP t    KP t  
#>  First round (-5,-1) 60 -1.578   -1.566     33.3       -2.49** -3.09*** -1.46 
#>  First round (0,0)   60 0.022    -0.077     46.7       0.05    1.19     0.56  
#>  First round (0,1)   60 -0.245   -0.224     46.7       -0.55   -0.03    -0.01 
#>  Runoff      (-5,-1) 60 3.651    2.847      80.0       4.43*** 4.42***  2.09**
#>  Runoff      (0,0)   60 1.223    1.540      71.7       3.28*** 3.15***  1.49  
#>  Runoff      (0,1)   60 1.812    1.464      75.0       4.02*** 3.78***  1.78* 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
first <- by_round$fits[["First round"]]
runoff <- by_round$fits[["Runoff"]]
```

After the first round the average firm did not move against the market.
After the runoff it rose 1.2% on day 0 and 3.7% over the five days
before, significant with the t and BMP tests but not on day 0 once the
Kolari-Pynnonen test allows for the firms’ common shocks. A positive
average is what one expects when a few heavy index members fall: the
Ibovespa is a weighted average of these same firms, so when Petrobras
and Banco do Brasil drop, the index drops with them and the typical firm
beats it. The question is which firms moved, and the average hides it.
The runoff clock skips the holiday, so day +2 is 3 November:

``` r

ar2 <- es_ar(runoff)
unique(ar2[ar2$event_time %in% 0:3, c("event_time", "date")])
#> # A tibble: 4 × 2
#>   event_time date      
#>        <int> <date>    
#> 1          0 2022-10-31
#> 2          1 2022-11-01
#> 3          2 2022-11-03
#> 4          3 2022-11-04
```

On 3 October the Ibovespa rose 5.5%, its largest gain of the sample.
Petrobras preferred shares rose 8.0% and Banco do Brasil 7.6%, but
against the market the four federal firms gained only 0.8% on average.
The firms of the state governments gained 6.1%, and private firms lost
0.8%. On 31 October the order flipped. Petrobras fell 8.5% while the
index rose 1.3%. Federal firms lost 4.0% against the market, private
firms gained 1.8%, and state firms did not move (-0.02%). The paths by
control group:

``` r

ar <- rbind(es_ar(first), es_ar(runoff))
ar <- merge(ar[ar$window == "event", c("event_id", "event_time", "ar")], d$events[c("event_id", "round", "control")])
path <- aggregate(ar ~ round + control + event_time, ar, mean)
path <- path[order(path$round, path$control, path$event_time), ]
path$caar <- ave(path$ar, path$round, path$control, FUN = cumsum)
ggplot(path, aes(event_time, 100 * caar, colour = control)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  geom_point() +
  facet_wrap(~round) +
  scale_x_continuous(breaks = -5:5) +
  scale_colour_manual(values = c(Federal = "#1b7837", State = "#e08214", Private = "#5e5e9e")) +
  labs(
    x = "Trading days from the Monday after the vote", y = "CAAR from day -5 (%)", colour = NULL,
    title = "B3 stocks by controlling shareholder, Brazil's 2022 election"
  ) +
  theme(legend.position = "bottom")
```

**B3 stocks by controlling shareholder, Brazil's 2022 election**  

The first round is not the mirror image of the runoff for federal firms.
They lost 5.0% against the market in the five days before the first
round, gained little on day 0 and fell again on day +1. The first-round
surprise shows clearly only in the state firms.

## 5. State control in the cross-section

[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
regresses each event’s CAR on characteristics from the event table. The
dummies `federal` and `state_gov` were put in `ev`, so they are carried
along, and private firms are the base. Each round gets three regressions
of the day 0 abnormal return: the two dummies, the dummies within
sectors, and the same with weighted least squares, which weights each
firm by the inverse variance of its CAR (Karafiath 1994). Standard
errors are HC3 (MacKinnon and White 1985). R1 is the first round and R2
the runoff:

``` r

spec <- list(car ~ federal + state_gov, car ~ federal + state_gov + sector)
cs <- c(
  lapply(spec, function(f) es_cross_section(first, f, window = c(0, 0))),
  list(es_cross_section(first, spec[[2]], window = c(0, 0), weights = "wls")),
  lapply(spec, function(f) es_cross_section(runoff, f, window = c(0, 0))),
  list(es_cross_section(runoff, spec[[2]], window = c(0, 0), weights = "wls"))
)
names(cs) <- paste(rep(c("R1", "R2"), each = 3), c("OLS", "sector", "WLS"))
es_table(cs)
#>  Term               R1 OLS  R1 sector R1 WLS  R2 OLS    R2 sector R2 WLS   
#>  (Intercept)        -0.008* -0.005    -0.001  0.018***  0.036***  0.030*** 
#>                     (-1.87) (-0.49)   (-0.11) (5.32)    (3.55)    (3.46)   
#>  federalTRUE        0.015   0.011     0.010   -0.058*   -0.070**  -0.064** 
#>                     (1.67)  (0.97)    (0.83)  (-2.00)   (-2.44)   (-2.27)  
#>  state_govTRUE      0.069** 0.046     0.033   -0.018*** -0.027*** -0.026***
#>                     (2.50)  (1.61)    (1.36)  (-3.20)   (-4.47)   (-4.47)  
#>  sectorOil and fuel         0.006     0.005             -0.026    -0.022   
#>                             (0.50)    (0.48)            (-1.29)   (-1.09)  
#>  sectorOther                -0.008    -0.004            -0.021*   -0.016   
#>                             (-0.67)   (-0.37)           (-1.86)   (-1.59)  
#>  sectorUtility              0.025     0.024             -0.011    -0.008   
#>                             (1.26)    (1.53)            (-1.10)   (-0.83)  
#>  N                  60      60        60      60        60        60       
#>  R-squared          0.301   0.377     0.362   0.278     0.341     0.389    
#> Dependent variable: CAR. Values in parentheses: t statistics. Standard errors: HC3. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

The federal coefficient changes sign between the rounds, as the two
surprises predict. After the first round it is 1.5% (t = 1.67) and
shrinks within sectors. After the runoff it is -5.8% (t = -2.00), and
-7.0% within sectors (t = -2.44), because the federal firms’ private
peers, banks (2.7%) and fuel companies (2.0%), rose more than the
average private firm that day. WLS gives the more volatile firms,
Petrobras among them, less weight, and the estimate hardly moves. The
first-round gain did not last: over days 0 and +1 the federal
coefficient within sectors is -2.9% (t = -2.93) after the first round
and -7.4% (t = -1.73) after the runoff. The state-government coefficient
is 6.9% after the first round, which also settled or shaped the governor
races of the states that own these firms. After the runoff it is -1.8%,
because state firms missed the rise of private firms.

The firm-level abnormal returns show what drives each coefficient:

``` r

gov <- merge(
  es_car(first, c(0, 0))[c("firm", "control", "car")],
  es_car(runoff, c(0, 0))[c("firm", "car")],
  by = "firm", suffixes = c("_first", "_runoff")
)
gov <- gov[gov$control != "Private", ]
gov[3:4] <- round(100 * gov[3:4], 1)
gov[order(gov$control), ]
#>      firm control car_first car_runoff
#> 5   BBAS3 Federal       2.2       -6.0
#> 7   BBSE3 Federal       0.5        0.6
#> 18  CXSE3 Federal      -1.1       -0.6
#> 39  PETR4 Federal       1.4      -10.2
#> 10  BRSR6   State      -0.4        1.2
#> 11  CMIG4   State       6.0       -1.0
#> 14  CPLE3   State       0.2       -0.5
#> 16  CSMG3   State      14.2        1.3
#> 46 SAPR11   State       4.3       -0.8
#> 47  SBSP3   State      12.3       -0.2
```

In the runoff the federal loss comes from Petrobras and Banco do Brasil.
The two insurers barely moved. In the first round, Sabesp and Copasa,
the water companies of São Paulo and Minas Gerais, rose by double digits
against the market. These data cannot tell whether that was the national
or the state result.

Next to the 50 private firms, with the mean of each group as a black
bar:

``` r

day0 <- rbind(es_car(first, c(0, 0)), es_car(runoff, c(0, 0)))[c("name", "round", "control", "car")]
day0$row <- match(day0$control, c("Private", "State", "Federal"))
set.seed(1)
day0$y <- day0$row + runif(nrow(day0), -0.2, 0.2)
keep <- day0$round == "Runoff" & day0$name %in% c("Petrobras", "Banco do Brasil") |
  day0$round == "First round" & grepl("^(Sabesp|Copasa)", day0$name)
named <- day0[keep, ]
named$label <- sub(" [(].*", "", named$name)
named$y <- named$row + ifelse(named$label %in% c("Petrobras", "Copasa"), 0.38, -0.38)
named$hjust <- ifelse(named$label == "Petrobras", 0, ifelse(named$label == "Copasa", 1, 0.5))
ggplot(day0, aes(100 * car, y)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(colour = control), alpha = 0.6, size = 1.8) +
  geom_segment(
    data = aggregate(car ~ round + row, day0, mean),
    aes(xend = 100 * car, y = row - 0.3, yend = row + 0.3), linewidth = 1.2
  ) +
  geom_text(data = named, aes(label = label, hjust = hjust), size = 3, colour = "grey30") +
  facet_wrap(~round) +
  scale_y_continuous(breaks = 1:3, labels = c("Private", "State", "Federal"), expand = expansion(add = 0.5)) +
  scale_colour_manual(values = c(Federal = "#1b7837", State = "#e08214", Private = "#5e5e9e"), guide = "none") +
  labs(
    x = "Abnormal return on day 0 (%)", y = NULL,
    title = "Day 0 abnormal return of each firm, by controlling shareholder"
  )
```

**Day 0 abnormal return of each firm, by controlling shareholder**  

On 31 October Petrobras fell further below the market than any other
firm in either round, and Banco do Brasil fell further than every
private firm that day. The two federal insurers sat among the private
firms.

### 5.1 Four federal firms

The regression t statistics rest on HC3 errors with four firms in the
federal group, which is few.
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md)
with `compare` tests the difference between two groups with Welch’s t
test, which allows the groups different variances, and the rank test of
Mann and Whitney (1947):

``` r

fed <- es_split(runoff, by = "control", test = "t", window = c(0, 0), compare = c("Federal", "Private"))
fed$difference[c("comparison", "difference", "t_statistic", "t_df", "t_p_value", "w_p_value")]
#> # A tibble: 1 × 6
#>   comparison        difference t_statistic  t_df t_p_value w_p_value
#>   <chr>                  <dbl>       <dbl> <dbl>     <dbl>     <dbl>
#> 1 Federal - Private    -0.0584       -2.30  3.11     0.102    0.0105
```

A permutation test asks how often four firms drawn at random from the
sample would trail the private firms by as much:

``` r

a <- es_car(runoff, c(0, 0))
gap <- function(g) mean(a$car[g == "Federal"]) - mean(a$car[g == "Private"])
set.seed(1)
perm <- replicate(9999, gap(sample(a$control)))
mean(abs(c(gap(a$control), perm)) >= abs(gap(a$control)))
#> [1] 4e-04
```

The three answers differ because they ask different things. Welch’s test
estimates the federal group’s variance from four firms that range from
-10.2% to 0.6%, so it has about three degrees of freedom and does not
reject at 5%. The rank and permutation tests compare the federal firms
with the spread of all other firms and reject. All three treat the firms
as independent, and on a single day they are not. The safe reading is
that two large federal firms fell sharply on the day Lula won, and two
small ones did not. Section 6 compares the gap with ordinary days
instead.

## 6. Who controls the firm

Section 1 states the mechanism. A government can run the firms it
controls with less weight on minority shareholders, through prices,
credit or dividends, and investors price the government they expect.
That gives three predictions, which we fixed before running the tests
below. First, federal firms should trail private firms after the runoff,
which Lula won, and beat them after the first round, in which Bolsonaro
did better than the polls. Second, firms owned by state governments
answer to governors, not to the president. The first round elected the
governors of Minas Gerais and Paraná and put Tarcísio de Freitas ahead
in São Paulo, so state firms should move after the first round and not
after the presidential runoff. Third, if the market priced one federal
exposure, the firms that gained most after the first round should lose
most after the runoff.

### 6.1 Federal and state firms against ordinary days

[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
regresses each firm’s raw return on the two dummies, on the event window
and on 199 placebo windows before it, and ranks the event’s coefficients
among the placebo ones (Cohn, Johnson, Liu and Wardlaw 2026). The test
needs no model of each firm’s normal return and no assumption that firms
are independent, since every placebo window keeps the correlation of
firms on one day. Day 0 is the headline window, and days 0 and +1 check
whether the move lasted:

``` r

ctl <- data.frame(
  firm = x$firms$firm,
  federal = as.integer(x$firms$control == "Federal"), state_gov = as.integer(x$firms$control == "State")
)
r_b3 <- x$returns[x$returns$firm != "PETR3", ]
f_ctl <- ret ~ federal + state_gov
ctl_days <- rbind(
  es_cross_section_days(r_b3, f_ctl, event_date = rounds[[1]], data = ctl)$coef,
  es_cross_section_days(r_b3, f_ctl, event_date = rounds[[1]], data = ctl, window = c(0, 1))$coef,
  es_cross_section_days(r_b3, f_ctl, event_date = rounds[[2]], data = ctl)$coef,
  es_cross_section_days(r_b3, f_ctl, event_date = rounds[[2]], data = ctl, window = c(0, 1))$coef
)
ctl_days$round <- rep(names(rounds), each = 6)
ctl_days$window <- rep(c("(0,0)", "(0,1)"), each = 3, times = 2)
ctl_days <- ctl_days[ctl_days$term != "(Intercept)", ]
data.frame(ctl_days[c("round", "window", "term")], gap = round(100 * ctl_days$estimate, 1), p = ctl_days$p_value)
#>         round window      term  gap     p
#> 1 First round  (0,0)   federal  0.5 0.670
#> 2 First round  (0,0) state_gov  5.1 0.005
#> 3 First round  (0,1)   federal -2.5 0.140
#> 4 First round  (0,1) state_gov  2.9 0.040
#> 5      Runoff  (0,0)   federal -6.1 0.005
#> 6      Runoff  (0,0) state_gov -2.3 0.035
#> 7      Runoff  (0,1)   federal -6.3 0.005
#> 8      Runoff  (0,1) state_gov  0.5 0.745
```

The first prediction holds for the runoff only. On 31 October federal
firms did 6.1 percentage points worse than private firms, net of the
average placebo gap, and the placebo p-value is 0.005, the smallest that
199 windows allow. The loss held over two days (6.3 points, p = 0.005).
This settles the disagreement of Section 5.1. Four firms are few, but
against the gaps that ordinary days produce between these same firms,
the runoff gap is extreme. After the first round the federal firms did
0.5 points better than private firms (p = 0.67), far from the gain the
channel predicts.

The second prediction holds in its main part. State firms beat private
firms by 5.1 points on 3 October (p = 0.005) and kept 2.9 points over
two days (p = 0.040). On 31 October they trailed private firms by 2.3
points (p = 0.035), which the governor channel does not predict, but
over two days the gap was +0.5 points (p = 0.74). The two kinds of state
ownership moved on different days. The federal firms moved on the day
the presidency was decided, the state firms on the day that decided or
shaped the governor races of their states.

### 6.2 The two rounds as mirror images

If one federal exposure explains both rounds, a firm’s abnormal return
on 3 October should predict its return on 31 October with a negative
sign. As in the Brexit case study, we regress the runoff’s day 0 CAR on
the abnormal returns of each earlier day and rank the days by the
absolute t statistic. The runoff events get data of their own, without
the mask of Section 4, so the first round’s days keep their abnormal
returns:

``` r

d_r2 <- es_data(r_b3, ev[ev$round == "Runoff", ],
  market_data = x$market, market = "ibovespa", exchange = "BVMF", event_window = c(-5, 5), quiet = TRUE
)
fit_r2 <- es_fit(d_r2, "market")
car_r2 <- es_car(fit_r2, c(0, 0))
pre_r2 <- es_ar(fit_r2, estimation = TRUE)
pre_r2 <- pre_r2[pre_r2$event_time < 0, ]
scan <- do.call(rbind, lapply(split(pre_r2, pre_r2$date), function(g) {
  s <- summary(lm(car_r2$car ~ g$ar[match(car_r2$event_id, g$event_id)]))$coefficients
  data.frame(date = g$date[1], slope = s[2, 1], t = s[2, 3])
}))
scan$rank <- rank(-abs(scan$t))
scan[scan$date %in% as.Date(c("2022-10-03", "2022-10-04")), ]
#>                  date       slope          t rank
#> 2022-10-03 2022-10-03 -0.04436835 -0.4123081  203
#> 2022-10-04 2022-10-04  0.23783326  1.5896782  105
```

The third prediction fails. Of 245 trading days before the runoff, 3
October ranks 203, and the correlation of the day 0 CARs of the two
rounds across the 60 firms is -0.05. The first round did not price the
exposure that the runoff priced. Its cross-section was driven by the
state firms, and the federal firms barely moved against private firms.
Lula still finished the first round five points ahead, so it may have
moved the odds of who would control the federal firms much less than its
surprise in vote shares suggests. A test of this needs a daily measure
of those odds, from prediction markets or poll aggregates, which would
turn every day of the campaign into a measure of each firm’s exposure.

These are all the tests we ran: two dummies on two rounds and two
windows, and one mirror test. Federal control explains the runoff, state
control explains the first round, and no single exposure explains both.

## 7. Robustness

### 7.1 The benchmark

Petrobras and Banco do Brasil are themselves in the Ibovespa, so their
fall on 31 October lowered the benchmark and raised every other firm’s
abnormal return. An equal-weighted index of the 50 private firms avoids
this. Mean day 0 CARs in percent with the Ibovespa and with that index,
each in the market model and the market-adjusted model (beta of one):

``` r

private <- x$firms$firm[x$firms$control == "Private"]
ew <- aggregate(ret ~ date, x$returns[x$returns$firm %in% private, ], mean)
d_priv <- es_data(x$returns[x$returns$firm != "PETR3", ], ev,
  market_data = merge(x$market, setNames(ew, c("date", "private")), by = "date"),
  market = "private", exchange = "BVMF", event_window = c(-5, 5), quiet = TRUE
)
models <- list(
  "Ibovespa, market model" = fit, "Ibovespa, adjusted" = es_fit(d, "market_adjusted"),
  "Private index, market model" = es_fit(d_priv, "market"),
  "Private index, adjusted" = es_fit(d_priv, "market_adjusted")
)
bench <- sapply(models, function(f) {
  a <- es_car(f, c(0, 0))
  100 * tapply(a$car, paste(a$round, a$control, sep = ": "), mean)
})
round(bench, 2)
#>                      Ibovespa, market model Ibovespa, adjusted
#> First round: Federal                   0.76               0.08
#> First round: Private                  -0.77              -0.57
#> First round: State                     6.11               4.60
#> Runoff: Federal                       -4.04              -4.16
#> Runoff: Private                        1.79               1.81
#> Runoff: State                         -0.02              -0.34
#>                      Private index, market model Private index, adjusted
#> First round: Federal                        2.23                    0.64
#> First round: Private                        0.00                    0.00
#> First round: State                          6.79                    5.17
#> Runoff: Federal                            -4.89                   -5.96
#> Runoff: Private                             0.00                    0.00
#> Runoff: State                              -1.17                   -2.15
```

With the private index the private firms’ own CARs are zero or close to
it by construction, so the federal and state rows measure the gap
directly. Under every benchmark, federal firms fell about 5% to 6% more
than private firms on the day Lula won, and gained at most about 2% more
after the first round. State firms gained 5% to 7% more than private
firms after the first round.

The gaps to the private firms side by side:

``` r

gaps <- do.call(rbind, lapply(names(rounds), function(r) {
  g <- bench[paste0(r, ": ", c("Federal", "State")), ] - rep(bench[paste0(r, ": Private"), ], each = 2)
  data.frame(
    round = r, control = rep(c("Federal", "State"), ncol(g)),
    benchmark = factor(rep(colnames(g), each = 2), rev(colnames(g))), gap = c(g)
  )
}))
ggplot(gaps, aes(gap, benchmark, colour = control)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(size = 2.5) +
  facet_wrap(~round) +
  scale_colour_manual(values = c(Federal = "#1b7837", State = "#e08214")) +
  labs(
    x = "Mean day 0 CAR minus that of private firms (percentage points)", y = NULL, colour = NULL,
    title = "Gaps to private firms under four benchmarks"
  ) +
  theme(legend.position = "bottom", panel.spacing = unit(2, "lines"))
```

**Gaps to private firms under four benchmarks**  

### 7.2 Which Petrobras share

``` r

ev_p <- data.frame(
  firm = c("PETR3", "PETR4"), round = rep(names(rounds), each = 2),
  event_date = as.Date(rep(rounds, each = 2))
)
d_p <- es_data(x$returns[x$returns$firm %in% ev_p$firm, ], ev_p,
  market_data = x$market, market = "ibovespa", exchange = "BVMF", event_window = c(-5, 5), quiet = TRUE
)
car_p <- es_car(es_fit(d_p, "market"), c(0, 0))
round(100 * xtabs(car ~ firm + round, car_p), 2)
#>        round
#> firm    First round Runoff
#>   PETR3        2.06  -8.87
#>   PETR4        1.42 -10.23
```

The common shares, which carry the government’s votes, moved slightly
less than the preferred shares in the runoff. The two classes move
almost one for one (daily correlation 0.96), so the choice of class does
not change the result.

### 7.3 The week before the runoff

Unlike the first round, the runoff came after four weeks of campaigning
between two known candidates, and part of the news may have been priced
before the vote. Over days -5 to -1, federal firms lost 4.4% against the
Ibovespa, most of it on Monday 24 October, when Petrobras fell 9.2% and
Banco do Brasil 10.0%. From 24 to 31 October, federal firms fell 8.4%
against the market. A day 0 study measures only the part of the news the
market had not yet priced.

### 7.4 Every check at once

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the loss of the four federal firms on 31 October, their day 0 CAR
in the market model against the Ibovespa with the cross-sectional t
test, under every standard alternative. The four events get data of
their own, with the first-round window masked by hand as
`overlap = "mask"` did in Section 4:

``` r

ar1 <- es_ar(first)
r_fed <- x$returns[x$returns$firm %in% ev$firm[ev$federal], ]
r_fed$ret[r_fed$date %in% ar1$date[ar1$window == "event"]] <- NA
d_fed <- es_data(r_fed, ev[ev$federal & ev$round == "Runoff", ],
  market_data = x$market, market = "ibovespa", exchange = "BVMF", event_window = c(-5, 5), quiet = TRUE
)
rob <- es_robustness(d_fed, model = "market", test = "t", window = c(0, 0), n_sims = 100, seed = 1, quiet = TRUE)
rob
#> <es_robustness> baseline CAAR(0,0) = -0.0404 (market, t test, p = 0.206), 4 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       1/7        
#>  models     4     4/4       0/4        
#>  windows    4     4/4       0/4        
#>  estimation 9     9/9       0/9        
#>  bootstrap  1     1/1       0/1        
#>  placebo    7     7/7       1/7        
#>   Diagnostics flag `event_variance`, `sample_size`, `event_dates`. Tests robust to them: `t`, `bmp`, `kp`, `grank`, `permutation`, `dutta`, `kp_overlap`, `pw`, `egls`, `pooled` (+1 more)
#>   Minimum detectable CAR(0,0): 0.1070 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(y = "Day 0 CAAR of the four federal firms", title = "The federal loss of 31 October across specifications")
```

**The federal loss of 31 October across specifications**  
Dashed line: baseline estimate

All 32 specifications keep the negative sign. The loss ranges from 3.0%
in the mean model to 9.9% over the whole window (-5, 5). Only 2 reject
at 5%, both of them the Patell test, in its normal form and against the
placebo. Patell scales each firm’s return by its estimation-window
volatility, so it reads the fall of Petrobras as the rare day it was.
The diagnostics flag it all the same: the four CARs vary 8.2 times as
much as the estimation window predicts, and Patell assumes they do not.
No specification whose test survives every flag rejects, in any model,
window or estimation window.

This is Section 5.1 again without the private firms to compare with.
Four firms give the t test three degrees of freedom, and the minimum
detectable CAR is 10.7%, more than twice the loss measured. The wild
bootstrap by date was skipped because all four events fall on 31
October. The placebo moves the four firms together to each pseudo-date,
so it keeps their common shocks. On its own, the federal loss cannot be
told from noise. The case for an election effect rests on the gap to the
private firms on the same day (Sections 5 and 6.1) and on how far
Petrobras and Banco do Brasil fell.

## 8. What the evidence says

Who controlled a firm shaped how it reacted to the election. On 31
October the four federal firms lost 4.0% against the Ibovespa while
private firms gained 1.8%. The test to trust is the placebo of Section
6.1, which keeps the correlation of firms on one day. Against 199
ordinary days the federal gap of 6.1 points has p = 0.005, and every
benchmark puts it at about 5 to 6 points.

Of the three predictions fixed in advance, two hold in part and one
fails. Federal control explains the runoff but not the first round, and
state control explains the first round, when state firms beat private
firms by 5.1 points (p = 0.005). The day 0 CARs of the two rounds
correlate at -0.05, which rules out one federal exposure priced in both.
The federal verdict rests on Petrobras and Banco do Brasil. The two
insurers barely moved.

On its own the federal loss cannot be told from noise. Four firms give a
minimum detectable CAR of 10.7%, and with every event of a round on one
day there is no bootstrap by date. The federal firms lost 4.4% in the
week before the runoff, so day 0 sees only the news not yet priced. The
same ballots chose the governors, so these data cannot say whether
Sabesp and Copasa rose on the national or the state result. Yahoo keeps
no delisted firms.

A daily measure of the odds of a Lula win, from prediction markets or
poll aggregates, would turn every day of the campaign into a measure of
each firm’s exposure and show whether the first round moved those odds
at all. A database with dead firms, read with
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
would add the firms Yahoo dropped.

## 9. Notes for your own study

- Sunday events. Brazilian elections fall on Sundays. Give
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  the date of the vote and it moves day 0 to Monday. The close in force
  matters only for news on trading days.
- Share classes. Pick the class your question needs: the voting common
  share (3) for control, or the class that trades most for your firm.
  Report the choice.
- Control changes. Eletrobras in 2022, Copel in 2023 and Sabesp later
  changed control. Code control at the event date, not from today’s
  shareholder lists.
- The index contains the treated firms. When the firms you study are a
  large part of the Ibovespa, compare them with an index of the other
  firms as well.
- Few treated firms. With four federal firms, report firm-level abnormal
  returns and a rank or permutation test next to the regression.
- Mechanism. Give each kind of owner its own prediction and its own
  event. Here federal control predicts the runoff and state control the
  first round, and each holds only where it should. Test each gap
  against placebo windows with
  [`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
  which keeps the correlation of firms on one day.
- Close events. Two rounds four weeks apart put one event in the other’s
  estimation window. `overlap = "mask"` handles this.
- Survivorship. Yahoo uses current tickers and keeps no delisted firms.
  For published work use a database with dead firms, read with
  [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md).

## References

Białkowski, J., Gottschalk, K., & Wisniewski, T. P. (2008). Stock market
volatility around national elections. *Journal of Banking and Finance*,
32(9), 1941-1953. <https://doi.org/10.1016/j.jbankfin.2007.12.021>

Bloomberg (2022, October 3). Polls fail to capture Bolsonaro support
again in Brazil vote.

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.
<https://doi.org/10.1016/0304-405X(91)90032-F>

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

Karafiath, I. (1994). On the efficiency of least squares regression with
security abnormal returns as the dependent variable. *Journal of
Financial and Quantitative Analysis*, 29(2), 279-300.
<https://doi.org/10.2307/2331226>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

MacKinnon, J. G., & White, H. (1985). Some heteroskedasticity-consistent
covariance matrix estimators with improved finite sample properties.
*Journal of Econometrics*, 29(3), 305-325.
<https://doi.org/10.1016/0304-4076(85)90158-7>

Mann, H. B., & Whitney, D. R. (1947). On a test of whether one of two
random variables is stochastically larger than the other. *Annals of
Mathematical Statistics*, 18(1), 50-60.
<https://doi.org/10.1214/aoms/1177730491>

Musacchio, A., & Lazzarini, S. G. (2014). *Reinventing state capitalism:
Leviathan in business, Brazil and beyond*. Harvard University Press.
<https://doi.org/10.4159/harvard.9780674419582>

Pantzalis, C., Stangeland, D. A., & Turtle, H. J. (2000). Political
elections and the resolution of uncertainty: The international evidence.
*Journal of Banking and Finance*, 24(10), 1575-1604.
<https://doi.org/10.1016/S0378-4266(99)00093-X>

Tribunal Superior Eleitoral (2022). Resultados das Eleições 2022.
