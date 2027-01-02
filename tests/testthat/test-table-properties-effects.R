# Each property of set_table_properties() is read in what the document
# receives, not in the object: an option that is stored and never written
# passes a test that only reads the object.

ft <- flextable(head(cars, 3))
wml <- function(x) flextable:::gen_raw_wml(x)
html <- function(x) flextable:::gen_raw_html(x)
typst <- function(x) flextable:::gen_raw_typst(x)
latex <- function(x) flextable:::knit_to_latex(x, bookdown = FALSE)
rtf <- function(x) {
  path <- tempfile(fileext = ".rtf")
  save_as_rtf(x, path = path)
  paste(readLines(path, warn = FALSE), collapse = "\n")
}
with_pdf_engine <- function(engine, code) {
  ns <- asNamespace("rmarkdown")
  old <- rmarkdown::metadata
  unlockBinding("metadata", ns)
  assign("metadata", list("pdf-engine" = engine), envir = ns)
  on.exit({
    assign("metadata", old, envir = ns)
    lockBinding("metadata", ns)
    knitr::opts_knit$set("quarto.version" = NULL)
  })
  flextable:::fake_quarto()
  force(code)
}

test_that("layout and width reach every format that has them", {
  x <- set_table_properties(ft, layout = "autofit", width = .5)
  expect_match(html(x), "table-layout:auto;width:50%;", fixed = TRUE)
  expect_match(wml(x), '<w:tblLayout w:type="autofit"/>', fixed = TRUE)
  expect_match(wml(x), '<w:tblW w:type="pct" w:w="2500"/>', fixed = TRUE)
  expect_match(typst(x), "columns: (25%, 25%)", fixed = TRUE)
  expect_warning(str <- rtf(x), class = "flextable_left_out")
  expect_match(str, "\\trautofit1", fixed = TRUE)
  expect_match(rtf(ft), "\\trautofit0", fixed = TRUE)
})

test_that("align reaches every format that has a container", {
  x <- set_table_properties(ft, align = "right")
  expect_match(html(x), "tabwid_right", fixed = TRUE)
  expect_match(wml(x), '<w:jc w:val="right"/>', fixed = TRUE)
  expect_match(typst(x), "#align(right)", fixed = TRUE)
  expect_match(latex(x), "\\begin{longtable}[r]", fixed = TRUE)
  expect_match(rtf(x), "\\trqr", fixed = TRUE)
})

test_that("opts_html reaches the HTML", {
  x <- set_table_properties(
    ft,
    opts_html = list(
      extra_css = "outline:1px solid red;",
      extra_class = "my-class",
      scroll = list(height = "200px", freeze_first_column = TRUE, add_css = "color:blue;")
    )
  )
  str <- html(x)
  expect_match(str, "outline:1px solid red;", fixed = TRUE)
  expect_match(str, "my-class", fixed = TRUE)
  expect_match(str, "200px", fixed = TRUE)
  expect_match(str, "color:blue;", fixed = TRUE)
  expect_match(str, "sticky", fixed = TRUE)
})

test_that("split and repeat_headers reach Word and RTF", {
  no_split <- set_table_properties(ft, opts_word = list(split = FALSE))
  expect_match(wml(no_split), "<w:cantSplit/>", fixed = TRUE)
  expect_match(rtf(no_split), "\\trkeep", fixed = TRUE)
  split <- set_table_properties(ft, opts_word = list(split = TRUE))
  expect_no_match(wml(split), "<w:cantSplit/>", fixed = TRUE)
  expect_no_match(rtf(split), "\\trkeep", fixed = TRUE)

  expect_match(wml(ft), "<w:tblHeader/>", fixed = TRUE)
  expect_match(rtf(ft), "\\trhdr", fixed = TRUE)
  no_repeat <- set_table_properties(ft, opts_word = list(repeat_headers = FALSE))
  expect_no_match(wml(no_repeat), "<w:tblHeader/>", fixed = TRUE)
  expect_no_match(rtf(no_repeat), "\\trhdr", fixed = TRUE)
})

test_that("page_break_before reaches Word and RTF", {
  x <- set_table_properties(ft, opts_word = list(page_break_before = TRUE))
  expect_match(wml(x), "<w:pageBreakBefore/>", fixed = TRUE)
  expect_match(rtf(x), "\\pagebb", fixed = TRUE)
})

test_that("opts_pdf reaches the LaTeX", {
  expect_match(
    latex(set_table_properties(ft, opts_pdf = list(tabcolsep = 7))),
    "\\setlength{\\tabcolsep}{7pt}",
    fixed = TRUE
  )
  expect_match(
    latex(set_table_properties(ft, opts_pdf = list(tabcolsep = 2.5))),
    "\\setlength{\\tabcolsep}{2.5pt}",
    fixed = TRUE
  )
  expect_match(
    latex(set_table_properties(ft, opts_pdf = list(arraystretch = 2))),
    "\\renewcommand*{\\arraystretch}{2",
    fixed = TRUE
  )
  expect_match(
    latex(set_table_properties(ft, opts_pdf = list(float = "float"))),
    "\\begin{table}",
    fixed = TRUE
  )
  expect_match(
    latex(set_table_properties(ft, opts_pdf = list(default_line_color = "red"))),
    "\\arrayrulecolor[HTML]{FF0000}",
    fixed = TRUE
  )
  x <- set_caption(ft, "A caption")
  expect_false(identical(
    latex(set_table_properties(x, opts_pdf = list(caption_repeat = FALSE))),
    latex(x)
  ))
  x <- add_footer_lines(ft, "A footer")
  expect_false(identical(
    latex(set_table_properties(x, opts_pdf = list(footer_repeat = TRUE))),
    latex(x)
  ))
  expect_false(identical(
    latex(set_table_properties(ft, opts_pdf = list(padding_vertical = TRUE))),
    latex(ft)
  ))
})

test_that("fonts_ignore of a table is read, and starts from the session default", {
  x <- font(ft, fontname = "Arial", part = "all")
  with_pdf_engine("xelatex", {
    expect_match(flextable:::gen_raw_latex(x, quarto = TRUE), "\\fontspec{Arial}", fixed = TRUE)
    ignored <- set_table_properties(x, opts_pdf = list(fonts_ignore = TRUE))
    expect_no_match(flextable:::gen_raw_latex(ignored, quarto = TRUE), "fontspec", fixed = TRUE)

    old <- set_flextable_defaults(fonts_ignore = TRUE)
    on.exit(do.call(set_flextable_defaults, old), add = TRUE)
    y <- font(flextable(head(cars, 3)), fontname = "Arial", part = "all")
    expect_true(y$properties$opts_pdf$fonts_ignore)
    expect_no_match(flextable:::gen_raw_latex(y, quarto = TRUE), "fontspec", fixed = TRUE)
    back <- set_table_properties(y, opts_pdf = list(fonts_ignore = FALSE))
    expect_match(flextable:::gen_raw_latex(back, quarto = TRUE), "\\fontspec{Arial}", fixed = TRUE)
  })
})

test_that("word_title and word_description reach Word, each on its own", {
  str <- wml(set_table_properties(ft, word_title = "a & b", word_description = "D"))
  expect_match(str, '<w:tblCaption w:val="a &amp; b"/>', fixed = TRUE)
  expect_match(str, '<w:tblDescription w:val="D"/>', fixed = TRUE)
  expect_match(wml(set_table_properties(ft, word_title = "T")), 'w:tblCaption w:val="T"', fixed = TRUE)
  expect_match(wml(set_table_properties(ft, word_description = "D")), 'w:tblDescription w:val="D"', fixed = TRUE)
})

test_that("a wrong value stops set_table_properties() with its name", {
  expect_error(set_table_properties(ft, align = "middle"), "`align` must be one of", fixed = TRUE)
  expect_error(set_table_properties(ft, layout = c("fixed", "autofit")), "`layout` must be", fixed = TRUE)
  expect_error(set_table_properties(ft, width = -1), "`width` must be a number from 0 to 1, not -1.", fixed = TRUE)
  expect_error(set_table_properties(ft, width = NA_real_), "`width` must be", fixed = TRUE)
  for (flag in c("split", "repeat_headers", "page_break_before")) {
    expect_error(
      set_table_properties(ft, opts_word = setNames(list(NA), flag)),
      sprintf("`%s` must be TRUE or FALSE, not NA.", flag),
      fixed = TRUE
    )
  }
  for (flag in c("caption_repeat", "footer_repeat", "fonts_ignore", "padding_vertical")) {
    expect_error(
      set_table_properties(ft, opts_pdf = setNames(list("yes"), flag)),
      sprintf("`%s` must be TRUE or FALSE", flag),
      fixed = TRUE
    )
  }
  expect_error(set_table_properties(ft, opts_pdf = list(tabcolsep = NA_real_)), "`tabcolsep` must be", fixed = TRUE)
  expect_error(set_table_properties(ft, opts_pdf = list(default_line_color = "nocolour")), "`default_line_color` must be a colour", fixed = TRUE)
  expect_error(set_table_properties(ft, opts_html = list(extra_class = 1)), "`extra_class` must be", fixed = TRUE)
})

test_that("an unknown element of an opts_* list or of scroll is refused", {
  expect_error(set_table_properties(ft, opts_html = list(extracss = "x")), "`extracss` is not an element of `opts_html`, which takes: extra_css, scroll, extra_class.", fixed = TRUE)
  expect_error(set_table_properties(ft, opts_html = list(scroll = list(heigth = 1))), "`heigth` is not an element of `scroll`", fixed = TRUE)
  expect_error(set_table_properties(ft, opts_word = list(spilt = TRUE)), "`spilt` is not an element of `opts_word`", fixed = TRUE)
  expect_error(set_table_properties(ft, opts_pdf = list(tabcolesp = 1)), "`tabcolesp` is not an element of `opts_pdf`", fixed = TRUE)
})

test_that("each call sets all the properties again", {
  x <- set_table_properties(ft, align = "right", opts_pdf = list(tabcolsep = 9))
  x <- set_table_properties(x, layout = "autofit")
  expect_equal(x$properties$align, get_flextable_defaults()$table_align)
  expect_equal(x$properties$opts_pdf$tabcolsep, get_flextable_defaults()$tabcolsep)
})
