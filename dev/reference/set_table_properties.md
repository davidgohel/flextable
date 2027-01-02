# Set table layout and width properties

Set table layout and table width. Default to fixed algorithm.

If layout is fixed, column widths will be used to display the table;
`width` is ignored.

If layout is autofit, column widths will not be used; table width is
used (as a percentage).

Each call sets all the properties of the table: an argument, or an
element of an `opts_*` list, that is not given takes its default value
again, from
[`set_flextable_defaults()`](https://davidgohel.github.io/flextable/dev/reference/set_flextable_defaults.md),
and what an earlier call set is lost. Give all the properties of a table
in one call.

A wrong value stops the call, with its name and what it can be, and so
does a name that is not an element of `opts_html`, `opts_word`,
`opts_pdf` or `scroll`.

## Usage

``` r
set_table_properties(
  x,
  layout = "fixed",
  width = 0,
  align = NULL,
  opts_html = list(),
  opts_word = list(),
  opts_pdf = list(),
  word_title = NULL,
  word_description = NULL
)
```

## Arguments

- x:

  a 'flextable' object, see
  [flextable-package](https://davidgohel.github.io/flextable/dev/reference/flextable-package.md)
  to learn how to create 'flextable' object.

- layout:

  'autofit' or 'fixed' algorithm. Default to 'fixed'. An 'autofit'
  layout lets HTML, Word, LaTeX, Typst and RTF work out the widths of
  the columns from their content. In LaTeX, a column then takes the
  width of its content and its text is not wrapped: a long text can make
  the table wider than the page. A slide, a sheet of 'Excel' and an
  image have no such layout: there the columns keep the widths of the
  table, and a warning says so; measure them with
  [`autofit()`](https://davidgohel.github.io/flextable/dev/reference/autofit.md)
  or set them with
  [`width()`](https://davidgohel.github.io/flextable/dev/reference/width.md).

- width:

  The parameter has a different effect depending on the output format.
  Users should consider it as a minimum width. In HTML, it is the
  minimum width of the space that the table should occupy. In Word, it
  is a preferred size and Word may decide not to strictly stick to it.
  It is used only with an 'autofit' layout. LaTeX, RTF, PowerPoint,
  'Excel' and an image have no place for it, and a warning says so when
  it is set. Its default value is 0, as an effect, it only use necessary
  width to display all content.

- align:

  alignment in document (Word, HTML, PDF, Typst and RTF), supported
  values are 'left', 'center' and 'right'. A slide, a sheet and an image
  have no container to align a table in: it is ignored there, without a
  warning.

- opts_html:

  html options as a list. Supported elements are:

  - 'extra_css': extra css instructions to be integrated with the HTML
    code of the table.

  - 'scroll': NULL or a list if you want to add a scroll-box.

    - Use an empty list to add an horizontal scroll. The with is fixed,
      corresponding to the container's width.

    - If the list has a value named `height` it will be used as height
      and the scroll will happen also vertically. The height will be in
      pixel if numeric, if a string it should be a valid css measure.

    - If the list has a value named `freeze_first_column` set to `TRUE`,
      the first column is set as a *sticky* column.

    - If the list has a value named `add_css` it will be used as extra
      css to add, .i.e: `border:1px solid red;`.

  - 'extra_class': extra classes to add in the table tag

- opts_word:

  Word options as a list. Supported elements are:

  - 'split': Word option 'Allow row to break across pages' can be
    activated when TRUE.

  - 'repeat_headers': the header rows are repeated at the top of each
    page, in Word and RTF, when TRUE ('Word' option 'Repeat as header
    row'). Default is TRUE.

  - 'page_break_before': the table starts a new page, in Word and RTF,
    when TRUE ('Word' paragraph option 'Page break before' on its first
    row, or on its caption when the caption is above the table).
    [`body_add_flextable()`](https://davidgohel.github.io/flextable/dev/reference/body_add_flextable.md)
    and
    [`rtf_add()`](https://davidgohel.github.io/officer/reference/rtf_add.html)
    add before the table an empty hidden paragraph that takes no room,
    so that a table that fills its page leaves no blank page and two
    tables in a row are not joined. With 'bookdown' and 'Quarto'
    captions, the page break stays on the table.

- opts_pdf:

  PDF options as a list. Supported elements are:

  - 'tabcolsep': space between the text and the left/right border of its
    containing cell.

  - 'arraystretch': height of each row relative to its default height,
    the default value is 1.5.

  - 'padding_vertical': if TRUE, `padding.top` and `padding.bottom` are
    applied with the "fixed" layout. The default value is FALSE for
    backward compatibility (rows height only depends on 'arraystretch').
    When activated, `arraystretch = 1` is recommended.

  - 'float': type of floating placement in the PDF document, one of:

    - 'none' (the default value), table is placed after the preceding
      paragraph.

    - 'float', table can float to a place in the text where it fits best

    - 'wrap-r', wrap text around the table positioned to the right side
      of the text

    - 'wrap-l', wrap text around the table positioned to the left side
      of the text

    - 'wrap-i', wrap text around the table positioned inside edge-near
      the binding

    - 'wrap-o', wrap text around the table positioned outside edge-far
      from the binding

    Only 'none' lets a table break across pages. A floating or wrapped
    table must fit on one page: LaTeX can not break a float, and the
    rows that do not fit are lost (the log only says "Float too large
    for page"). Keep 'none' for a table that can be longer than a page.

  - 'fonts_ignore': if TRUE, the fonts of the table are not written, and
    pdf-engine 'pdflatex' can be used instead of 'xelatex' or 'lualatex'
    without a warning. If pdflatex is used, fonts are ignored because
    they are not supported by pdflatex, whereas with the xelatex and
    lualatex engines they are. Default is the value of
    `set_flextable_defaults(fonts_ignore = )`.

  - 'caption_repeat': a boolean that indicates if the caption should be
    repeated along pages. Its default value is `TRUE`.

  - 'footer_repeat': a boolean that indicates if the footer should be
    repeated along pages. Its default value is `FALSE`.

  - 'default_line_color': default line color, restored globally after
    the flextable is produced.

- word_title:

  alternative text for Word table (used as title of the table)

- word_description:

  alternative text for Word table (used as description of the table)

## Note

PowerPoint output ignore 'autofit layout'.

## See also

[`flextable()`](https://davidgohel.github.io/flextable/dev/reference/flextable.md),
[`as_flextable()`](https://davidgohel.github.io/flextable/dev/reference/as_flextable.md),
[`autofit()`](https://davidgohel.github.io/flextable/dev/reference/autofit.md),
[`knit_print.flextable()`](https://davidgohel.github.io/flextable/dev/reference/knit_print.flextable.md)

Other functions for flextable size management:
[`autofit()`](https://davidgohel.github.io/flextable/dev/reference/autofit.md),
[`dim.flextable()`](https://davidgohel.github.io/flextable/dev/reference/dim.flextable.md),
[`dim_pretty()`](https://davidgohel.github.io/flextable/dev/reference/dim_pretty.md),
[`fit_columns()`](https://davidgohel.github.io/flextable/dev/reference/fit_columns.md),
[`fit_to_width()`](https://davidgohel.github.io/flextable/dev/reference/fit_to_width.md),
[`flextable_dim()`](https://davidgohel.github.io/flextable/dev/reference/flextable_dim.md),
[`height()`](https://davidgohel.github.io/flextable/dev/reference/height.md),
[`hrule()`](https://davidgohel.github.io/flextable/dev/reference/hrule.md),
[`ncol_keys()`](https://davidgohel.github.io/flextable/dev/reference/ncol_keys.md),
[`nrow_part()`](https://davidgohel.github.io/flextable/dev/reference/nrow_part.md),
[`width()`](https://davidgohel.github.io/flextable/dev/reference/width.md)

## Examples

``` r
library(flextable)
ft_1 <- flextable(head(cars))
ft_1 <- autofit(ft_1)
ft_2 <- set_table_properties(ft_1, width = .5, layout = "autofit")
ft_2


.cl-4a2c2edd{table-layout:auto;width:50%;}.cl-5430bca3{font-family:'DejaVu Sans';font-size:11pt;font-weight:normal;font-style:normal;text-decoration:none;color:rgba(0, 0, 0, 1.00);background-color:transparent;}.cl-7343b67c{margin:0;text-align:right;border-bottom: 0 solid rgba(0, 0, 0, 1.00);border-top: 0 solid rgba(0, 0, 0, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);padding-bottom:5pt;padding-top:5pt;padding-left:5pt;padding-right:5pt;line-height: 1.164;background-color:transparent;}.cl-036092ba{background-color:transparent;vertical-align: middle;border-bottom: 1.5pt solid rgba(102, 102, 102, 1.00);border-top: 1.5pt solid rgba(102, 102, 102, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);margin-bottom:0;margin-top:0;margin-left:0;margin-right:0;}.cl-6bdf2fa2{background-color:transparent;vertical-align: middle;border-bottom: 1.5pt solid rgba(102, 102, 102, 1.00);border-top: 1.5pt solid rgba(102, 102, 102, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);margin-bottom:0;margin-top:0;margin-left:0;margin-right:0;}.cl-58ce5142{background-color:transparent;vertical-align: middle;border-bottom: 0 solid rgba(0, 0, 0, 1.00);border-top: 0 solid rgba(0, 0, 0, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);margin-bottom:0;margin-top:0;margin-left:0;margin-right:0;}.cl-15c91ab3{background-color:transparent;vertical-align: middle;border-bottom: 0 solid rgba(0, 0, 0, 1.00);border-top: 0 solid rgba(0, 0, 0, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);margin-bottom:0;margin-top:0;margin-left:0;margin-right:0;}.cl-4eb1644c{background-color:transparent;vertical-align: middle;border-bottom: 1.5pt solid rgba(102, 102, 102, 1.00);border-top: 0 solid rgba(0, 0, 0, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);margin-bottom:0;margin-top:0;margin-left:0;margin-right:0;}.cl-b29941ab{background-color:transparent;vertical-align: middle;border-bottom: 1.5pt solid rgba(102, 102, 102, 1.00);border-top: 0 solid rgba(0, 0, 0, 1.00);border-left: 0 solid rgba(0, 0, 0, 1.00);border-right: 0 solid rgba(0, 0, 0, 1.00);margin-bottom:0;margin-top:0;margin-left:0;margin-right:0;}


speed
```
