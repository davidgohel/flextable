# Add a 'flextable' into a sheet of an 'Excel' workbook

[`officer::sheet_write_data()`](https://davidgohel.github.io/officer/reference/sheet_write_data.html)
method for adding a flextable into a sheet of an 'Excel' workbook made
with
[`officer::read_xlsx()`](https://davidgohel.github.io/officer/reference/read_xlsx.html).

Every cell is written as text, with the formatting of its content (font,
size, bold, italic, colour, superscript...) and of the cell (background,
borders, alignments, text direction); merged cells are merged and the
widths of the columns are set. Numbers are written as they are
displayed, as text: they cannot be summed in 'Excel'. To get the data,
write the data.frame with
[`officer::sheet_write_data()`](https://davidgohel.github.io/officer/reference/sheet_write_data.html).

A cell of 'Excel' holds text: a line break and a tab are written as the
characters a cell shows, a link and markdown for Quarto keep their text,
and an image, an equation or a field are left out. One warning names
what was left out or lost. A sheet of 'Excel' has no caption: the
caption of the table, if any, is left out, with a warning, as on a
slide.

A column of a sheet has one width. A column that already has a width of
its own, different from the one of the table, keeps it, and a warning
names it: two tables over the same columns would want two widths.
[`save_as_xlsx()`](https://davidgohel.github.io/flextable/dev/reference/save_as_xlsx.md)
gives each table its own sheet, so that this cannot happen there.

## Usage

``` r
# S3 method for class 'flextable'
sheet_write_data(
  x,
  value,
  sheet,
  start_row = 1L,
  start_col = 1L,
  widths = TRUE,
  ...
)
```

## Arguments

- x:

  an rxlsx object, made with
  [`officer::read_xlsx()`](https://davidgohel.github.io/officer/reference/read_xlsx.html)

- value:

  a flextable

- sheet:

  sheet name

- start_row, start_col:

  position of the top left cell of the table

- widths:

  if `TRUE`, the widths of the columns of the table are set on the
  columns of the sheet, except where a column already has another width;
  if `FALSE`, the widths of the sheet are left as they are.

- ...:

  unused

## Value

the rxlsx object

## See also

[`save_as_xlsx()`](https://davidgohel.github.io/flextable/dev/reference/save_as_xlsx.md)

Other functions for officer integration:
[`body_add_flextable()`](https://davidgohel.github.io/flextable/dev/reference/body_add_flextable.md),
[`body_replace_flextable_at_bkm()`](https://davidgohel.github.io/flextable/dev/reference/body_replace_flextable_at_bkm.md),
[`ph_with.flextable()`](https://davidgohel.github.io/flextable/dev/reference/ph_with.flextable.md),
[`rtf_add.flextable()`](https://davidgohel.github.io/flextable/dev/reference/rtf_add.flextable.md)

## Examples

``` r
library(officer)
x <- read_xlsx()
x <- sheet_write_data(x, value = flextable(head(iris)), sheet = "Feuil1")
print(x, target = tempfile(fileext = ".xlsx"))
```
