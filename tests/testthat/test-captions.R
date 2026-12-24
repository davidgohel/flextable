
test_that("to_html() writes the caption, as htmltools_value() does", {
  ft <- set_caption(flextable(head(cars, 2)), "Ma légende")
  expect_match(to_html(ft), "Ma légende", fixed = TRUE)
  expect_no_match(to_html(flextable(head(cars, 2))), "<caption", fixed = TRUE)
})
