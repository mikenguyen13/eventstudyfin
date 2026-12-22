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
