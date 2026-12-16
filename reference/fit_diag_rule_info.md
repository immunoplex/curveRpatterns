# The rule information of this installation

The versions and the fingerprint that mark which rules produced an
evaluation: the pattern rule version, the report version, the version of
this package and a hash of every threshold. An evaluation stored with
other values is out of date.

## Usage

``` r
fit_diag_rule_info()
```

## Value

A list: `rule_version`, `report_version`, `engine_version` (this
package's version), `thresholds_hash` and `hash` (the SHA-256 of the
four).

## Examples

``` r
str(fit_diag_rule_info())
#> List of 5
#>  $ rule_version   : chr "cards-1.2"
#>  $ report_version : chr "fit-diagnostics-report/3.0"
#>  $ engine_version : chr "0.6.0"
#>  $ thresholds_hash: chr "e6c3670d9fc7a0c03d6689f4e7723c83715ae887b26192fc1d14b426d4411a40"
#>  $ hash           : chr "1911e0a07dc339360aa18ffa090e5c07ee2dcf94ff5ef02dab57a6ec7ce55494"
```
