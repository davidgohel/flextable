xlsx_sheet_xml <- function(path, n) {
  d <- tempfile()
  officer::unpack_folder(path, d)
  files <- list.files(
    file.path(d, "xl/worksheets"),
    pattern = "xml$",
    full.names = TRUE
  )
  files <- files[order(as.integer(gsub("\\D", "", basename(files))))]
  paste(readLines(files[n], warn = FALSE), collapse = "")
}

test_that("a flextable is written as rich text cells, merged where it is", {
  ft <- flextable(head(iris, 4))
  ft <- add_header_row(
    ft,
    values = c("Sepal", "Petal", ""),
    colwidths = c(2, 2, 1)
  )
  ft <- set_caption(ft, "A caption")
  ft <- merge_v(ft, j = "Species")
  # a sheet has no caption: left out, with a warning
  expect_warning(
    path <- save_as_xlsx(ft, path = tempfile(fileext = ".xlsx")),
    "caption of the table is left out of the workbook"
  )
  xml <- xlsx_sheet_xml(path, 1)
  expect_false(grepl("A caption", xml, fixed = TRUE))
  # the two header groups across, Species down
  for (ref in c("A1:B1", "C1:D1", "E3:E6")) {
    expect_match(xml, sprintf('<mergeCell ref="%s"/>', ref), fixed = TRUE)
  }
  # numbers as they are displayed, as text
  expect_match(xml, '<c r="A3" s="[0-9]+" t="inlineStr">', perl = TRUE)
  expect_match(xml, ">5.1</t>", fixed = TRUE)
  expect_false(grepl("<v>", xml, fixed = TRUE))
  # five widths
  expect_identical(
    lengths(regmatches(xml, gregexpr("<col ", xml, fixed = TRUE))),
    5L
  )
})

test_that("a note call is a superscript", {
  ft <- footnote(
    flextable(head(cars, 2)),
    i = 1,
    j = 1,
    value = as_paragraph("a note"),
    ref_symbols = "a",
    part = "body"
  )
  xml <- xlsx_sheet_xml(save_as_xlsx(ft, path = tempfile(fileext = ".xlsx")), 1)
  expect_match(
    xml,
    '<vertAlign val="superscript"/></rPr><t xml:space="preserve">a</t>',
    fixed = TRUE
  )
})

test_that("an image is left out with a warning, the rest written", {
  img <- file.path(R.home("doc"), "html", "logo.jpg")
  ft <- flextable(data.frame(x = "a"))
  ft <- compose(
    ft,
    j = "x",
    value = as_paragraph(
      "before ",
      as_image(src = img, width = 0.2, height = 0.2)
    )
  )
  expect_warning(
    path <- save_as_xlsx(ft, path = tempfile(fileext = ".xlsx")),
    "image \\(1\\)"
  )
  expect_match(xlsx_sheet_xml(path, 1), ">before </t>", fixed = TRUE)
})

test_that("save_as_xlsx() writes one table to a sheet, named", {
  path <- save_as_xlsx(
    `first` = flextable(head(cars, 2)),
    flextable(head(iris, 2)),
    path = tempfile(fileext = ".xlsx")
  )
  x <- officer::read_xlsx(path)
  expect_identical(officer::sheet_names(x), c("first", "Table 2"))
})

test_that("a column already wide keeps its width, and is named", {
  a <- width(flextable(data.frame(x = "long", y = 1)), width = c(2, 1))
  b <- width(flextable(data.frame(z = 1, w = 2)), width = c(0.5, 1))
  x <- officer::read_xlsx()
  x <- sheet_write_data(x, a, sheet = "Feuil1")
  expect_warning(
    x <- sheet_write_data(x, b, sheet = "Feuil1", start_row = 5),
    "column A of this sheet is 2 in wide and the column 'z' of this table wants 0.5 in"
  )
  # column B wants the same width: no warning for it, and A kept
  expect_equal(
    officer::sheet_get_widths(x, "Feuil1", 1:2),
    c(2, 1),
    tolerance = 1e-3
  )
  # the same table again: same widths, nothing to say
  expect_no_warning(sheet_write_data(x, a, sheet = "Feuil1", start_row = 10))
})

test_that("widths = FALSE leaves the sheet's widths alone", {
  x <- officer::read_xlsx()
  x <- sheet_write_data(
    x,
    flextable(head(cars, 2)),
    sheet = "Feuil1",
    widths = FALSE
  )
  expect_identical(
    officer::sheet_get_widths(x, "Feuil1", 1:2),
    c(NA_real_, NA_real_)
  )
})

test_that("a link, a field and markdown for Quarto are written as a cell can", {
  ft <- flextable(data.frame(a = "x"))
  ft <- compose(
    ft,
    j = "a",
    value = as_paragraph(
      "see ",
      hyperlink_text("site", url = "https://example.org"),
      " ",
      as_qmd("**bold**", display = "bold"),
      " p. ",
      as_word_field("PAGE")
    )
  )
  w <- character(0)
  path <- withCallingHandlers(
    save_as_xlsx(ft, path = tempfile(fileext = ".xlsx")),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 1)
  expect_match(w, "field (1), link (1)", fixed = TRUE)
  xml <- xlsx_sheet_xml(path, 1)
  texts <- gsub(
    "<[^>]+>",
    "",
    regmatches(xml, gregexpr("<t[^>]*>[^<]*</t>", xml))[[1]]
  )
  expect_true(all(c("site", "bold") %in% texts))
})

test_that("a start that is not a cell is refused", {
  x <- officer::read_xlsx()
  ft <- flextable(data.frame(a = 1))
  expect_error(
    sheet_write_data(x, ft, sheet = "Feuil1", start_row = 1.5),
    "start_row"
  )
  expect_error(
    sheet_write_data(x, ft, sheet = "Feuil1", start_col = 0),
    "start_col"
  )
})

test_that("a table may take the name of the sheet of the template", {
  first <- officer::sheet_names(officer::read_xlsx())
  values <- setNames(
    list(flextable(head(iris, 2)), flextable(head(cars, 2))),
    c(first, "b")
  )
  path <- save_as_xlsx(values = values, path = tempfile(fileext = ".xlsx"))
  expect_equal(officer::sheet_names(officer::read_xlsx(path)), c(first, "b"))
  expect_error(
    save_as_xlsx(
      values = setNames(list(flextable(cars)), strrep("n", 40)),
      path = tempfile(fileext = ".xlsx")
    ),
    "31 at most"
  )
})

test_that("a slide has no caption either: left out, with a warning", {
  ft <- set_caption(flextable(head(cars, 2)), "A caption")
  expect_warning(
    save_as_pptx(ft, path = tempfile(fileext = ".pptx")),
    "caption of the table is left out of the slide"
  )
  expect_no_warning(save_as_pptx(
    flextable(head(cars, 2)),
    path = tempfile(fileext = ".pptx")
  ))
})

test_that("what is left out has the classes of flextable and officer", {
  ft <- set_caption(flextable(data.frame(a = 1)), "Table 1")
  f <- tempfile(fileext = ".xlsx")
  expect_warning(save_as_xlsx(ft, path = f), class = "flextable_left_out")
  expect_warning(save_as_xlsx(ft, path = f), class = "officer_left_out")
  expect_warning(save_as_xlsx(ft, path = f), "Silence with")
  withr::local_options(officer.left_out_warnings = FALSE)
  expect_no_warning(save_as_xlsx(ft, path = f))
})

test_that("a field left out of HTML, LaTeX, Typst, a slide or a drawing is said", {
  ft <- flextable(data.frame(a = "x"))
  ft <- compose(ft, j = "a", value = as_paragraph("p. ", as_word_field("PAGE")))
  expect_warning(
    gen_raw_html(ft),
    "in HTML: field \\(1\\)",
    class = "flextable_left_out"
  )
  expect_warning(
    gen_raw_latex(ft),
    "in LaTeX: field",
    class = "flextable_left_out"
  )
  expect_warning(
    gen_raw_typst(ft),
    "in Typst: field",
    class = "flextable_left_out"
  )
  expect_warning(
    gen_grob(ft),
    "in a drawing: field",
    class = "flextable_left_out"
  )
  doc <- add_slide(officer::read_pptx())
  expect_warning(
    ph_with(doc, ft, location = officer::ph_location_type("body")),
    "in PowerPoint: field",
    class = "officer_left_out"
  )
})
