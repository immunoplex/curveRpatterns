# The tables and columns the fetch queries read

The declaration of what
[`fit_diag_fetch()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_fetch.md)
reads from the database, in the form
[`curveRcore::check_schema()`](https://immunoplex.github.io/curveRcore/reference/check_schema.html)
takes as `uses`: a named list, the table as `"schema.table"`, each with
the character vector of the columns the queries and the code that uses
their result need. A program that embeds the package can check its
database with `curveRcore::check_schema(con, schema_uses())` before it
fetches.

## Usage

``` r
schema_uses(schema = .calib_schema())
```

## Arguments

- schema:

  The schema of the tables (default: the option
  `curveRpatterns.calib_schema`, otherwise `madi_results`).

## Value

A named list of character vectors, with the attributes `"views"` and
`"functions"`.

## Details

`check_schema()` reads base tables only. The view that the registry
query reads (`curve_lookup_unmasked`) and the settings function
(`resolve_settings`) are returned as the attributes `"views"` and
`"functions"` (a named list of columns), so that a caller can check them
in its own way; the tests of the package do.

## Examples

``` r
names(schema_uses())
#>  [1] "madi_results.curve_lookup"        "madi_results.calib_fit"          
#>  [3] "madi_results.calib_fit_diag"      "madi_results.calib_hyperparam"   
#>  [5] "madi_results.calib_param"         "madi_results.calib_gate"         
#>  [7] "madi_results.calib_loo"           "madi_results.calib_samples"      
#>  [9] "madi_results.calib_diagnostics"   "madi_results.calib_standards"    
#> [11] "madi_results.calib_blanks"        "madi_results.calib_run"          
#> [13] "madi_results.xmap_header"         "madi_results.xmap_sample"        
#> [15] "madi_results.xmap_standard"       "madi_results.calib_settings"     
#> [17] "madi_results.calib_settings_meta"
schema_uses()[["madi_results.calib_fit"]]
#> [1] "curve_id"    "method"      "model_name"  "is_best"     "is_fallback"
#> [6] "eligible"    "job_id"      "created_at" 
```
