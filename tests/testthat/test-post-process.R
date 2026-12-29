test_that("save_as_html runs each post process once", {
  calls <- c(all = 0, html = 0)
  set_flextable_defaults(
    post_process_all = function(x) {
      calls[["all"]] <<- calls[["all"]] + 1
      x
    },
    post_process_html = function(x) {
      calls[["html"]] <<- calls[["html"]] + 1
      add_footer_lines(x, "note")
    }
  )
  on.exit(init_flextable_defaults())
  path <- tempfile(fileext = ".html")
  save_as_html(flextable(head(cars, 2)), path = path)
  expect_equal(calls, c(all = 1, html = 1))
  html <- paste(readLines(path), collapse = "")
  expect_equal(lengths(regmatches(html, gregexpr(">note<", html))), 1)
})
