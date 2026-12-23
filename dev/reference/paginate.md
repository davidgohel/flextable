# Prevent page breaks inside a flextable

Prevents breaks between tables rows you want to stay together. Word, RTF
and LaTeX keep each row with the next as asked. Typst keeps only a whole
table on one page: when every row is kept with the next, the table is
written unbreakable, and groups of rows are left out with a warning.
Formats without pages have nothing to keep together.

## Usage

``` r
paginate(
  x,
  init = NULL,
  hdr_ftr = TRUE,
  group = character(),
  group_def = c("rle", "nonempty", "starts")
)
```

## Arguments

- x:

  a 'flextable' object, see
  [flextable-package](https://davidgohel.github.io/flextable/dev/reference/flextable-package.md)
  to learn how to create 'flextable' object.

- init:

  init value for keep_with_next property, it default value is
  `get_flextable_defaults()$keep_with_next`.

- hdr_ftr:

  if TRUE (default), prevent breaks between table body and header and
  between table body and footer.

- group:

  name of a column to use for finding groups (when `group_def` is
  `"rle"` or `"nonempty"`) or an integer vector of row indices that
  start new groups (when `group_def` is `"starts"`).

- group_def:

  algorithm to be used to identify groups that should not be split into
  two pages, one of 'rle', 'nonempty', 'starts':

  - 'rle': runs of equal values are used to define the groups, to be
    used with
    [`tabulator()`](https://davidgohel.github.io/flextable/dev/reference/tabulator.md).

  - 'nonempty': non empty value start a new group, to be used with
    [`as_flextable.tabular()`](https://davidgohel.github.io/flextable/dev/reference/as_flextable.tabular.md).

  - 'starts': `group` is a numeric vector of body row indices where new
    groups begin. Page breaks are allowed before these rows.

## Value

updated flextable object

## Details

The pagination of tables allows you to control their position in
relation to page breaks.

For small tables, a simple setting is usually used that indicates that
all rows should be displayed together:

    paginate(x, init = TRUE, hdr_ftr = TRUE)

For large tables, it is recommended to use a setting that indicates that
all rows of the header should be bound to the first row of the table to
avoid the case where the header is displayed alone at the bottom of the
page and then repeated on the next one:

    paginate(x, init = FALSE, hdr_ftr = TRUE)

For tables that present groups that you don't want to be presented on
two pages, you must use a parameterization involving the notion of group
and an algorithm for determining the groups.

    paginate(x, group = "grp", group_def = "rle")

## See also

[`knit_print.flextable()`](https://davidgohel.github.io/flextable/dev/reference/knit_print.flextable.md)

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
[`separate_header()`](https://davidgohel.github.io/flextable/dev/reference/separate_header.md),
[`set_header_footer_df`](https://davidgohel.github.io/flextable/dev/reference/set_header_footer_df.md),
[`set_header_labels()`](https://davidgohel.github.io/flextable/dev/reference/set_header_labels.md),
[`split_columns()`](https://davidgohel.github.io/flextable/dev/reference/split_columns.md),
[`split_rows()`](https://davidgohel.github.io/flextable/dev/reference/split_rows.md),
[`split_sizes()`](https://davidgohel.github.io/flextable/dev/reference/split_sizes.md),
[`split_to_pages()`](https://davidgohel.github.io/flextable/dev/reference/split_to_pages.md)

## Examples

``` r
library(data.table)
library(flextable)

init_flextable_defaults()

multi_fun <- function(x) {
  list(mean = mean(x), sd = sd(x))
}

dat <- as.data.table(ggplot2::diamonds)
dat <- dat[clarity %in% c("I1", "SI1", "VS2")]

dat <- dat[, unlist(lapply(.SD, multi_fun),
  recursive = FALSE
),
.SDcols = c("z", "y"),
by = c("cut", "color", "clarity")
]

tab <- tabulator(
  x = dat, rows = c("cut", "color"),
  columns = "clarity",
  `z stats` = as_paragraph(as_chunk(fmt_avg_dev(z.mean, z.sd, digit2 = 2))),
  `y stats` = as_paragraph(as_chunk(fmt_avg_dev(y.mean, y.sd, digit2 = 2)))
)

ft_1 <- as_flextable(tab)
ft_1 <- autofit(x = ft_1, add_w = .05)
ft_1 <- paginate(ft_1, group = "cut", group_def = "rle")

save_as_docx(ft_1, path = tempfile(fileext = ".docx"))
save_as_rtf(ft_1, path = tempfile(fileext = ".rtf"))
```
