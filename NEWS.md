# flextable 0.10.6

## new features

- 'Excel' output: `save_as_xlsx()` writes tables to a workbook, one to a
sheet, and `sheet_write_data()` adds one to a sheet of a workbook made with
`officer::read_xlsx()`. Every cell is written as rich text, with the
formatting of its content and of the cell (background, borders, alignments,
text direction); merged cells are merged and the widths of the columns set.
A sheet of 'Excel' has no caption: the caption of a table is left out, with a
warning, and `save_as_xlsx()` names the sheet after the table. Numbers are written as they are displayed,
as text, so that the decimal mark of the table is the one shown: they cannot
be summed in 'Excel'. A cell holds text: a line break and a tab are written
as the characters a cell shows, a link and markdown for Quarto (`as_qmd()`)
keep their text, and an image, an equation or a field are left out; one
warning names what was left out or lost. A column of the sheet that already
has another width keeps it, and a warning names it; `widths = FALSE` leaves
the widths of the sheet alone. A table may be named as the sheet of the
template ("Feuil1"). Requires 'officer' 0.7.11.

- `split_rows()`, `split_columns()` and `split_to_pages()` gain an argument
`oversized` for the groups of rows higher than the page (and the columns
wider than the page): by default they are kept whole and a single warning
names them, `"keep"` keeps them silently, `"split"` cuts the groups of rows
between their rows. They passed in silence, and the pages were higher or
wider than asked.
- `split_columns()` gains `group` (and `split_to_pages()` gains
`group_cols`): groups of columns kept together on a page, given by their
first columns or read in the merged cells of the header with `"header"`.
The groups of the header are nested, one level per header row: with
`oversized = "split"`, a group too wide is cut along the groups of the
next header row, then between its columns.
- A table can start a new page in 'Word' and RTF documents:
`set_table_properties(opts_word = list(page_break_before = TRUE))` sets the
'Word' paragraph option "Page break before" on its first row, or on its
caption when the caption is above the table. `body_add_flextable()` and
`rtf_add()` add before such a table an empty hidden paragraph that takes no
room: a table that fills its page leaves no blank page and two tables in a
row are not joined. `save_as_docx()` and `save_as_rtf()` gain
`page_break_before`: each table but the first (or its title) starts a new
page, for the pieces made by `split_to_pages()`. Requires 'officer' 0.7.10.
- New `split_sizes()`: the height of each group of rows, the width of each
group of columns and what is repeated on every page, measured as
`split_rows()`, `split_columns()` and `split_to_pages()` measure them, to
choose before splitting what to do with the groups that do not fit.
- `split_rows()` and `split_to_pages()`: `max_height` can be two values, the
height of the first page then of the next ones, for a first page that shares
its space with a title.

## changes

- PowerPoint: the caption of a table is left out with a warning, where it
was left out silently. A caption is a notion of a document (Word, RTF, PDF,
HTML): a slide has none, nor a sheet of 'Excel'. This applies to
`ph_with()`, `save_as_pptx()` and R Markdown documents rendered to
PowerPoint.

- Typst: lines have the height of a line in Word, the line height of the
font times the line spacing, as in the other outputs. Typst measured them
from the cap height to the baseline, so that tables were lower than in
Word, HTML or PDF; tables in Quarto documents rendered to Typst are now
higher.

## issues

- `save_as_image()` and `gen_grob()` no longer stop on a Word field
(`as_word_field()`): "missing value where TRUE/FALSE needed". A field has no
text, its width was measured as `NA`, and the line layout stopped on it. A
drawing has no field to compute, so the field is left out, as in HTML.
- `save_as_docx()` no longer starts the document with an empty paragraph.
It put one before every table, the first included, so that the first table
began one empty line (about 14 points) below the top of the page, where
`save_as_rtf()` puts it at the top. Tables after the first are still
separated by an empty paragraph, without which Word joins two tables that
touch.

- `save_as_rtf()` separates two tables with an empty paragraph, as
`save_as_docx()` does: without titles or `page_break_before`, the second
table started on the bottom border of the first, and the two read as one.

- `gen_grob()`, `save_as_image()` and `plot()` draw struck-through text: the
strike was never passed to the grid output, so a struck text came out
plain. A segment is drawn across the text at half the height of its lower
case letters, in its colour, also for superscripts, subscripts and text
broken across lines.

- a text both underlined and struck through lost its underline in HTML and
LaTeX: the strike replaced it (`text-decoration:line-through` alone,
`\\sout{}` alone). Both are now written, `text-decoration:underline
line-through` and `\\underline{\\sout{}}`, as Word, PowerPoint, RTF and
Typst already did.

- the documentation of `opts_pdf(float = )` and `ft.latex.float` now says
that only `'none'` lets a table break across pages: a floating or wrapped
table must fit on one page, and LaTeX drops the rows that do not fit (a
70-row table in `'float'` showed its first 37 rows).

- `footnote(inline = TRUE)` adds the notes to the last footer line only if
that line already holds notes (its text starts with a superscript) or is
empty. Any other line, a source or a total, is left alone and the notes get
a line of their own: they were glued to it (`"Source : comptaaPrix HT."`).
The separator `sep` now goes between the notes and no longer after the last
one (`"aPrix HT.; bRupture."` instead of `"aPrix HT.; bRupture.; "`).

- the documentation of `set_flextable_defaults(table.layout = )` said the
default was 'autofit'; it is 'fixed'.

- `fmt_signif_after_zeros()` rounds the digits it keeps after the leading
zeros, as asked in #572, instead of cutting them: `0.00000004567` gives
`"0.0000000457"` (it gave `"0.0000000456"`) and `1.2399` gives `"1.240"`
(it gave `"1.239"`). Values are rounded with `round()`, and a value whose
decimals all round away is shown as an integer: `9.9999` gives `"10"`.
`Inf` is shown as `"Inf"` (it gave `"."`). The last digit shown can differ
from previous versions.

- The `flextable-qmd` filter keeps, in 'Word' documents, the text around an
`as_qmd()` chunk that holds an image: the paragraph of the cell was
replaced by the chunk alone, and the text before and after it was lost
without a message. The paragraph properties of such a cell (alignment,
padding) are still those of the document.
- `save_as_typst()` compiles with embedded images over 30 KB: its base64
decoder, written in Typst, made one loop iteration per 4 characters and
Typst stops a loop after 10000 iterations ("loop seems to be infinite").
The decoder works by slices; a 1 MB image compiles.
- `split_rows()` and `split_to_pages()` on a table of one column: the pages
had a body that was no longer a data.frame, and could not be exported.
`add_body_row()` failed on a table of one column.
- `split_columns()` and `split_rows()` keep the merged cells: a merge was
lost on every page as soon as one merge of the part was cut. A merge cut
by a page is now merged on each page, its content shown on both sides
(a header "Visit 2" over three columns cut after the first one gives
"Visit 2" on both pages).
- LaTeX: backslashes in the text are written `\textbackslash{}`; they were
written `\textbackslash` and joined the letters after them into an undefined
command (`\bar` gave `\textbackslashbar`), which stopped the compilation.
- LaTeX: carets in the text are written `\textasciicircum{}`; they were
preceded by `\\`, a line break.
- LaTeX: the caption repeated on each page of a long table no longer
carries the bookdown label, which was defined several times.
- LaTeX: highlighted text has no margin around it anymore, and the
height of the font whatever the letters, as in HTML and Word.
- `gen_grob()` documentation: `cairo_pdf()` is no longer listed among the
devices that draw text as measured. Cairo devices round the width of each
character, so that text drifts as it gets longer; use a 'ragg', 'svglite'
or 'ggiraph' device (#739).
- The help page of `tab_settings()` explains how to align numbers on their
decimal mark in Word and RTF (#549, #635).
- HTML and PDF: an equation with `\tag{}` stopped the rendering of the table
("\tag works only in display equations", "\tag not allowed here"). The
equation is now displayed, without its number.

# flextable 0.10.5

## new features

- `split_rows()` and `split_to_pages()` accept `group = "keep_with_next"`:
the groups of rows kept together are read from the table, as set by
`paginate()` or `keep_with_next()`, so that a group is never split
between two pages.
- `as_equation()`: `width` and `height` are now optional. When they are not
provided, the size of the equation is computed with
`equatags::equation_size()` (equatags >= 0.4.0) from the equation and the
font size of the chunk, so that `autofit()`, `dim_pretty()` and `gen_grob()`
know it. Sizes provided keep the priority.
- `gen_grob()` draws equations with `equatags::equation_grob()` (R >= 4.3),
on the baseline of the text around them, with the colour and size of the
chunk.
- The style of equations follows the rule of Word in every output: the
display style (large fractions, limits above and below sums) when the
paragraph only contains equations, the inline style as soon as it contains
something else, even a space. HTML and LaTeX outputs use `\displaystyle` for
the display style, Word and PowerPoint outputs ask 'equatags' for the style
of each equation (argument `display` of `equatags::transform_mathjax()`),
and the size and `gen_grob()` use the same style.
- In Word, equations alone in their paragraph keep the alignment of the
paragraph and its left and right paddings: Word centered them and ignored the
paddings. They are written in a math paragraph (`m:oMathPara`) with the
alignment of the paragraph, and the paddings become margins of the cell.
In PowerPoint, they also keep the alignment of the paragraph: they were
centered.
- Consecutive equations of a paragraph with the same format are merged into
one equation, as Word lays them out: the spaces between their atoms apply,
for example the thin space before a large operator.
- `gen_grob()` measures text with the kerning of the fonts
(`gdtools::strings_sizes(kerning = TRUE)`), as devices draw it: right
aligned text ends at the edge of its cell and spaces after kerned words are
no longer too wide. Requires 'gdtools' >= 0.6.0.
- `gen_grob()` spaces lines as Word does: the height of a line is the line
height of its font (`gdtools::font_line_metrics()`, the single line spacing
of Word) multiplied by the line spacing, the space added by a line spacing
larger than 1 is below the line, and the chunks of a line (text of different
sizes, superscripts, images, equations) are placed on its baseline. Lines were
computed from the ink of the glyphs, so that they almost touched with a line
spacing of 1, and the chunks were centered in their line.
- HTML output spaces lines as Word does: the CSS `line-height` of a
paragraph is its line spacing multiplied by the line height of its fonts
(`gdtools::font_line_metrics()`, 1.15 for Arial) instead of the font size,
and the space added by a line spacing larger than 1 is moved below the lines.
- `autofit()`, `dim_pretty()` and `fit_to_width()` compute the height of a
line as Word does, the line spacing multiplied by the line height of the
font (`gdtools::font_line_metrics()`), instead of 1.2 times the font size
(or the height of the ink of the text, when larger).
- PowerPoint output spaces lines as Word does: PowerPoint spaces lines by the
line spacing times 1.2 times the font size, whatever the font; the line
spacing written is scaled by the line height of the font divided by 1.2
(95.8% for Arial in single spacing).
- PDF output now applies the line spacing: the `\baselineskip` was set
with the font size of each chunk, inside its group, and TeX used the one of
the document. It is set for each cell, as in Word: the line spacing times the
line height of the fonts.
- `gen_grob()` keeps room for borders as Word does: a horizontal border adds
its width to the height of its row, a vertical border between two columns is
centered on their boundary and moves the content of both cells by half its
width. Borders were drawn over the padding of the cells. Their width is now
the width set (it was about 7% wider).
- `gen_grob()` centers the content of cells between their top and bottom
paddings when they differ; it was centered in the cell.

## issues

- A border set on some of the columns of a horizontally merged cell, for
example with `hline_top(j = 2, part = "body")` under a header merged over
columns 1 and 2, was lost in HTML, PowerPoint, Typst and grid outputs
(Word, RTF and LaTeX already drew it): it was stored on a cell hidden by the
merge. It is now drawn by the cell below, under these columns only (#399).
- `split_columns()` distributed the columns with the widths of their
contents (`dim_pretty()`) instead of the widths of the table: after
`autofit()` the pages were wider than `max_width`, and with narrow columns
set by `width()` they held fewer columns than possible. The widths of the
table are now used.
- `split_rows()` measured the rows without wrapping their text: with columns
narrower than their text, the pages were higher than `max_height`. The
height of a row is now measured with its text wrapped at the widths of the
columns, as `gen_grob()` wraps it, without a graphic device.
- `split_columns()` with `rep_cols` moved the repeated columns to the
beginning of each page without their spans, widths and styles: a merged
header was shifted onto the wrong columns. They now move with their
columns; a merged header broken by a repeated column is unmerged.
- `gen_grob()` could draw the previous content of an image file rewritten
at the same path with the same size, very quickly (on Windows, within about
16 ms): the images kept for the session are now identified by the content
of their file, not by its modification time and size.
- Equations are no longer lost in RTF (`save_as_rtf()`, `to_rtf()`): they
were written as empty text. They are now images drawn by
`equatags::equation_grob()` (R >= 4.3), with the size, colour and style of
the chunk, and lowered so that their baseline is the baseline of the text
(Word follows this, LibreOffice puts the bottom of the image on the
baseline). Without 'equatags' or with an older R, the LaTeX source is
written as text, with a warning.
- Superscripts and subscripts (`as_sup()`, `as_sub()`) are placed as Word
places them with Arial and Liberation Sans: 65% of the font size, baseline
raised by 0.34 or lowered by 0.07 of the font size. In `gen_grob()`, they
were drawn with the rules of plotmath (larger, and much higher or lower than
in Word). In HTML, their shift depended on the font size of the page, not on
the one of the text: small superscripts were too high, large ones too low;
their size was 60% of the font size.
- `dim_pretty()` and `autofit()` applied the sizes given to chunks (images,
equations) to the wrong cells in tables with several columns.
- A flextable without any row (for example made from an empty data.frame
whose header was deleted) now stops with an explicit error in every output,
instead of an error of 'data.table'. The widths of its columns are kept, so
that a footer or a header can be added to it (#722).

# flextable 0.10.4

## new features

- new PDF option `padding_vertical` (in `set_flextable_defaults()` and in
`opts_pdf` of `set_table_properties()`). When TRUE, PDF output applies
`padding.top` and `padding.bottom` with the "fixed" layout, as the other
outputs do. They are ignored otherwise, so content taller than a text line,
such as a `minibar()`, touches the borders above it (#734). The option is
FALSE by default so that existing PDF tables keep their height; when
activating it, `arraystretch = 1` is recommended:
`set_flextable_defaults(padding_vertical = TRUE, arraystretch = 1)`.

## changes

- `as_image()` reads the size of 'png', 'jpeg' and 'gif' files from their
header with `officer::image_dims()`, without decoding the image: it is much
faster and package 'magick' is no longer needed for these formats. Other formats,
such as 'svg', still need 'magick'. This requires 'officer' >= 0.7.8.
- Tables drawn with `gen_grob()`, `save_as_image()`, `plot()` or
`wrap_flextable()` now have regular line heights: the height of a line depends
on its font and no longer on its letters. Lines made of small letters no longer
overlap, and rows no longer vary with their text. Tables are a little taller as
a result; use `line_spacing()` to adjust them. Word, PowerPoint, HTML and PDF
outputs do not change.
- These tables are also faster and lighter, especially with images. An image
used in many cells is now read once. With a large image repeated on 60 rows,
creating the table takes 0.5 s instead of 11 s, drawing it 0.25 s instead of
2.6 s, and it uses 135 MB of memory instead of 5.6 GB. Tables with wrapped text
are faster too.
- In these tables, a word wider than its cell now starts on a new line and is only
split there if it is still too wide, as in HTML output. It used to start on the
current line.

## issues

- `wrap_flextable(flex_body = TRUE)`: body rows are now aligned with the
categories of a discrete y axis. They filled the whole panel, while ggplot2 adds
an expansion of 0.6 at each end of a discrete axis, so that rows were more and
more shifted from their category towards the top and the bottom. Argument
`expand` is now used for rows too. A footer is now placed below the panel
instead of taking space on the body. With `panel = "full"` or `"rows"`, the whole
table now fits in the panel: it overflowed below it by the height of the header.
- With knitr option `root.dir` (R Markdown or Quarto), images of PDF and Typst
outputs (`as_image()`, `minibar()`, ...) and tables rendered as images in other
formats were written in `root.dir` instead of the directory of the document,
and the document could not find them (#735).
- In HTML, equations made with `as_equation()` are now drawn at the size of
the text of their cell, as in Word and PowerPoint: the stylesheet of KaTeX made
them 21% larger.
- In Word and PowerPoint, equations made with `as_equation()` now get the font
size and the color of their cell or of `props`. They were drawn with the default
size of the document (12 pt in Word, 18 pt in PowerPoint) and in black. This
needs 'equatags' >= 0.3.0; with an older version, equations keep the previous
behavior.
- `gen_grob()`, `save_as_image()` and `plot()` no longer fail on a table with a
single cell, for example a one-column table with one row and no header, or a row
whose cells are all merged.
- `gen_grob()` no longer fails with a cell containing consecutive line breaks
(`"a\n\nb"`), or a line break just after a wrapped line. Empty lines are now
displayed.
- In `gen_grob()`, spaces written after a line break are now always kept, as
they are in the text.
- `as_flextable()` on 'rtables' objects now keeps together the smallest
labelled groups in Word and RTF, instead of the top level groups only.
With two levels of labels (e.g. parameter then visit), a parameter was a
single group of possibly hundreds of rows: Word pushed the table to the
next page, leaving its title alone, then broke the pages anywhere. The
label of a parent group is kept with its first child group.

# flextable 0.10.3

## issues

- fix tests for caption: newer pandoc versions add bookmarks to paragraphs next 
to tables that are not table captions, which made the bookmark counts fail 
on CRAN.

# flextable 0.10.2

## issues

- `fit_columns()` no longer exceeds `max_width` when a heading spans several
columns. A merged cell only has to fit across the columns it covers, but its
longest word was imposed as a minimum width on each of them, so a header
merged over seven columns could make the table more than twice as wide as
requested (#731). Also, it no longer warns about column floors exceeding 
`max_width` when the table fits it exactly, a rounding error away.


# flextable 0.10.1

## new features

- the HTML output is now deterministic: two renderings of the same flextable
produce the same bytes, as content-addressed caches and reproducible reports
need. The CSS class names are computed from the formatting properties they
stand for instead of being drawn at random, so a same style also keeps the
same class name from one table to another.

## issues

- Word, PowerPoint and RTF outputs: formatting properties could be assigned
to the wrong cells, paragraphs or runs (alignments, borders or highlight
colors swapped between styles). The styles were matched back to the cells by
position, through a grouping that does not preserve it.
- Typst output now honors `set_table_properties(width, align)`: the table
takes the requested share of the available width (with `layout = "autofit"`)
and is aligned accordingly, centered by default (#730).
- Typst output: footer rows are no longer repeated on every page; they are
printed once at the end of the table, as in Word and PDF outputs.


# flextable 0.10.0

## new features

- flextable now supports Typst output: tables are printed automatically in
Quarto documents with `format: typst` and `save_as_typst()` exports one or more
flextables to a standalone `.typ` file.
- new function `indentation()` to set first-line (`first_line`) and hanging
(`hanging`) paragraph indents in cells. The properties can also be set with
`style(pr_p = fp_par(...))` (requires officer >= 0.7.5). Supported in Word,
HTML, PowerPoint, RTF, PDF, Typst and grid outputs (#704).
- new function `repair_docx()` to repair Word files produced by Quarto
(`format: docx`) or `rmarkdown::word_document()` when tables contain images
or hyperlinks; pandoc writes these files without resolving the image and
hyperlink references and Word can not open them. The officer rewrite also
processes sections, footnotes, custom styles, list markers and poured
documents. flextable now also emits a warning in that situation (#711).

## issues

- the `ulem` LaTeX package is now loaded with the `normalem` option, so that
`\emph` (italic) text outside the table is no longer rendered as underlined in
PDF output (#726).

# flextable 0.9.12

## issues

- PDF/LaTeX cell fonts are now selected with `\fontspec` instead of
`\global\setmainfont`. The latter re-ran the math font machinery on every
cell, which could exhaust LaTeX math alphabets and break compilation when a
document contained many equations before the table (#636).
- `dim_pretty()` height estimates now account for line spacing and
border widths.
- `padding.left` and `padding.right` are now supported in PDF/LaTeX output.
- `delete_rows()` and `delete_columns()` no longer reset all spans
unconditionally. `span_free()` is now only triggered when the
deletion actually breaks a merged cell, preserving existing
merge structures in all other cases.
- fix Shadow DOM handling for paged.js contexts, again
- Image chunks (`as_image()`, `colformat_image()`, `plot_chunk()`, `gg_chunk()`,
`grid_chunk()`) gain an `alt` parameter for alternative text. Alt text is 
rendered in DOCX (`descr` attribute) and HTML (`alt` attribute) output.

## new features

- new function `fit_columns()` constrains total table width by shrinking
  columns proportionally. Text wraps inside narrower cells; font sizes are
  unchanged. Columns that cannot shrink below their longest word are clamped
  at that floor and remaining space is iteratively redistributed among
  unclamped columns. A `no_wrap` argument lets specific columns keep their
  optimal width.
- function `paginate()` gains a new option `"starts"` for argument `group_def`.
  When used, `group` is an integer vector of body row indices where new groups
  begin; page breaks are allowed before these rows.
- New functions `split_columns()` and `split_rows()` to split a flextable
  into a list of flextables that fit within a given width or height.
  `split_columns()` accepts column names, indices, or formulas for `rep_cols`,
  allowing users to choose which columns to repeat and in what order.
  `split_rows()` supports a `group` argument to keep row groups together
  across pages; header and footer are repeated on every page.
- new function `split_to_pages()` combines `split_rows()` and `split_columns()`
  in a single call for convenient two-dimensional pagination.
- new method `as_flextable()` for 'rtables' `TableTree` and `ElementaryTable`
  objects. The conversion maps formatted content, column spans, alignments,
  indentation and footnotes to flextable features. Use `split_to_pages()` on
  the result for pagination.

# flextable 0.9.11

## new features

- new function `wrap_flextable()` enables integration with 'patchwork' layouts.
Flextable objects can be combined with 'ggplot2' plots using `+`, `|`, and `/`
operators. Table headers and footers are aligned with plot panel areas. The
`panel` argument controls alignment (`"body"`, `"full"`, `"rows"`, `"cols"`)
and the `space` argument controls sizing (`"free"`, `"fixed"`, `"free_x"`,
`"free_y"`). `flex_body` stretches body rows to match a neighbouring plot's
panel height; `flex_cols` stretches data columns to match the panel width.
`just` controls horizontal alignment (`"left"`, `"right"`, `"center"`)
when the table is narrower than the panel. S3 methods `ggplot_add.flextable`
and `as_patch.flextable` are registered so that `plot + flextable` works
transparently.
- new function `theme_borderless()` applies a minimal theme with no borders,
bold header, and standard column alignment.
- support strikethrough formatting with `fp_text_default()`.
- new function `as_strike()` to apply strikethrough formatting to text chunks.
- new function `compact_summary()` to create a compact summary of a data.frame
that can be transformed as a flextable with `as_flextable()`.
- `summarizor()`: when using `overall_label` with multiple `by` columns,
an overall level is now added for each grouping column (not only the last one).
This produces margins at every nesting level, including a grand total.
- `footnote()` gains a `symbol_sep` argument to insert a separator
between multiple footnote symbols in the same cell (#699).
- new function `as_qmd()` to embed Quarto markdown (cross-references,
bold/italic, links, math, inline code) inside flextable cells.
Works with HTML, PDF and Word outputs. New function `use_flextable_qmd()`
installs the companion `flextable-qmd` Lua filter extension in
the Quarto project.

## Known limitations

- PDF/LaTeX: a table row whose content is taller than a page cannot be
split across pages (#548). This is a fundamental constraint of LaTeX's
`longtable` environment, which only supports page breaks between rows,
not within a single row. HTML and Word outputs are not affected.

## Internals

- Strings metrics are now computed with `gdtools::strings_sizes()` instead of
`m_str_extents()` and `str_metrics()`, goal is to let 'gdtools' use only 'systemfonts'
and be simplified.

## Issues

- fix Shadow DOM handling for paged.js contexts (e.g. pagedown):
tables marked with `no-shadow-dom` are no longer moved into a
Shadow DOM, restoring visibility when the document contains
LaTeX equations (pagedown#332).
- line breaks (`\n`) in captions now render correctly in PDF/LaTeX
output (#663).
- images in google docs should now be sized as expected
- specifying a `word_style` for a paragraph style works now.
The `word_style` values will be ignored if flextable is process by 'rmarkdown'
or 'quarto'.
- `as_flextable.tabulator()`: the N= counts in column headers are now
displayed when there are multiple grouping columns (previously limited
to a single grouping column).
- `footnote()` no longer errors when the row selector `i` matches
zero rows (#712).
- footnote symbols no longer clash with rotated cells in HTML
output (#713).
- PDF/Quarto: the `fontspec` LaTeX package is no longer included when
the PDF engine is `pdflatex`, fixing compilation errors in Quarto
documents using `pdf-engine: pdflatex` (#701, #707). Engine detection
now also reads `QUARTO_EXECUTE_INFO` (Quarto >= 1.8) and nested YAML
(`format > pdf > pdf-engine`).
- inner borders of vertically merged cells no longer show in PDF
output when background color is set (#673).
- PDF/Quarto: footer repetition and longtable part ordering now work
correctly with the default container (`none`) in Quarto output.
- `merge_v()`: vertically merged cell labels now appear at the top of
the merged range in PDF/LaTeX output instead of the bottom (#654).
- vertical alignment (`valign`) in merged cells now works correctly in
PDF/LaTeX output when rows have different heights (#639). Content is
placed in the first (top), middle (center), or last (bottom) row of the
merged range; `\multirow` is no longer used as it miscalculates offsets
with unequal row heights.
- using `by` of `summarizor()` referring to two columns, one of which has
only one unique value no longer causes and error when passed on to 
`as_flextable()`.

# flextable 0.9.10

## new features

- It is now possible to not repeat headers'rows along Word pages
by using `set_table_properties(opts_word = list(repeat_headers = FALSE))`.

## Issues

- fix `format_fun.default` so that it works with logical columns.

## Change

- `print.flextable(preview = "log")` use `str()` to show first values of data
instead of `print()` so that when there are ggplot2 v4 objects in the table, the 
print is not failing.

# flextable 0.9.9

## new features

- `proc_freq` gains new argument `count_format_fun` to let control the function 
that format the count values.

## Issues

- fix compatibility issue with rmarkdown::word_document and quarto introduced with
version `0.9.8`.

## Changes

- Defunct previously deprecated functions `as_raster()`, `lollipop()` 
  and `set_formatter_type()`.
- Definitively forbid usage of empty symbol `''` with footnotes. Users should 
  use `add_footer_lines()` instead.

# flextable 0.9.8

## Issues

- `tab_settings()` is now using j argument as expected (#635)
- doc inconsistency for `set_table_properties()` with layout that defaults to 
"fixed".
- add_header_row produced an error after using `delete_column()` (#676)
- `fmt_signif_after_zeros()` fixed issue with 0 rounding
- `proc_freq` supports now non syntactically names

# flextable 0.9.7

## new features

- Added support for labelled datasets.

## Changes

- The `fix_border_issues` function is now useless for users, as it is now 
called automatically before printing.

## Issues

- fix caption issue that came with no version of bookdown (issue #645),
'bookdown' management of caption has been simplified.
- fix vertical overlapping lines with grid output (issue #644)
- fix broken internal links in PDF file, probably due to a change in knitr or 
rmarkdown (issue #632)
- fix right outer border issue in grid format (issue #650)
- fix `flextable_to_rmd()` issue with images in pdf (issue #651)
- fix `flextable_to_rmd()` issue with local chunk `eval` option (issue #631)
- `proc_freq` can now display only the table percentages without the count 
using `include.table_count = FALSE`.
- bring back support for 'pagedown' with `pagedown >= 0.20.2`
- flextable now applies defined text-format to empty cells for Word and
Powerpoint outputs.

# flextable 0.9.6

## Changes

- `headers_flextable_at_bkm()` and `footers_flextable_at_bkm()` are defunct.
- `flextable_to_rmd()` is now using `knit_child()` for safer usage from `for`
  loops or `if` statements.
- Add explanation about caption limitations in the manual of functions
  `save_as_image()` and `ph_with.flextable()`.
- Deprecate `as_raster()` since `gen_grob()` is easier to use and render
  nicer.
- BREAKING CHANGE: in `align()`, the default argument value for `align` is now
  `"left"`, rather than `c("left", "center", "right", "justify")`. This
  returns the default value to how it was in older versions of {flextable}.
    - in `align()`, use of the old default `align` argument could cause an
      error if the number of columns being adjusted was not a multiple of 4.
    - The documentation specified that `align` had to be a single value, when
      it could actually accept multiple values. This is why a default value of
      `c("left", "center", "right", "justify")`, was problematic. This
      documentation has now been updated and new examples included in the
      documentation.
    - The default `align` argument will now apply left alignment to all
      columns in the body.
    - If the user specifies an alignment that is invalid, a error will be
      displayed.
    - The `path` argument now has a signature of `part = c("body", "header",
      "footer", "all")`, but because only a single value can be selected, it
      will pick `"body"` by default, as before.
- Deprecate `lollipop()` since it produces (ugly) results that can be replaced
by nice results with `gg_chunk()` or `grid_chunk()`.

## Issues

- fix issue with `as_image()` when the table contains no text.
- fix font instruction issue with PDF and quarto
- fix issue with Quarto detection and R > 4.4
- fix `align()` issue with recycling and update documentation
that was wrong about argument `align` that is vectorized over 
columns.

# flextable 0.9.5

## new features

- new functions `tab_settings()` to set tabulation marks configuration
for Word and RTF. It works with `officer::fp_tabs()`.
- new function `fmt_signif_after_zero()` to round significant figures after zeros.

## Issues

- `summarizor()` don't stop anymore if table only contain discrete columns.
- `as_flextable.data.frame()` supports 'data.table'
- `footnote()` handle undefined `ref_symbols` argument
- `delete_rows()` does not delete rows if the row selection is empty
- improve `gen_grob()` alignments when wrapping text
- fix horizontal border issue with `gen_grob()` when cells are vertically merged
- Word captions set with `set_caption()` can have no bookmark and have
autonumber used together.

## Changes

- default `tabcolsep` is now set to 2.
- Deprecate `set_formatter_type()`.
- renovate `fmt_2stats()` so that it uses global flextable settings, 
i.e. digits, etc.
- refactoring of data structure for content
- footer along pages in PDF are now deactivated by default. It can be 
activated with command `set_table_properties(opts_pdf = list(footer_repeat = TRUE))`.
- more argument checkings in `as_chunk()`

# flextable 0.9.4

## Issues

- `ph_with.flextable()` formats widths and heights correctly.
- move image shown in add_footer to footnote where it should be.
- update the documentation and automatically change alignment
'justify' to 'left' for latex output.
- borders'width for grid output are fixed

## new features

- new functions `delete_columns()` and `delete_rows()` 
to let users delete rows or columns.
- `save_as_image()` now supports svg export with 'svglite'.

# flextable 0.9.3

## new features

- The `summarizor()` function has been enhanced to offer three new options: 
  - an empty `by` argument meaning 'no grouping,' 
  - the ability for users to select numeric statistics to display ("mean_sd," "median_iqr," "range"), 
  - and the option to specify whether or not to show all NA counts.

## Changes

- `as_flextable.data.frame()` always shows the number of rows even if less than 10 
(because I need it!).

## Issues

- Make sure 'gfm' format is rendered as an image.
- As adviced by Ben Bolker, functions `as_flextable.lm()`, `as_flextable.gam()`,
`as_flextable.glm()`, `as_flextable.merMod()` and `as_flextable.htest()`
now respect the global value of `getOption("show.signif.stars")`.
- new argument `add.random` in `as_flextable.merMod()` to let add or not
random effects in the final table.
- drop superfluous semicolons when include.row_percent = FALSE
- Super and subscripts are now correctly
rendered in PDF (thanks to Philippe Grosjean).
- argument `max_iter` of function `fit_to_width` is not
ignored anymore.

## Internals

- rename technical column `part` to `.part` so that
column named `part` can be used.

# flextable 0.9.2

## Issues

- rmarkdown expect list of dependencies to be unnamed.
This property is used in HTML or LaTeX deps resolution to know 
when to be recursive 
- `dim_pretty()` returns correct numbers when not 'inches'
- `as_flextable.table()` now propagates `...` as expected
- pdf: when table was on two pages, there were duplicated caption entries,
this is fixed thanks to Christophe Dervieux and Nick Bart. Repeating 
the caption along pages can be desactivated with command 
`set_table_properties(opts_pdf = list(caption_repeat = FALSE))`.
- `as_flextable()` now works on tabular objects and `R < 4.1`.
- `to_html(type = "img")` now use the correct width and height

## Changes

- bookdown has now bookmarks associated with captions and flextable benefits
from this feature.
- In 'Quarto' captions are ignored, which make Quarto captions valid with HTML
and PDF outputs; the responsibility for managing captions lies with the
Quarto framework itself. It does not work with Quarto for Word and should be
possible with Quarto `1.4`.
- `as_flextable.tabular()` now generate tabulated content only if the sub group
contains more than a single row. When possible, row titles are tabulated.

## Deprecated functions

- The functions `footers_flextable_at_bkm` and `headers_flextable_at_bkm` are deprecated.
Instead, we recommend using the `prop_section()` and `block_list()` functions from the `officer` package as alternative solutions. These functions provide more reliable and flexible options for managing footers and headers. 

# flextable 0.9.1

## breaking change

- parameter `keepnext` and `ft.keepnext` are defunct, they are replaced
by function `paginate()` that enable nice pagination of tables across pages 
or `keep_with_next()` to get total control over rows pagination.

## new features

- add RTF support for captions.
- `set_flextable_defaults()` gains parameter `pct_digits` 
(number of digits for percentages) that will be used in relevant 
functions (only `proc_freq()` for now).
- new method `as_flextable.table()`.
- new functions `fmt_dbl()`, `fmt_int()` and `fmt_pct()`.
- Support for Word and RTF pagination with function `paginate()`

## internals

- refactor proc_freq and support 1d frequency table

## issues

- colname `type` is now possible when using `tabulator()`.
- value for html dependancies parameter is a list of html-dep as expected.
This solves issue for blogdown and pkgdown introduced in the previous version.
- fix `save_as_html()` ugly default title.
- fix alignment issues when rows are horizontally merged in PDF

# flextable 0.9.0

## new features

- add RTF support for captions.
- enable new labels with `set_header_labels()` from a simple
un-named vector.
- function `set_formatter()` now accepts single function to 
be applied to all columns.
- HTML output now can capture google fonts if installed with 
`gdtools::register_gfont()`.
- refactor `save_as_html()`: use rmarkdown and add google fonts
if possible (See `gdtools::register_gfont()`).

## issues

- fix `as_flextable.tabular(spread_first_col=TRUE)`

# flextable 0.8.6

In short: 

- RTF support, 
- revealjs support,
- preserve all aspects within Quarto html format
- use grid graphics for saving as png (no need for "webshot" or "webshot2" packages)
- support for `tables::tabular()`: "Computes a table of summary statistics, cross-classified by various variables"

## new features

- add RTF support with `officer::rtf_add()`.
- new convert `tables::tabular()` to flextable with new 
function `as_flextable.tabular()`.
- add `to_html.flextable()` to make easy embedding of 
flextable results in HTML (with 'ggiraph' for example).
- add global setting `border.width` (see `?set_flextable_defaults()`) 
and set its default value to .75, this setting is 
used in theme functions. The old default value was hard coded 
to 1 and can be defined during the whole R session with
`set_flextable_defaults(border.width = 1)`.

## internals

- drop 'base64enc' dependency and use 'officer' functions
as replacement. 
- Use `officer_url_encode()` to encode URL in office files.
- refactor `knit_print.flextable()` and related functions. 
- drop webshot dependency to produce images, now using package
'ragg'.
- refactor captions: knitr context now updates the caption 
instead of managing caption value and defined knitr 
options.
- use shadow in all HTML output generated via knitr 
(i.e. 'Quarto' and 'R Markdown').

## issues

- support revealjs (and probably all RMD formats that generate HTML)
- fix cell's vertical alignments in latex
- fix detection of non transparent background table in latex so that
the correct lines instructions (hhlines or clines) are being used.
- fix `headers_flextable_at_bkm()` and `footers_flextable_at_bkm()`

# flextable 0.8.5

## changes

- use pkgdown features instead of images shots 
in the manual examples. The website now shows
flextable results.

## issues

- fix issue with flextable_to_rmd and pdf introduced in `0.8.4`.
- fix caption issue with Word and `body_add_flextable()`.

# flextable 0.8.4

## new features

- new argument `expand_single` in `as_flextable.tabulator()`. If `FALSE`,
groups with only one row will not be expanded with a title row.
- argument `labels` of `labelizor()` now support functions in 
addition to named vectors.
- `as.character()` now returns the HTML string of the table
- new method `as_flextable` for data.frame using `df_printer()` function
implementation.

## Issues

- fix mis-calculated columns widths in latex
- fix horizontal lines in latex tables
- adapt latex table container to quarto changes
- Word caption: autonumber works without bookmark

# flextable 0.8.3

## new features

- new argument `expand_single` in `as_grouped_data()`. If FALSE, groups with only one
row will not be expanded with a title row.
- new functions `fmt_avg_dev()`, `fmt_header_n()`, `fmt_n_percent()` and renaming of `fmt_2stats()` 
to `fmt_summarizor()` to help working with `tabulator()`. `tabulator()` has also new
internal values that allow N=xxx notes and automatic labels.
- function `set_table_properties()` is now the recommanded way to set
arguments related to format options and alignment in a document. It is
supposed to replace "knitr" chunk options `ft.align`, `ft.split`,
`ft.keepnext`, `ft.tabcolsep`, `ft.arraystretch`, `ft.latex.float`,
`ft.shadow`, `fonts_ignore` although they are all still
supported.
This allows less interaction with the 'R Markdown' or 'Quarto'
eco-system and let to define it globally with `set_flextable_defaults()`.
- HTML scrolling can be activated by calling `set_table_properties()` and 
providing a *scroll* value for argument `opts_html`: 
`opts_html = list(scroll = list(height = "500px",freeze_first_column = TRUE))`.
- new function `grid_chunk()` to let users add grid graphics
- functions `add_header_row()`, `add_footer_row()`, `add_body_row()`,
`add_header_lines()` and `add_footer_lines()` 
now supports formatted paragraph made with `as_paragraph()`.
- captions: support for simple text in addition to `as_paragraph()`
- `summarizor()` can now be transformed directly as a flextable 
with method `as_flextable()`.

## Issues

- fix issue with keepnext and `body_add_flextable()`
- fix issue of misordered chunks with `prepend_chunks()`
- argument 'unit' is dropped in `line_spacing()` as it is expected to be a ratio

## Changes

- `ft.keepnext` now default to FALSE as lot of users had issues
with this option.
- function `xtable_to_flextable()` is removed (use `as_flextable()`)

# flextable 0.8.2

## Issues

- prevent docx captions test when pandoc version 
is "2.9.2.1" (on CRAN Flavor r-devel-linux-x86_64-fedora-gcc).

# flextable 0.8.1

## Issues

- fix warning with subscript and superscript #456
- prevent usage of gregexec if R < 4.1
- fix for rdocx captions

# flextable 0.8.0

## new features

- flextable now supports "Grid graphics" output format. See `gen_grob()`.
- `labelizor()` is a new function to help change text by labels. 
- add support for paragraph settings (made with `fp_par()`) in captions with `set_caption()`.
- captions are now made with `as_paragraph()`
- caption alignments and keep_with_next is now computed instead of being provided by user
- alternative text for Word tables with word_title and word_description 
by calling `set_table_properties()` or setting values to knitr chunk options `tab.alt.title` and `tab.alt.description`.
- Word and HTML captions paragraphs settings can be defined by using `set_caption()`. 
The alignment of the paragraph can be different from the alignment of the table 
with the argument `align_with_table=FALSE`.
- new theme 'APA', `theme_apa` (@rempsyc #426)
- method `as_flextable.tabulator()` gains an argument `spread_first_col` to enable 
spreading of the first column of the table as a line separator.
- fix doc links to functions from other packages for future releases

## Issues

- fix caption issue resulting from a clash with variable name 'n' (#443)
- Quarto support
- fix as_grouped_data() with date columns (#438)
- fix footnotes spread over separate lines when 'inline' (#442)
- fix missing caption with rmarkdown pdf output
- fix first horizontal borders repeated issue with Word output
- add empty paragraphs between tables in `save_as_docx()` to avoid Word confusion
- fix `fortify_width()` calculation



# flextable 0.7.3

## new features

- function `as_flextable.tabulator()` gained an argument `label_rows` used for 
labels to display in the first column names, i.e. the *row* column names.
- new function `shift_table()` to produce Shift Tables used used in 
clinical trial analysis ready to be used by `tabulator()`.
- `as_image()` don't need anymore parameters `width` and 
`height` if package 'magick' is available.

## Changes

- `plot.flextable` now default to *grid Graphics*. It produce a plot object 
that can be used with packages 'ggplot2', 'patchwork' and 'cowplot'. The raster 
version made with 'webshot' and 'magick' pachages is still available, use `plot(..., method = "webshot")`. 


## Issues

- fix top borders correction (for docx and pptx)
- check that used colors do not contain NA
- fix HTML scrolling that is always visible to Windows users
- fix "cs.family", "hansi.family" and "eastasia.family" for Word
- fix anti-selectors for bg/color/highlight, a regression from version 0.7.2
- when HTML and layout "autofit", output width is not set when width has been 
defined to 0 to avoid unnecessary word breaks (#429).


## Changes

- pptx output is constructed with top and bottom margins whose value is 
  top and bottom padding of the paragraph and there is no more borders copies 
  while rendering. 
- add visual tests with doconv
- footnote can not be used with "" symbols, use `add_footer_lines()` instead.

# flextable 0.7.2

## Issues

- fix selector issue with numeric values (#409)


# flextable 0.7.1

## new features

* function `as_flextable()` has now methods for 
lm, glm, models from package 'lme' and 'lme4',
htest (t.test, chisq.test, ...), gam, kmeans and pam.
* new function `use_model_printer()` to set model automatic 
printing as a flextable in an R Markdown document.
* new function `add_body_row()` to add a row in the body part 
with eventually merged/spanned columns.  
* new function `tabulator_colnames()` to get column names 
of a `tabulator` object.
* new function `prepend_chunks()` to prepend chunks of content
in flextable cells as with `as_paragraph()` but without 
replacing the whole content.
* addition of chunk function `as_word_field()` to let add 'Word' computed
values into a flextable, as `as_word_field(x = "Page")` for a page number.
* new function `separate_header()` to Separate collapsed 
colnames into multiple rows.
* Functions `autofit()` and `dim_pretty()` now support newlines.
* `autofit()` and `dim_pretty()` now have an argument `hspans` 
to help specify how horizontally spanned cells should affect 
the results.
* PDF output now supports various floating placement options with 
knitr option `ft.latex.float`, supported values are 'none' 
(the default value), 'float', 'wrap-r', 'wrap-l', 
'wrap-i' and 'wrap-o'.
* HTML output have now a scrool bar if width does not fit in the 
container. This can be switch off by using the knitr 
option `ft.htmlscroll = FALSE`.
* `tabulator()` can display any columns before and 
after the columns of displayed aggregations.

## Issues

* fix append_chunks usage by adding `i`, `j` and `part` 
at the end of the function arguments, after the `...`.
* add forgotten `supp_data` in the result table of `tabulator()`
* merged horizontal borders are now visible in PowerPoint (#378)
* PowerPoint 'soft returns' are now real 'soft returns'. (#379)
* mapping between argument `j` and `source` when color is a function 
(in `bg()`, `highlight()` and `color()`) is now based on colnames 
to avoid mistake while mapping. #395
* Fix issue with footnotes forcing rectangular extent for selection; 
thanks to Sean Browning
* fix horizontal and vertical alignements when rotating paragraphs for 
pptx, docx and html outputs
* links in pptx and docx are not transformed anymore.
* fix handling of special characters in latex
* vertically merged cells now wrap text into the paragraph 


## Changes

* refactor the code for pptx and docx output

# flextable 0.7.0

## new features

* new function `append_chunks()` to append chunks of content
in flextable cells as with `as_paragraph()` but without 
replacing the whole content.
* new function `tabulator()` and its method 
`as_flextable.tabulator()` that help the creation 
of tables used in life science industry. It also 
comes with function `summarizor()` and sugar function 
`fmt_2stats()`.
* `empty_blanks()` gained arguments `width` so that users can also 
set blank columns' width.
* pass `...` to `format()` function when using `colformat_num()`. It 
makes possible to use arguments for `format()`, for example 
`colformat_num(drop0trailing = TRUE)`.
* add knitr chunk option `ft.keepnext` and parameter `keepnext` 
to function `body_add_flextable()` that enable the Word option 
'keep rows together', so that page break within a table is 
avoided when possible.
* new function `add_latex_dep()` to manually add flextable latex 
dependencies to the knitr session.

## Issues

* fix Rd files which when converted to HTML had `<img>` entries with
invalid width attributes e.g. `width=40\%`.

## Changes

* In a bookdown context and without package officedown, it is not possible to keep 
the cross-references as they are provided by bookdown and to provide a
real Word cross-reference on table captions (the reference number only is displayed).
That's why when using bookdown without package officedown : 1. Word auto-numbering is 
desactivated and 2. caption prefix formatting feature.

# flextable 0.6.10

## new features

* add function `df_printer` that can be used via the `df_print` option 
of R Markdown documents or by calling `use_df_printer()`.
* add support to knitr table options `tab.cap.fp_text` to let format caption prefix 
in function `opts_current_table()`.
* Applies existing formatting properties to new header/footer lines

## Issues

* fix convertion when unit = "mm"
* fix regression with captions when bookdown generate a 'Word' document #354
* fix highlight for PowerPoint

## Enhancement

* Theme functions behavior is now more detailed in the manual.

# flextable 0.6.9

## new features

* add "nan" option in formatting functions  
`colformat_*` and `set_flextable_defaults`.
* new function `surround()` to ease the highlighting 
of specific cells with borders.
* add "pdf" option for previewing a flextable in PDF 
with `print(x, preview ="pdf")`.

## Issues

* fix width with border overlaps in pdf
* chunks are now ordered as expected in pdf
* markdown can be used in table captions in R Markdown documents

# flextable 0.6.8

## Issues

* fix issue with border spaces and widths in HTML output. #343 
* fix tests obfuscations with "pandoc-citeproc" that was not necessary.

# flextable 0.6.7

## new features

* tab.lp is now a knitr supported chunk option and can be use to change the 
label prefix for the table sequence id when a caption is used. See 
https://github.com/davidgohel/officedown/issues/71.
* support for `tab.topcaption` that let modify the table caption 
position from "top" (TRUE) to "bottom" (FALSE). 
* add helper function `before()` to ease addition of `hline()` before some values 
to match with.

## Issues

* fix issue with white spaces instead of empty borders in HTML output
* fix issue with missing top or right border in LaTeX output (thanks to huaixv for the fix)
* Table cells containing square braces were causing errors (thanks to Nick Bart for the fix)
* fix proc_freq error when include.row_percent, include.table_percent and include.column_percent are 
all set to FALSE.

# flextable 0.6.6

## new features

* add argument `ft.shadow = TRUE` to htmltools_value so that 
shadow dom can not be used.
* add arguments "cs.family", "hansi.family" and "eastasia.family" to `fontname`.
* add "line_spacing" to defaults formatting properties (see `set_flextable_defaults(line_spacing=1)`)

## Issues

* fix issue with spaces in latex - see #314
* fix issue with powerpoint hyperlinks - see #310
* fix issue with conditional color with scale - see #309

# flextable 0.6.5

## new features

* add function `as_equation` for 'MathJax' equations.
* add argument `text_after` to function `flextable_to_rmd` to let append 
any text to the produced flextable.

# flextable 0.6.4

## new features

* export of `chunk_dataframe` for those who want to create functions that work with 
 `as_paragraph`.
* in R Markdown for Word, bookmarks are now added to captions when output format is from bookdown
* shadow hosts HTML elements get the class `flextable-shadow-host`.
* `set_flextable_defaults` now accept argument `padding` that set values for padding 
top, bottom, left and right.
* new functions `colorize`, `as_highlight`
* functions `nrow_part` and `ncol_keys` are now exported

## Issues

* fix for minibar when all values are equal to zero (thanks to Martin Durian)
* fix URLs formatted incorrectly in Word and PowerPoint (thanks to David Czihak)

# flextable 0.6.3

## new features

* `compose` has a new argument `use_dot` to let 
use `.` and loop over columns 
* new function `init_flextable_defaults()`
* inst/mediasrc/man-figures.R can also be used for visual testing 
with `git diff`

## Issues

* fix line spacing with pdf output
* Now `colformat_num` calls the `format` function on the numeric values 
(integer and float) which are therefore displayed as in console R. This function
is used during the creation of a flextable so that by default the content of the
cells is the same as that displayed in console R.

# flextable 0.6.2

## changes

* new documentation! See at https://ardata-fr.github.io/flextable-book/


## new features

* `merge_v` has a new argument `combine` to let use j columns 
be used as a single value (all values are pasted).
* new function `add_body` for adding rows into a flextable body
* new function `colformat_image` for images in flextable
* new method `as_flextable` for `gam` models
* function `set_flextable_defaults` gained 4 new arguments 
 `post_process_pdf`, `post_process_html`, `post_process_docx` 
 and `post_process_pptx` to enable flextable post-treatments 
 conditionned by the output format.
* new helper functions `fp_text_default` and `fp_border_default`.


## Issues

* fix encoding issue with Windows platforms
* bring back caption into the table
* fix overlapping issue with hline_top #244
* fix `\n` and `\t` usage for pdf

# flextable 0.6.1

## new features

* HTML flextable are now isolated from the document CSS (except caption which 
is copied before).

## Issues

* correction of latex tables which resulted in a centering of the following text.
* minor correction for density graphs inserted in tables
* fix suffix/prefix usage in colformat_* functions

## changes

* drop defunct functions.


# flextable 0.6.0

## new features

* flextable now supports PDF/latex output format.
* new function `highlight()` for text highlighting color
* new function `set_flextable_defaults()` to set some default 
formatting properties, i.e. default border color, font color, padding, decimal.mark ...
* `save_as_docx` gained a new argument `pr_section` to define page 
layout with section properties, `save_as_html` can now output more than 
a single table.
* `colformat_` functions now use default values and filter columns that 
are irrelevant (i.e. if colformat_num, only numeric values are formatted). 
Also, new `colformat_` functions have been implemented (`colformat_date`, `colformat_datetime`
and `colformat_double`).
* new functions `plot_chunk` and `gg_chunk` to add miniplots or ggplots into a flextable

## changes

* defunct of `ph_with_flextable()`
* use pandoc's raw attribute when possible within "R Markdown" documents.

## Issues

* fix bug in HTML output with invalid css when locale makes decimal separator not `.`
* `fix_border_issues` is the last instruction of all theme functions so that borders 
are corrected if some cells have been merged.
* caption was always printed in bookdown and now it's conditionned by 
testing if `tab_props$cap` has a value.
* fix missing tfoot tag in HTML output

# flextable 0.5.11

## Changes

* HTML code is now minimized as CSS styles are now used instead of inline CSS.

## new features

* save_as_html now accepts argument `encoding`
* line spacing (for Word and PowerPoint) or line height (for  HTML) can now be
defined with function `line_spacing()` (or with function `style()`).

## Issues

* selection when i or j was integer(0) was resulting to all rows, it's now fixed. To
select all rows or columns, use `i = NULL` or `j = NULL`, to select none, `i = integer(0)` or
`j = integer(0)`.
* tab were not displayed when output was HTML

# flextable 0.5.10

## new features

* flextable captions in Word can be auto-numbered and bookmarked
* function `footnote` is now able to add inline footnotes
* support for bookdown references
* new as_flextable methods for lm and glm objects and xtable (replacing `xtable_to_flextable()`)
* new sugar function `continuous_summary()`: summarize continuous columns in a flextable
* function `autofit` can now use only some parts of the tables. This allows
for example to no longer have gigantic columns by not taking into account the "footer" part that is often composed of long texts.
* bookdown and xaringan HTML outputs should now be rendered as expected - table css has been overwritten.
* new function `set_table_properties` lets adapt flextable size as "100%", "50%" of the available width
for Word and HTML.

## Changes

* manual pages have been improved and illustrations are added
* `bg()` and `color()` now accept functions (i.e. `scales::col_numeric()`)

# flextable 0.5.9

## Changes

* defunct of `display()`
* rename arg 'formater' to 'formatter' of `as_chunk` (#152)

## Internal

* drop `officer::fp_sign` importation that was not used anymore so that officer can
 drop digest dependency.


# flextable 0.5.8

## Changes

* deprecation of `display()`.
* defunct of `ph_with_flextable_at()`
* function `knit_to_wml()` has new arguments `align`, `split` and `tab.cap.style`
* function `htmltools_value()` has a new argument `ft.align`

## new features

* new function `flextable_html_dependency` to get flextable htmltools::htmlDependancy. This is
necessary to output flextables in html R Markdown documents from loop or other nested operations.


## Issues

* fix issue #188, add_rows error that came with version 0.5.7


# flextable 0.5.7

## new features

* new suger functions `save_as_docx`, `save_as_pptx` that lets users export flextable objects
  to PowerPoint or Word documents.

## Changes

* merge_v can use hidden columns.
* new function `hrule` to control how row heights should be
  understood (at least, auto, exact)
* Allow unused values in set_header_labels - PR #172 from DanChaltiel
* deprecation of ph_with_flextable_at, ph_with_flextable will be deprected in the next release

## Issues

* fix issue #180, background color of runs transparency issue with googlesheet
* fix issue #157, issue with rotate and HTML output


# flextable 0.5.6

## Issues

* force officer >= 0.3.6
* fix rounding issue for css borders


# flextable 0.5.6

## new features

* new function `lollipop` that lets users add mini lollipop chart to flextable
  (kindly provided by github.com/pteridin)
* function `proc_freq` got a new argument `weight` to enable weighting of results.
* function `as_flextable.grouped_data()` has now an argument `hide_grouplabel` to
let not print the group names.

## Issues

* let footnotes symbols be affected by style functions (related to #137)
* enable usage of 'webshot2' instead of 'webshot'. It enable better screenshots. It
  can be specified with argument `webshot` in function `save_as_image` or with
  chunk option `webshot="webshot2"`.

# flextable 0.5.5

## new features

* new function `knit_to_wml` to let display flextables from non top level
 calls inside R Markdown document.
* ph_with method for flextable object. This enable `ph_location*` usage
  and make placement into slides easier.
* new function `fit_to_width` to fit a flextable to a maximum width
* `set_caption` can now be used with R Markdown for Word document and caption
  style can be defined with chunk option `tab.cap.style`.

## Issues

* fix issue with `save_as_image` with R for Windows

# flextable 0.5.3

## new features

* new functions to render flextable in plot (see `plot`), as an image (see `save_as_image`)
  and raster for ggplot2 (see `as_raster`).
* new function `footnote` to ease footnotes management
* colformat functions are suporting i argument now for rows selection.

# flextable 0.5.2

## new features

* new function `valign` to align vertically paragraphs in cell
* new function `proc_freq` that mimic SAS proc freq provided by Titouan Robert.
* new function `linerange` to produce mini lineranges.

## Issues

* fix issue with `set_footer_df`

# flextable 0.5.1

## Issues

* fix issue with font colors in powerpoint
* fix issues with colors for Windows RStudio viewer


## new features

* new themes functions `theme_alafoli()` and `theme_vader()`
* new functions `align_text_col()` and `align_nottext_col()` to align
  columns by data type
* new functions `merge_h_range()` to merge a set of columns row by row
* new functions `fix_border_issues()` fix issues with borders when cells are merged
* new functions `add_header_row()`, `add_footer_row()`, `add_header_lines()`
 and `add_footer_lines()` to add easily data in header or footer.
* new generic function `as_flextable()` to let develop new flextable functions
* new function `as_grouped_data()` and its method `as_flextable()` to
  create row titles to separate data in a flextable.


# flextable 0.5.0

## Improvement

* new arguments `values` for functions `set_header_labels` and `set_formatter`
* styles functions now support injection of more than a single value
* this version a big refactoring and got rid of R6

## new features

* new function `compose` that will replace `display`
* new function `set_caption` only available for html output

# flextable 0.4.7

## new features

* `knit_print()` can be used with rmarkdown when rendering to PowerPoint.

## Issues

* fix issue with `regulartable` and logical columns

# flextable 0.4.6

## new features

* a new helper function `body_replace_flextable_at_bkm` to
  replace a bookmarked paragraph by a flextable.
* new functions `colformat_*` to make content formatting easier.
  It also deals with NA.

## Improvement

* Documentation `format.flextable` method so that users can create
  their components.
* new knitr chunk options `ft.align` to align tables in
  `rmarkdown::word_document` and `ft.split` to activate Word
  option 'Allow row to break across pages'.

## Issues

* fix issue (unordered and duplicated chunk of text) in function `display()`


# flextable 0.4.5

## Improvement

* flextable will not be split across rows at a page break in Word documents.

## Issues

* fix border rendering with `vline()`
* empty data.frame are no more generating an error

# flextable 0.4.4

## new features

* Soft return `\n` is now supported. Function `autofit` and `dim_pretty` do not
  support soft returns and may return wrong results (\n will be considered as "").
* format function for flextable objects.

## Issues

* fix border rendering with `border_outer()`


# flextable 0.4.3

## new features

* new functions: `hyperlink_text()` to be used with `display`, `font()`
* new functions `hline*()` and `vline*()` and many new helper functions
  to be used instead of borders.

## Improvement

* manuals have been refactored


## Issues

* fix display issue when a cell was containing NA


# flextable 0.4.2

## new features

* new function `xtable_to_flextable()` that is returning
  a flextable from an xtable object.
* function `htmltools_value()` is exported for shiny applications.

# flextable 0.4.1

## new features

* flextables have now a footer part


# flextable 0.4.0

## new features

* new function `knit_print()` to render flextable in rmarkdown.

## Changes

* function tabwid() is deprecated in favor of a knit_print implementation.
* list of dependencies has been reduced.

# flextable 0.3

## new features

* new function `regulartable`, faster and simpler than `flextable`

## Issues

* characters <, > and & are now html encoded
* fix columns widths when output format is HTML

# flextable 0.2

## new features

* new function `ph_with_flextable_at` to add a flextable at any position in a slide.
* new function `merge_at` is providing a general way of merging cells.
* new theme function: `theme_box()`

## Changes

* function display() now works with a mustache template

## Issues

* fix fontsize when part == "all"

