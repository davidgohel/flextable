# The transparency of a colour, in a format that has no place for it ----

half <- function() {
  ft <- flextable(data.frame(a = c("x", "y")))
  ft <- highlight(ft, i = 1, j = "a", color = "#FFCC9980")
  bg(ft, i = 2, j = "a", bg = "#0000FF80")
}

test_that("Word, RTF, LaTeX and Excel say once that transparency is left out", {
  for (write in list(
    function(ft) gen_raw_wml(ft),
    function(ft) save_as_rtf(ft, path = tempfile(fileext = ".rtf")),
    function(ft) gen_raw_latex(ft),
    function(ft) save_as_xlsx(ft, path = tempfile(fileext = ".xlsx"))
  )) {
    w <- character(0)
    withCallingHandlers(
      write(half()),
      officer_left_out = function(c) {
        w <<- c(w, conditionMessage(c))
        invokeRestart("muffleWarning")
      }
    )
    w <- w[grepl("transparency", w, fixed = TRUE)]
    expect_length(w, 1)
    expect_match(w, "transparency (2 colours, written opaque)", fixed = TRUE)
  }
})

test_that("an opaque or a fully transparent colour says nothing", {
  ft <- highlight(flextable(data.frame(a = "x")), color = "#FFCC99")
  ft <- bg(ft, bg = "transparent")
  expect_no_warning(gen_raw_wml(ft))
})

test_that("the option silences it", {
  withr::local_options(officer.left_out_warnings = FALSE)
  expect_no_warning(gen_raw_wml(half()))
})

test_that("Typst keeps the alpha of a colour", {
  path <- tempfile(fileext = ".typ")
  expect_no_warning(save_as_typst(half(), path = path))
  typ <- paste(readLines(path), collapse = "")
  expect_match(typ, 'fill: rgb("0000FF80")', fixed = TRUE)
  expect_match(typst_rgb(c("#FFCC99", "#FFCC9980")), "^FFCC99(80)?$")
})

test_that("Typst writes the background of a text, alpha kept", {
  ft <- flextable(data.frame(a = c("x", "y", "z")))
  ft <- highlight(ft, i = 1, j = "a", color = "#FFCC99")
  ft <- highlight(ft, i = 2, j = "a", color = "#FFCC9980")
  path <- tempfile(fileext = ".typ")
  save_as_typst(ft, path = path)
  typ <- paste(readLines(path), collapse = "")
  expect_match(typ, '#highlight(fill: rgb("FFCC99"))[#text(', fixed = TRUE)
  expect_match(typ, '#highlight(fill: rgb("FFCC9980"))[#text(', fixed = TRUE)
  expect_equal(lengths(regmatches(typ, gregexpr("#highlight(", typ, fixed = TRUE))), 2)
})

test_that("Excel says once that the background of a text is left out", {
  ft <- highlight(flextable(data.frame(a = c("x", "y"))), j = "a", color = "yellow")
  w <- character(0)
  withCallingHandlers(
    save_as_xlsx(ft, path = tempfile(fileext = ".xlsx")),
    officer_left_out = function(c) {
      w <<- c(w, conditionMessage(c))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 1)
  expect_match(w, "Excel: text background (2)", fixed = TRUE)
})

# The layout of the whole table ----

said_left_out <- function(expr) {
  w <- character(0)
  withCallingHandlers(expr, officer_left_out = function(c) {
    w <<- c(w, conditionMessage(c))
    invokeRestart("muffleWarning")
  })
  w
}

test_that("an autofit layout is said where it has no equivalent", {
  ft <- set_table_properties(flextable(head(cars, 2)), layout = "autofit")
  pptx <- add_slide(officer::read_pptx(), layout = "Title and Content", master = "Office Theme")
  w <- said_left_out(ph_with(pptx, ft, location = officer::ph_location_type()))
  expect_length(w, 1)
  expect_match(w, "PowerPoint: autofit layout", fixed = TRUE)
  expect_match(w, "autofit()", fixed = TRUE)
  w <- said_left_out(save_as_xlsx(ft, path = tempfile(fileext = ".xlsx")))
  expect_match(w, "Excel: autofit layout", fixed = TRUE)
  w <- said_left_out(gen_grob(ft))
  expect_match(w, "a drawing: autofit layout", fixed = TRUE)
  # honoured there
  expect_length(said_left_out(gen_raw_wml(ft)), 0)
  expect_length(said_left_out(gen_raw_latex(ft)), 0)
})

test_that("a table width is said where it is lost", {
  ft <- set_table_properties(flextable(head(cars, 2)), layout = "autofit", width = .9)
  w <- said_left_out(gen_raw_latex(ft))
  expect_match(w, "LaTeX: table width (0.9)", fixed = TRUE)
  expect_match(w, "width()", fixed = TRUE)
  w <- said_left_out(save_as_rtf(ft, path = tempfile(fileext = ".rtf")))
  expect_match(w, "RTF: table width (0.9)", fixed = TRUE)
  w <- said_left_out(save_as_xlsx(ft, path = tempfile(fileext = ".xlsx")))
  expect_match(w, "Excel: autofit layout and table width (0.9)", fixed = TRUE)
  expect_length(said_left_out(gen_raw_wml(ft)), 0)
})

test_that("a fixed layout, the default, says nothing", {
  ft <- flextable(head(cars, 2))
  expect_length(said_left_out(save_as_xlsx(ft, path = tempfile(fileext = ".xlsx"))), 0)
  expect_length(said_left_out(gen_raw_latex(ft)), 0)
})

# keep_with_next and row heights in LaTeX and Typst ----

test_that("LaTeX ends a row kept with the next with \\\\*", {
  ft <- keep_with_next(flextable(head(cars, 3)), i = 1:2, value = TRUE)
  x <- gen_raw_latex(ft)
  expect_equal(lengths(regmatches(x, gregexpr(" \\\\*", x, fixed = TRUE))), 2)
})

test_that("LaTeX says a row height is left out", {
  ft <- hrule(height(flextable(head(cars, 2)), height = 1), rule = "exact")
  w <- said_left_out(gen_raw_latex(ft))
  expect_match(w, "LaTeX: row height (2)", fixed = TRUE)
  expect_length(said_left_out(gen_raw_latex(flextable(head(cars, 2)))), 0)
})

test_that("Typst writes an exact height and says a minimum one", {
  path <- tempfile(fileext = ".typ")
  ft <- hrule(height(flextable(head(cars, 2)), height = 1), rule = "exact")
  expect_no_warning(save_as_typst(ft, path = path))
  expect_match(paste(readLines(path), collapse = ""), "rows: (auto, 1in, 1in)", fixed = TRUE)
  ft <- hrule(height(flextable(head(cars, 2)), height = 1), rule = "atleast")
  w <- said_left_out(save_as_typst(ft, path = path))
  expect_match(w, "Typst: minimum row height (2)", fixed = TRUE)
})

test_that("Typst keeps a whole table together, and says groups", {
  path <- tempfile(fileext = ".typ")
  ft <- paginate(flextable(head(cars, 4)), init = TRUE, hdr_ftr = TRUE)
  expect_length(said_left_out(save_as_typst(ft, path = path)), 0)
  expect_match(paste(readLines(path), collapse = ""), "#block(breakable: false)[", fixed = TRUE)
  ft <- keep_with_next(flextable(head(cars, 4)), i = 1, value = TRUE)
  w <- said_left_out(save_as_typst(ft, path = path))
  expect_match(w, "keep with next for groups of rows", fixed = TRUE)
})

# Paragraph and cell properties a format has no place for ----

test_that("a default table says nothing in any format", {
  ft <- flextable(head(iris, 3))
  pptx <- add_slide(officer::read_pptx(), layout = "Title and Content", master = "Office Theme")
  expect_length(said_left_out({
    gen_raw_html(ft); gen_raw_latex(ft); gen_raw_wml(ft)
    save_as_typst(ft, path = tempfile(fileext = ".typ"))
    save_as_rtf(ft, path = tempfile(fileext = ".rtf"))
    save_as_xlsx(ft, path = tempfile(fileext = ".xlsx"))
    ph_with(pptx, ft, location = officer::ph_location_type())
    gen_grob(ft)
  }), 0)
})

test_that("a font set by default leaves the script fonts unsaid", {
  init_flextable_defaults()
  on.exit(init_flextable_defaults())
  set_flextable_defaults(font.family = "Courier New")
  expect_length(said_left_out(gen_raw_html(flextable(head(cars, 2)))), 0)
})

test_that("a property asked for is said where it is lost", {
  ft <- flextable(data.frame(a = "x"))
  bord <- officer::fp_border(color = "red", width = 2, style = "dotted")
  w <- said_left_out(gen_raw_latex(border(ft, border.top = bord)))
  expect_match(w, "LaTeX: border style", fixed = TRUE)
  w <- said_left_out(save_as_xlsx(indentation(ft, first_line = 20), path = tempfile(fileext = ".xlsx")))
  expect_match(w, "Excel: indentation", fixed = TRUE)
  w <- said_left_out(save_as_xlsx(hrule(height(ft, height = 1), rule = "atleast"), path = tempfile(fileext = ".xlsx")))
  expect_match(w, "Excel: minimum row height", fixed = TRUE)
  scripts <- style(ft, pr_t = fp_text_default(cs.family = "Courier New"))
  expect_match(said_left_out(gen_raw_latex(scripts)), "LaTeX: script fonts", fixed = TRUE)
  expect_length(said_left_out(gen_raw_html(scripts)), 0)
  w <- said_left_out(gen_raw_latex(style(ft, pr_c = officer::fp_cell(margin = 10))))
  expect_match(w, "cell margins", fixed = TRUE)
  # and not where it is written
  expect_length(said_left_out(gen_raw_wml(indentation(ft, first_line = 20))), 0)
})

test_that("an empty caption is not said to be left out", {
  pptx <- function() officer::add_slide(officer::read_pptx(), layout = "Title and Content", master = "Office Theme")
  on_slide <- function(ft) said_left_out(officer::ph_with(pptx(), ft, location = officer::ph_location_type("body")))
  ft <- flextable(head(cars, 2))
  expect_length(on_slide(set_caption(ft, "")), 0)
  expect_length(on_slide(set_caption(ft, "   ")), 0)
  expect_length(on_slide(set_caption(ft, as_paragraph(""))), 0)
  expect_length(on_slide(set_caption(ft, "Table title")), 1)
  img <- file.path(R.home("doc"), "html", "logo.jpg")
  expect_length(on_slide(set_caption(ft, as_paragraph(as_image(img, width = .2, height = .2)))), 1)
  expect_length(on_slide(set_caption(ft, "", autonum = officer::run_autonum())), 1)
  expect_length(said_left_out(save_as_xlsx(set_caption(ft, ""), path = tempfile(fileext = ".xlsx"))), 0)
})

test_that("tab stops are written in PowerPoint, not left out", {
  ft <- flextable(data.frame(x = c("\t1.5", "\t123.25")))
  ft <- tab_settings(ft, j = 1, value = officer::fp_tabs(officer::fp_tab(pos = 1, style = "decimal")))
  expect_no_warning(x <- gen_raw_pml(ft), class = "officer_left_out")
  expect_match(x, "<a:tabLst><a:tab pos=\"914400\" algn=\"dec\"/></a:tabLst>", fixed = TRUE)
})

test_that("a single decimal tab gets its tab in PowerPoint", {
  ft <- flextable(data.frame(x = c("1.5", "\t123.25"), y = c("1.5", "2")))
  ft <- tab_settings(ft, j = 1, value = officer::fp_tabs(officer::fp_tab(pos = 1, style = "decimal")))
  x <- gen_raw_pml(ft)
  expect_match(x, "<a:t>\t1.5</a:t>", fixed = TRUE)
  expect_length(gregexpr("\t", x, fixed = TRUE)[[1]], 2)
  expect_match(x, "<a:t>2</a:t>", fixed = TRUE)
  expect_match(gen_raw_wml(ft), "<w:t xml:space=\"preserve\">1.5</w:t>", fixed = TRUE)
})

test_that("several tabs are written as they are in PowerPoint", {
  ft <- flextable(data.frame(x = "\t12.5\t(3.25)"))
  ts <- officer::fp_tabs(officer::fp_tab(pos = 0.5, style = "decimal"), officer::fp_tab(pos = 1.2, style = "decimal"))
  ft <- tab_settings(ft, j = 1, value = ts)
  expect_no_match(gen_raw_pml(ft), "<a:t>\t\t", fixed = TRUE)
})

test_that("tab stops in cells not left aligned are said", {
  ft <- flextable(data.frame(x = c("1.5", "12.25")))
  ft <- tab_settings(ft, j = 1, value = officer::fp_tabs(officer::fp_tab(pos = 1, style = "decimal")))
  expect_no_warning(gen_raw_pml(ft), class = "officer_left_out")
  ft <- align(ft, align = "right")
  expect_warning(gen_raw_wml(ft), "left-aligned cells in Word", class = "officer_left_out")
  expect_warning(gen_raw_pml(ft), "left-aligned cells in PowerPoint", class = "officer_left_out")
  expect_warning(rtf_rows(ft), "left-aligned cells in RTF", class = "officer_left_out")
})

test_that("a high ANSI font is said left out of a slide, not written", {
  ft <- flextable(data.frame(x = "été"))
  ft <- style(ft, pr_t = officer::fp_text_lite(hansi.family = "Courier New"))
  expect_warning(x <- gen_raw_pml(ft), "high ANSI font", class = "officer_left_out")
  expect_no_match(x, "a:sym", fixed = TRUE)
  expect_no_warning(gen_raw_pml(flextable(data.frame(x = "été"))), class = "officer_left_out")
})

test_that("an empty cell on a slide ends its paragraph with its properties", {
  x <- gen_raw_pml(flextable(data.frame(a = c("x", ""))))
  p <- regmatches(x, gregexpr("<a:p>.*?</a:p>", x))[[1]]
  empty <- p[grepl("endParaRPr", p)]
  expect_true(length(empty) > 0)
  expect_true(all(grepl("</a:endParaRPr></a:p>$", empty)))
})
