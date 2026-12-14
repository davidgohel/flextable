test_that("fmt_signif_after_zeros rounds the digits after the leading zeros", {
  # the examples of issue #572
  expect_equal(
    fmt_signif_after_zeros(c(0.00000004567, 2.000003456)),
    c("0.0000000457", "2.00000346")
  )
  expect_equal(
    fmt_signif_after_zeros(c(1.2399, -1.2399, -0.00004567, 123.456789)),
    c("1.240", "-1.240", "-0.0000457", "123.457")
  )
  expect_equal(fmt_signif_after_zeros(c(3, 0.5)), c("3", "0.500"))
})

test_that("fmt_signif_after_zeros handles a carry", {
  expect_equal(fmt_signif_after_zeros(9.9999), "10")
  expect_equal(fmt_signif_after_zeros(0.09996), "0.100")
})

test_that("fmt_signif_after_zeros follows digits, decimal mark and missing values", {
  expect_equal(fmt_signif_after_zeros(pi, digits = 5), "3.14159")
  init_flextable_defaults()
  set_flextable_defaults(decimal.mark = ",", na_str = "N/A", nan_str = "NaN!")
  on.exit(init_flextable_defaults(), add = TRUE)
  expect_equal(
    fmt_signif_after_zeros(c(1.2399, NA, NaN, Inf)),
    c("1,240", "N/A", "NaN!", "Inf")
  )
})
