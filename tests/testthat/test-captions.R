
test_that("to_html() writes the caption, as htmltools_value() does", {
  ft <- set_caption(flextable(head(cars, 2)), "Ma légende")
  expect_match(to_html(ft), "Ma légende", fixed = TRUE)
  expect_no_match(to_html(flextable(head(cars, 2))), "<caption", fixed = TRUE)
})

test_that("under Quarto, a caption from set_caption() warns once per document", {
  flextable:::fake_quarto()
  withr::defer(knitr::opts_knit$set("quarto.version" = NULL))
  assign("quarto_caption_warned", NULL, envir = flextable:::flextable_global)
  ft <- set_caption(flextable(head(cars, 2)), "Ma légende")
  expect_warning(flextable:::warn_quarto_caption(ft), "tbl-cap", class = "flextable_left_out")
  expect_no_warning(flextable:::warn_quarto_caption(ft))
  expect_no_warning(flextable:::warn_quarto_caption(flextable(head(cars, 2))))
})

test_that("save_as_typst() writes the caption, formatted and numbered", {
  ft <- set_caption(
    flextable(head(cars, 2)),
    as_paragraph(as_chunk("Gras", props = fp_text_default(bold = TRUE)), " suite"),
    autonum = officer::run_autonum("tab", bkm = "tab-cars")
  )
  typ <- readLines(save_as_typst(ft, path = tempfile(fileext = ".typ")))
  typ <- paste(typ, collapse = "\n")
  expect_match(typ, "#figure(kind: table, numbering: \"1\", supplement: [Table]", fixed = TRUE)
  expect_match(typ, "weight: \"bold\"", fixed = TRUE)
  expect_match(typ, "] <tab-cars>", fixed = TRUE)
  plain <- paste(readLines(save_as_typst(flextable(head(cars, 2)), path = tempfile(fileext = ".typ"))), collapse = "\n")
  expect_no_match(plain, "#figure", fixed = TRUE)
})
