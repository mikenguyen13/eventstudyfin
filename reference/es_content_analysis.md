# Dictionary-based content analysis of text

Counts dictionary terms in each document, in the spirit of the
computer-aided text analysis (CATA) of EventStudyTools and of dictionary
methods in finance (Tetlock 2007; Loughran and McDonald 2011). The
counts or shares can serve as event characteristics, e.g. the tone of an
announcement, for
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md)
or
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md).

## Usage

``` r
es_content_analysis(
  text,
  dictionary,
  doc_id = NULL,
  ignore_case = TRUE,
  ordered = FALSE
)
```

## Arguments

- text:

  Character vector, one document per element.

- dictionary:

  Named list of categories, each a character vector of terms (see
  "Dictionary terms"); a named character vector is read as one term per
  element.

- doc_id:

  Optional document ids, one per element of `text`. Default:
  `names(text)`, else `1, 2, ...`.

- ignore_case:

  If `TRUE` (default), matching ignores case.

- ordered:

  If `TRUE`, the second part of a proximity term must follow the first.
  Default `FALSE`: either order.

## Value

A tibble with one row per document: `doc_id`, `n_words`, one count
column per category and one `<category>_share` column, the count divided
by `n_words` (`NA` for a document without words). For single-word terms
the share is the share of words in the category.

## Tokenisation

Curly apostrophes become straight ones and, with `ignore_case = TRUE`,
text and terms are lower-cased. A word is then a maximal run of letters
and digits (any script), joined by internal apostrophes or hyphens:
`don't` and `year-end` are one word each, while `U.S.` is the two words
`u` and `s`, and `3.5%` is `3` and `5`. All other characters separate
words. Terms are split into words by the same rule, so a term matches
the text as it is tokenised.

## Dictionary terms

- A word, `"profit"`, matches that word only.

- A wildcard, `"profit*"`, where `*` stands for any (possibly empty) run
  of characters within a word: `profit`, `profits`, `profitable`. `*`
  may appear anywhere in a word.

- A phrase, `"net income"`, matches consecutive words.

- A proximity term, `"income{1,7}increase*"` (EventStudyTools syntax),
  counts pairs of positions where the two parts occur within 1 to 7
  words of each other: the distance from the last word of one part to
  the first word of the other, so adjacent words are 1 apart. As at
  EventStudyTools, either part may come first unless `ordered = TRUE`,
  which requires the second part to follow the first (`{1,1}` is then a
  phrase). Each part may be a word, wildcard or phrase, and each pair of
  positions is counted once.

A category's count is the sum of the counts of its distinct terms, so
overlapping terms in one category (`"profit"` and `"profit*"`) count a
word twice.

## References

Loughran, T., & McDonald, B. (2011). When is a liability not a
liability? Textual analysis, dictionaries, and 10-Ks. *Journal of
Finance*, 66(1), 35-65.

Tetlock, P. C. (2007). Giving content to investor sentiment: The role of
media in the stock market. *Journal of Finance*, 62(3), 1139-1168.

## See also

[`es_find_dates()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_find_dates.md),
[`es_surprise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_surprise.md).

Other text:
[`es_find_dates()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_find_dates.md),
[`es_surprise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_surprise.md)

## Examples

``` r
news <- c(
  n1 = "Net income increased 12%; the profit outlook improved.",
  n2 = "Income fell. Analysts expect the decline in profitability to continue.",
  n3 = "The company did not increase its net income."
)
dict <- list(
  positive = c("increase*", "improv*", "profit*"),
  negative = c("fell", "declin*"),
  income_up = "income{1,3}increase*",
  net_income = "net income"
)
es_content_analysis(news, dict)
#> # A tibble: 3 × 10
#>   doc_id n_words positive negative income_up net_income positive_share
#>   <chr>    <int>    <int>    <int>     <int>      <int>          <dbl>
#> 1 n1           8        3        0         1          1          0.375
#> 2 n2          10        1        2         0          0          0.1  
#> 3 n3           8        1        0         1          1          0.125
#> # ℹ 3 more variables: negative_share <dbl>, income_up_share <dbl>,
#> #   net_income_share <dbl>
es_content_analysis(news, dict["income_up"], ordered = TRUE)
#> # A tibble: 3 × 4
#>   doc_id n_words income_up income_up_share
#>   <chr>    <int>     <int>           <dbl>
#> 1 n1           8         1           0.125
#> 2 n2          10         0           0    
#> 3 n3           8         0           0    
```
