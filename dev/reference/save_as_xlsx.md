# Save flextable objects in an 'Excel' file

Save flextable objects in an 'Excel' workbook, one table to a sheet,
with
[`sheet_write_data.flextable()`](https://davidgohel.github.io/flextable/dev/reference/sheet_write_data.flextable.md).
The name of a sheet is the name of the table in `...` or `values`,
otherwise "Table 1", "Table 2"... A sheet name follows the rules of
'Excel', 31 characters at most among them, and two names cannot differ
only by their case: see
[`officer::xlsx_check_sheet_name()`](https://davidgohel.github.io/officer/reference/xlsx_check_sheet_name.html).
The names are checked before anything is written.

A cell of 'Excel' has no padding and no line spacing: the paddings and
the line spacing of the table are not written, and nothing is said, as
they are set on every cell by default. A caption, the background of a
text, an 'autofit' layout and a transparency are left out with a
warning.

## Usage

``` r
save_as_xlsx(..., values = NULL, path)
```

## Arguments

- ...:

  flextable objects, objects, possibly named. If named objects, names
  are used as titles.

- values:

  a list (possibly named), each element is a flextable object. If named
  objects, names are used as titles. If provided, argument `...` will be
  ignored.

- path:

  Word file to be created

## Value

a string containing the full name of the generated file

## Examples

``` r
ft1 <- flextable(head(iris))
tf <- tempfile(fileext = ".xlsx")
save_as_xlsx(ft1, path = tf)

ft2 <- flextable(head(mtcars))
tf <- tempfile(fileext = ".xlsx")
save_as_xlsx(`iris table` = ft1, `mtcars table` = ft2, path = tf)
```
