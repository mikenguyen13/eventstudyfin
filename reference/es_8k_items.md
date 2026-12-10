# Form 8-K items: event-driven or disclosure-driven, and who sets them off

The 33 items of the U.S. current report, Form 8-K, with two codings.
`driver` follows Bochkay, Chychyla, Joffre and Krupa (2026): Items 2.02
(results of operations), 7.01 (Regulation FD disclosure) and 8.01 (other
events) are disclosure-driven, Item 9.01 only carries exhibits, and
every other item is event-driven, filed because a rule ties it to an
event in the firm. Items added after their sample ended, such as 1.05
(material cybersecurity incidents, 2023), follow the same rule.
`initiator` records who usually sets off the underlying event. It is a
judgment call made for this package, not part of Bochkay et al.'s
measure, and the item code alone does not settle it: Item 5.02 covers
planned retirements, dismissals and deaths. Read the filing before
coding an event, and edit a copy of the table to change either coding.
Used by
[`es_event_count()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_count.md)
and
[`es_confound_screen()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_confound_screen.md).
Built by `data-raw/es_8k_items.R`.

## Usage

``` r
es_8k_items
```

## Format

A tibble with one row per item and columns:

- item:

  item code, e.g. `"5.02"` (character)

- section:

  section of Form 8-K, e.g. `"Corporate Governance and Management"`

- title:

  item title as in Form 8-K

- driver:

  `"Event-driven"`, `"Disclosure-driven"` or `"Exhibit"`

- initiator:

  who sets off the underlying event: `"Firm"`, `"Either"`,
  `"Outside party"`, `"Varies"` (the disclosure-driven items, whose
  content ranges over any event) or `"Not applicable"` (Item 9.01)

## Source

SEC Form 8-K, form SEC 873 (02-25),
<https://www.sec.gov/files/form8-k.pdf>.

## Details

Most items must be filed within four business days of the event, and the
cover page reports the date of the earliest event reported. Items 7.01
and 8.01 filed to meet Regulation FD follow its deadline instead.

## References

Bochkay, K., Chychyla, R., Joffre, A., & Krupa, J. (2026). Capturing
firm economic events. *Management Science*.
[doi:10.1287/mnsc.2024.06088](https://doi.org/10.1287/mnsc.2024.06088)

## See also

Other datasets:
[`bw_results`](https://mikenguyen13.github.io/eventstudyfin/reference/bw_results.md),
[`causal_sim_results`](https://mikenguyen13.github.io/eventstudyfin/reference/causal_sim_results.md),
[`sim_event_time`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_event_time.md),
[`sim_events`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_events.md),
[`sim_factors`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_factors.md),
[`sim_returns`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_returns.md)

Other form 8-K:
[`es_confound_screen()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_confound_screen.md),
[`es_event_count()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_count.md)

## Examples

``` r
table(es_8k_items$driver, es_8k_items$initiator)
#>                    
#>                     Either Firm Not applicable Outside party Varies
#>   Disclosure-driven      0    0              0             0      3
#>   Event-driven          12   14              0             3      0
#>   Exhibit                0    0              1             0      0
```
