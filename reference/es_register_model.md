# Register a model or test under a name

Registered objects can be referred to by name in
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
/
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
/
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md).
The registry lives in the package namespace for the current R session
only; it is the package's only mutable state. Passing objects directly
(`model = my_model`) needs no registration and is the most reproducible
option.

## Usage

``` r
es_register_model(model, overwrite = FALSE)

es_unregister(name, what = c("model", "test", "source", "exchange"))

es_register_test(test, overwrite = FALSE)
```

## Arguments

- model:

  An `es_model` (see
  [`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
  [`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md)).

- overwrite:

  Replace an existing user registration of the same name?

- name:

  Name to remove (the MIC for an exchange).

- what:

  `"model"`, `"test"`, `"source"` or `"exchange"`.

- test:

  An `es_test_method` (see
  [`es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md)).

## Value

The registered object, invisibly.

## See also

Other extending:
[`es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md)

## Examples

``` r
es_register_model(es_linear_model("mkt_only_beta", "market", intercept = FALSE))
"mkt_only_beta" %in% es_list_models()$name
#> [1] TRUE
es_unregister("mkt_only_beta", what = "model")
```
