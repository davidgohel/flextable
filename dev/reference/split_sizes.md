# Sizes of the groups of a table split into pages

Measure what
[`split_rows()`](https://davidgohel.github.io/flextable/dev/reference/split_rows.md),
[`split_columns()`](https://davidgohel.github.io/flextable/dev/reference/split_columns.md)
and
[`split_to_pages()`](https://davidgohel.github.io/flextable/dev/reference/split_to_pages.md)
pack into pages: the height of each group of rows, the width of each
group of columns, and what is repeated on every page. A program can
compare them with the room of its pages and choose, before splitting, to
keep or cut the groups that do not fit (`oversized`), or to group the
rows or columns differently.

The sizes are measured as the splitting functions measure them: the
heights with the text wrapped at the widths of the columns, the widths
of the columns as they are drawn.

## Usage

``` r
split_sizes(
  x,
  group = integer(0),
  group_cols = integer(0),
  rep_cols = NULL,
  unit = "in"
)
```

## Arguments

- x:

  a 'flextable' object, see
  [flextable-package](https://davidgohel.github.io/flextable/dev/reference/flextable-package.md)
  to learn how to create 'flextable' object.

- group:

  Groups of rows, as in
  [`split_rows()`](https://davidgohel.github.io/flextable/dev/reference/split_rows.md):
  body row indices that start a group, or `"keep_with_next"`. Default is
  `integer(0)`, every row is a group.

- group_cols:

  Groups of columns, as `group` in
  [`split_columns()`](https://davidgohel.github.io/flextable/dev/reference/split_columns.md):
  the columns that start a group, or `"header"`. Default is
  `integer(0)`, every column is a group. With `"header"`, the groups are
  those of the first level, the largest.

- rep_cols:

  Columns repeated on every page, as in
  [`split_columns()`](https://davidgohel.github.io/flextable/dev/reference/split_columns.md).

- unit:

  Unit of the sizes, one of `"in"`, `"cm"`, `"mm"`.

## Value

A list:

- `rows`: a data.frame with one row per group of rows, the first and
  last body rows of the group (`first`, `last`) and its `height`;

- `columns`: a data.frame with one row per group of columns, without the
  repeated columns, the keys of its first and last columns (`first`,
  `last`) and its `width`;

- `fixed_height`: the height of the header and the footer, repeated on
  every page;

- `fixed_width`: the width of the repeated columns.

The room of a page for the groups of rows is its height minus
`fixed_height`, for the groups of columns its width minus `fixed_width`.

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
[`split_columns()`](https://davidgohel.github.io/flextable/dev/reference/split_columns.md),
[`split_rows()`](https://davidgohel.github.io/flextable/dev/reference/split_rows.md),
[`split_to_pages()`](https://davidgohel.github.io/flextable/dev/reference/split_to_pages.md)

## Examples

``` r
ft <- flextable(iris[c(1:4, 51:54, 101:104), ])
ft <- paginate(ft, group = "Species", group_def = "rle")
sizes <- split_sizes(ft, group = "keep_with_next")
sizes$rows
#>   first last   height
#> 1     1    4 1.266927
#> 2     5    8 1.978299
#> 3     9   12 1.988715
# the groups that would not fit a page 2 inches high
sizes$rows[sizes$rows$height > 2 - sizes$fixed_height, ]
#>   first last   height
#> 2     5    8 1.978299
#> 3     9   12 1.988715
```
