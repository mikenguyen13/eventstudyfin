# Find calendar dates in text

Extracts calendar dates from free text such as press releases or news,
in the spirit of the Event Date Identifier (EDI) of EventStudyTools: a
set of regular expressions, one per date format, whose matches are
parsed and checked. Use it to locate candidate event dates, then confirm
them.

## Usage

``` r
es_find_dates(
  text,
  formats = c("iso", "dot", "slash", "month_day", "day_month"),
  order = c("mdy", "dmy"),
  doc_id = NULL
)
```

## Arguments

- text:

  Character vector, one document per element.

- formats:

  Formats to look for; see Details.

- order:

  How to read `"slash"` dates: `"mdy"` (default, US) or `"dmy"`.

- doc_id:

  Optional document ids, one per element of `text`. Default:
  `names(text)`, else `1, 2, ...`.

## Value

A tibble with one row per date found, in document and text order:
`doc_id`, `match` (the matched text), `date` (Date), `start` and `end`
(character positions of the match in its document) and `format`.

## Details

Formats (all need a four-digit year):

- `"iso"`: `2021-03-05`.

- `"dot"`: `05.03.2021`, day first.

- `"slash"`: `03/05/2021`, month first or day first as set by `order`.

- `"month_day"`: `March 5, 2021`, `Mar. 5th 2021`.

- `"day_month"`: `5 March 2021`, `5th of March, 2021`, `05-Mar-2021`.

Month names are English, full or abbreviated (`Sept` included), in any
case. Any format may start with a day of the week
(`Friday, March 5, 2021`), which is then part of `match` but is not
checked against the date. Impossible dates such as `31.02.2020` are
dropped. When matches overlap, the one starting first (then the longest)
is kept.

## See also

[`es_content_analysis()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_content_analysis.md),
[`es_surprise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_surprise.md).

Other text:
[`es_content_analysis()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_content_analysis.md),
[`es_surprise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_surprise.md)

## Examples

``` r
es_find_dates(c(
  a = "The merger was announced on Friday, March 5, 2021 and closed 2021-06-30.",
  b = "Ad-hoc Mitteilung vom 05.03.2021; Hauptversammlung am 31.02.2021.",
  c = "Filed 04/01/2021 (5th of April, 2021)."
))
#> # A tibble: 5 × 6
#>   doc_id match                 date       start   end format   
#>   <chr>  <chr>                 <date>     <int> <int> <chr>    
#> 1 a      Friday, March 5, 2021 2021-03-05    29    49 month_day
#> 2 a      2021-06-30            2021-06-30    62    71 iso      
#> 3 b      05.03.2021            2021-03-05    23    32 dot      
#> 4 c      04/01/2021            2021-04-01     7    16 slash    
#> 5 c      5th of April, 2021    2021-04-05    19    36 day_month
es_find_dates("Filed 04/01/2021", order = "dmy")
#> # A tibble: 1 × 6
#>   doc_id match      date       start   end format
#>    <int> <chr>      <date>     <int> <int> <chr> 
#> 1      1 04/01/2021 2021-01-04     7    16 slash 
```
