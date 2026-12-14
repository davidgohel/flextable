underline_and_strike <- function(u, s) {
  props <- fp_text_default(underlined = u)
  props$strike <- s
  compose(
    flextable(data.frame(a = "x")), i = 1, j = "a",
    value = as_paragraph(as_chunk("ESSAI", props = props))
  )
}

test_that("html keeps underline and strike together", {
  html <- gen_raw_html(underline_and_strike(TRUE, TRUE))
  expect_match(html, "text-decoration:underline line-through;", fixed = TRUE)
  html <- gen_raw_html(underline_and_strike(TRUE, FALSE))
  expect_match(html, "text-decoration:underline;", fixed = TRUE)
  html <- gen_raw_html(underline_and_strike(FALSE, TRUE))
  expect_match(html, "text-decoration:line-through;", fixed = TRUE)
})

test_that("latex nests underline and strike", {
  latex <- gen_raw_latex(underline_and_strike(TRUE, TRUE))
  expect_match(latex, "\\underline{\\sout{ESSAI}}", fixed = TRUE)
  latex <- gen_raw_latex(underline_and_strike(FALSE, TRUE))
  expect_match(latex, "\\sout{ESSAI}", fixed = TRUE)
  expect_no_match(latex, "\\underline{", fixed = TRUE)
})
