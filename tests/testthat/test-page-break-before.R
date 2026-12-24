count <- function(pattern, x) lengths(regmatches(x, gregexpr(pattern, x, fixed = TRUE)))

ft_pbb <- function(ft = flextable(head(iris, 3))) {
  set_table_properties(ft, opts_word = list(page_break_before = TRUE))
}

test_that("no page break unless asked", {
  for (ft in list(flextable(head(iris, 3)), set_caption(flextable(head(iris, 3)), "A caption"))) {
    expect_false(isTRUE(ft$properties$opts_word$page_break_before))
    expect_identical(count("pageBreakBefore", flextable:::gen_raw_wml(ft)), 0L)
    expect_identical(count("\\pagebb", flextable:::to_rtf.flextable(ft)), 0L)
    expect_identical(count("\\v\\fs2", flextable:::to_rtf.flextable(ft)), 0L)
  }
  expect_error(
    set_table_properties(flextable(head(iris)), opts_word = list(page_break_before = NA)),
    "page_break_before"
  )
})

test_that("page_break_before is written once, on the first paragraph of the table", {
  ft <- ft_pbb()
  wml <- flextable:::gen_raw_wml(ft)
  expect_identical(count("<w:pageBreakBefore/>", wml), 1L)
  first_par <- regmatches(wml, regexpr("<w:p>.*?</w:p>", wml, perl = TRUE))
  expect_match(first_par, "<w:pPr><w:pStyle [^>]*/><w:pageBreakBefore/>")
  rtf <- flextable:::to_rtf.flextable(ft)
  expect_identical(count("\\pagebb", rtf), 1L)
  # the hidden paragraph before the table
  expect_match(rtf, "^\\{\\\\pard[^}]*\\\\v\\\\fs2 \\\\par\\}")
})

test_that("the page break is on a caption above the table", {
  ft <- ft_pbb(set_caption(flextable(head(iris, 3)), "A caption"))
  rtf <- flextable:::to_rtf.flextable(ft)
  expect_identical(count("\\pagebb", rtf), 1L)
  expect_lt(regexpr("\\pagebb", rtf, fixed = TRUE), regexpr("\\trowd", rtf, fixed = TRUE))
  # a caption below the table: the table carries the break
  rtf <- flextable:::to_rtf.flextable(ft, topcaption = FALSE)
  expect_gt(regexpr("\\pagebb", rtf, fixed = TRUE), regexpr("\\trowd", rtf, fixed = TRUE))

  doc <- body_add_flextable(officer::read_docx(), ft)
  xml <- as.character(officer::docx_body_xml(doc))
  expect_identical(count("<w:pageBreakBefore/>", xml), 1L)
  expect_lt(regexpr("<w:pageBreakBefore/>", xml, fixed = TRUE), regexpr("<w:tbl", xml, fixed = TRUE))
})

test_that("body_add_flextable() adds a hidden paragraph before the table", {
  doc <- officer::read_docx()
  doc <- body_add_flextable(doc, flextable(head(iris, 3)))
  doc <- body_add_flextable(doc, ft_pbb())
  body <- xml2::xml_find_first(officer::docx_body_xml(doc), "//w:body")
  kids <- xml2::xml_name(xml2::xml_children(body))
  tbl_at <- which(kids == "tbl")
  expect_length(tbl_at, 2L)
  sep <- xml2::xml_children(body)[[tbl_at[2] - 1L]]
  expect_identical(xml2::xml_name(sep), "p")
  expect_false(inherits(xml2::xml_find_first(sep, "w:pPr/w:rPr/w:vanish"), "xml_missing"))
})

test_that("save_as_docx() and save_as_rtf() put each table on its own page", {
  fts <- list(flextable(head(iris, 2)), flextable(head(mtcars, 2)), flextable(head(cars, 2)))
  read_body <- function(path) {
    dir <- tempfile()
    officer::unpack_folder(path, dir)
    paste(readLines(file.path(dir, "word", "document.xml"), warn = FALSE), collapse = "")
  }
  docx <- save_as_docx(values = fts, path = tempfile(fileext = ".docx"), page_break_before = TRUE)
  expect_identical(count("<w:pageBreakBefore/>", read_body(docx)), 2L)
  docx <- save_as_docx(values = fts, path = tempfile(fileext = ".docx"))
  expect_identical(count("pageBreakBefore", read_body(docx)), 0L)
  # with titles, the titles start the pages
  named <- setNames(fts, c("one", "two", "three"))
  body <- read_body(save_as_docx(values = named, path = tempfile(fileext = ".docx"), page_break_before = TRUE))
  expect_identical(count("<w:pageBreakBefore/>", body), 2L)
  expect_match(body, "<w:pageBreakBefore/>(</w:pPr>)?.*?two", perl = TRUE)

  rtf <- paste(readLines(save_as_rtf(values = fts, path = tempfile(fileext = ".rtf"),
    page_break_before = TRUE), warn = FALSE), collapse = "\n")
  expect_identical(count("\\pagebb", rtf), 2L)
  rtf <- paste(readLines(save_as_rtf(values = named, path = tempfile(fileext = ".rtf"),
    page_break_before = TRUE), warn = FALSE), collapse = "\n")
  expect_identical(count("\\pagebb", rtf), 2L)
  expect_identical(count("\\v\\fs2", rtf), 0L)
})

test_that("save_as_docx() starts with the first table, and keeps tables apart", {
  fts <- list(flextable(head(iris, 2)), flextable(head(cars, 2)))
  docx <- save_as_docx(values = fts, path = tempfile(fileext = ".docx"))
  body <- xml2::xml_find_first(
    officer::docx_body_xml(officer::read_docx(docx)),
    "w:body"
  )
  kinds <- xml2::xml_name(xml2::xml_children(body))
  # no empty paragraph before the first table, one between the two
  expect_identical(kinds, c("tbl", "p", "tbl", "sectPr"))
})

test_that("save_as_rtf() keeps two tables apart with a paragraph", {
  fts <- list(flextable(head(iris, 2)), flextable(head(cars, 2)))
  rtf <- paste(
    readLines(save_as_rtf(values = fts, path = tempfile(fileext = ".rtf")), warn = FALSE),
    collapse = "\n"
  )
  # what lies between the last row of the first table and the first row
  # of the second
  ends <- gregexpr("\\row", rtf, fixed = TRUE)[[1]]
  starts <- gregexpr("\\trowd", rtf, fixed = TRUE)[[1]]
  first_of_second <- starts[starts > ends[3]][1]
  between <- substr(rtf, ends[3], first_of_second)
  # \par itself, not \pard: a control word ends at the first non-letter
  expect_match(between, "\\\\par(?![a-z])", perl = TRUE)
})
