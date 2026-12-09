# Standard event types

A shared vocabulary for corporate events, so that the same study runs on
any vendor's data in any country. Sources map their own event codes to
these types (the `event_types` argument of
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)),
which adds an `event_type` column to the events; filter on it to pick
the same events everywhere.

## Usage

``` r
es_event_types()
```

## Value

A tibble with `type` and `description`.

## See also

Other data sources:
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md),
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_cz_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cz_factors.md),
[`es_edgar_filings()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_edgar_filings.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_example_files.md),
[`es_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md),
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
es_event_types()
#> # A tibble: 18 × 2
#>    type                description                                              
#>    <chr>               <chr>                                                    
#>  1 earnings            Periodic earnings or results announcement.               
#>  2 guidance            Earnings or sales forecast by the firm.                  
#>  3 dividend_cash       Cash dividend declaration or announcement.               
#>  4 dividend_stock      Stock dividend or bonus share issue.                     
#>  5 split               Stock split or reverse split.                            
#>  6 rights_issue        Rights offering to existing shareholders.                
#>  7 equity_issue        Seasoned equity offering or private placement.           
#>  8 listing             Initial or additional listing of shares.                 
#>  9 delisting           Delisting or transfer to another market.                 
#> 10 buyback             Share repurchase.                                        
#> 11 merger              Merger or acquisition announcement.                      
#> 12 shareholder_meeting Annual or extraordinary general meeting.                 
#> 13 management_change   Change of chief executive, chair or board.               
#> 14 insider_trade       Trade or registered trade by an insider or large shareho…
#> 15 index_change        Addition to or deletion from an index.                   
#> 16 rating_change       Credit rating or analyst recommendation change.          
#> 17 regulatory          Regulatory decision, sanction or disclosure.             
#> 18 other               Any other event.                                         
```
