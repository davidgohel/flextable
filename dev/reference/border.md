# Set cell borders (legacy function)

`border()` is a legacy, low-level function, kept for compatibility and
for programming purposes. **It is not meant to format a table: use the
functions listed below instead.**

The functions below work on the whole border grid of the table: they set
both sides of each line they draw, so that it renders the same way in
every output format.

For borders of the whole table:
[`border_outer()`](https://davidgohel.github.io/flextable/dev/reference/border_outer.md),
[`border_inner_h()`](https://davidgohel.github.io/flextable/dev/reference/border_inner_h.md),
[`border_inner_v()`](https://davidgohel.github.io/flextable/dev/reference/border_inner_v.md)
and
[`border_inner()`](https://davidgohel.github.io/flextable/dev/reference/border_inner.md).

For lines at specific locations:

- [`hline()`](https://davidgohel.github.io/flextable/dev/reference/hline.md):
  a horizontal line below the selected rows

- [`vline()`](https://davidgohel.github.io/flextable/dev/reference/vline.md):
  a vertical line right of the selected columns

- [`hline_top()`](https://davidgohel.github.io/flextable/dev/reference/hline_top.md),
  [`hline_bottom()`](https://davidgohel.github.io/flextable/dev/reference/hline_bottom.md):
  the top and bottom of a table part

- [`vline_left()`](https://davidgohel.github.io/flextable/dev/reference/vline_left.md),
  [`vline_right()`](https://davidgohel.github.io/flextable/dev/reference/vline_right.md):
  the left and right of the table

To highlight cells with a frame:
[`surround()`](https://davidgohel.github.io/flextable/dev/reference/surround.md).

To remove borders:
[`border_remove()`](https://davidgohel.github.io/flextable/dev/reference/border_remove.md).

## Usage

``` r
border(
  x,
  i = NULL,
  j = NULL,
  border = NULL,
  border.top = NULL,
  border.bottom = NULL,
  border.left = NULL,
  border.right = NULL,
  part = "body"
)
```

## Arguments

- x:

  a 'flextable' object, see
  [flextable-package](https://davidgohel.github.io/flextable/dev/reference/flextable-package.md)
  to learn how to create 'flextable' object.

- i:

  row selector, see section *Row selection with the `i` parameter* in
  \<[`Selectors in flextable`](https://davidgohel.github.io/flextable/dev/reference/flextable_selectors.md)\>.

- j:

  column selector, see section *Column selection with the `j` parameter*
  in
  \<[`Selectors in flextable`](https://davidgohel.github.io/flextable/dev/reference/flextable_selectors.md)\>.

- border:

  border (shortcut for top, bottom, left and right)

- border.top:

  border top

- border.bottom:

  border bottom

- border.left:

  border left

- border.right:

  border right

- part:

  part selector, see section *Part selection with the `part` parameter*
  in
  \<[`Selectors in flextable`](https://davidgohel.github.io/flextable/dev/reference/flextable_selectors.md)\>.
  Value 'all' can be used.

## Examples

``` r
library(officer)
ftab <- flextable(head(mtcars))
ftab <- border(ftab, border.top = fp_border(color = "orange"))
ftab


.cl-d8bad469{}.cl-5430bca3{font-family:'DejaVu Sans';font-size:11pt;font-weight:normal;font-style:normal;text-decoration:none;color:rgba(0, 0, 0, 1.00);background-color:transparent;}.cl-7343b67c{margin:0;text-align:right;border-bottom: 0 solid rgba(0, 0, 0, 1.00);border-top: 0 solid rgba(0, 0, 0, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);padding-bottom:5pt;padding-top:5pt;padding-left:5pt;padding-right:5pt;line-height: 1.164;background-color:transparent;}.cl-8e0ee45a{width:0.75in;background-color:transparent;vertical-align: middle;border-bottom: 1.5pt solid rgba(102, 102, 102, 1.00);border-top: 1.5pt solid rgba(102, 102, 102, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);margin-bottom:0;margin-top:0;margin-left:0;margin-right:0;}.cl-ab5e566a{width:0.75in;background-color:transparent;vertical-align: middle;border-bottom: 0 solid rgba(0, 0, 0, 1.00);border-top: 1pt solid rgba(255, 165, 0, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);margin-bottom:0;margin-top:0;margin-left:0;margin-right:0;}.cl-c5f08ea7{width:0.75in;background-color:transparent;vertical-align: middle;border-bottom: 1.5pt solid rgba(102, 102, 102, 1.00);border-top: 1pt solid rgba(255, 165, 0, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);margin-bottom:0;margin-top:0;margin-left:0;margin-right:0;}


mpg
```
