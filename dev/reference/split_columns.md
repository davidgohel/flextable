# Split a flextable into pages by columns

Split a flextable into a list of flextables whose columns fit within a
given width (in inches). This is useful for paginating wide tables in
Word or PowerPoint output.

The widths of the columns are those of the table, as they are drawn: set
them before splitting (with
[`width()`](https://davidgohel.github.io/flextable/dev/reference/width.md),
[`autofit()`](https://davidgohel.github.io/flextable/dev/reference/autofit.md)
or
[`fit_to_width()`](https://davidgohel.github.io/flextable/dev/reference/fit_to_width.md)).

Merged cells are kept: a merge cut by a page is merged on each page, and
its content is shown on both sides.

## Usage

``` r
split_columns(
  x,
  max_width,
  rep_cols = NULL,
  unit = "in",
  group = integer(0),
  oversized = NULL
)
```

## Arguments

- x:

  a 'flextable' object, see
  [flextable-package](https://davidgohel.github.io/flextable/dev/reference/flextable-package.md)
  to learn how to create 'flextable' object.

- max_width:

  Maximum width for each page (in inches by default).

- rep_cols:

  Columns to repeat on every page. Can be a character vector of column
  names or an integer vector of column positions. `NULL` (default) means
  no repetition. Repeated columns appear at the beginning of each page
  in the order specified.

- unit:

  Unit for `max_width`, one of `"in"`, `"cm"`, `"mm"`.

- group:

  Groups of columns kept together on a page. `integer(0)` (default)
  means no groups. The columns that start a group, as names or
  positions, or `"header"` to read the groups in the merged cells of the
  header: the columns under a merged cell are kept together. The groups
  of the header are nested, one level per header row; a header row that
  merges all the columns does not make a group. The repeated columns
  (`rep_cols`) are not part of the groups.

- oversized:

  What to do with a group of columns wider than the page: `NULL`
  (default) keeps it whole on its own page, wider than `max_width`, and
  warns once for all such groups; `"keep"` does the same without
  warning; `"split"` cuts these groups along the groups of the next
  header row, then between their columns. A single column wider than the
  page cannot be cut: it is kept and a warning is given, except with
  `"keep"`; make it narrower with
  [`width()`](https://davidgohel.github.io/flextable/dev/reference/width.md).

## Value

A list of flextable objects. If no splitting is needed, a single-element
list is returned.

## See also

Other row and column operations:
[`add_body()`](https://davidgohel.github.io/flextable/dev/reference/add_body.md),
[`add_body_row()`](https://davidgohel.github.io/flextable/dev/reference/add_body_row.md),
[`add_footer()`](https://davidgohel.github.io/flextable/dev/reference/add_footer.md),
[`add_footer_lines()`](https://davidgohel.github.io/flextable/dev/reference/add_footer_lines.md),
[`add_footer_row()`](https://davidgohel.github.io/flextable/dev/reference/add_footer_row.md),
[`add_header()`](https://davidgohel.github.io/flextable/dev/reference/add_header.md),
[`add_header_lines()`](https://davidgohel.github.io/flextable/dev/reference/add_header_lines.md),
[`add_header_row()`](https://davidgohel.github.io/flextable/dev/reference/add_header_row.md),
[`delete_columns()`](https://davidgohel.github.io/flextable/dev/reference/delete_columns.md),
[`delete_part()`](https://davidgohel.github.io/flextable/dev/reference/delete_part.md),
[`delete_rows()`](https://davidgohel.github.io/flextable/dev/reference/delete_rows.md),
[`paginate()`](https://davidgohel.github.io/flextable/dev/reference/paginate.md),
[`separate_header()`](https://davidgohel.github.io/flextable/dev/reference/separate_header.md),
[`set_header_footer_df`](https://davidgohel.github.io/flextable/dev/reference/set_header_footer_df.md),
[`set_header_labels()`](https://davidgohel.github.io/flextable/dev/reference/set_header_labels.md),
[`split_rows()`](https://davidgohel.github.io/flextable/dev/reference/split_rows.md),
[`split_sizes()`](https://davidgohel.github.io/flextable/dev/reference/split_sizes.md),
[`split_to_pages()`](https://davidgohel.github.io/flextable/dev/reference/split_to_pages.md)

## Examples

``` r
ft <- flextable(head(mtcars))
ft_pages <- split_columns(ft, max_width = 5)
length(ft_pages)
#> [1] 2

# keep the columns of a merged header together
ft <- add_header_row(
  ft,
  values = c("", "Engine", "Performance", "Drivetrain"),
  colwidths = c(1, 3, 3, 4)
)
ft_pages <- split_columns(ft, max_width = 5, group = "header")
lapply(ft_pages, function(x) x$col_keys)
#> [[1]]
#> [1] "mpg"  "cyl"  "disp" "hp"  
#> 
#> [[2]]
#> [1] "drat" "wt"   "qsec"
#> 
#> [[3]]
#> [1] "vs"   "am"   "gear" "carb"
#> 
```
