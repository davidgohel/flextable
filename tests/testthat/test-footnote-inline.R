footer_text <- function(ft) {
  vapply(
    seq_len(nrow_part(ft, "footer")),
    function(i) paste(ft$footer$content$data[[i, 1]]$txt, collapse = ""),
    ""
  )
}
note_a <- function(ft) {
  footnote(ft, i = 1, j = "prix", value = as_paragraph("Prix HT."),
           ref_symbols = "a", inline = TRUE)
}
note_b <- function(ft) {
  footnote(ft, i = 2, j = "prix", value = as_paragraph("Rupture."),
           ref_symbols = "b", inline = TRUE)
}
base <- flextable(data.frame(produit = c("cafe", "the"), prix = c(1.5, 2.25)))

test_that("inline footnotes are separated, with no separator at the end", {
  expect_equal(footer_text(note_b(note_a(base))), "aPrix HT.; bRupture.")
  ft <- footnote(base, i = 1:2, j = "prix",
                 value = as_paragraph(c("Prix HT.", "Rupture.")),
                 ref_symbols = c("a", "b"), inline = TRUE)
  expect_equal(footer_text(ft), "aPrix HT.; bRupture.")
})

test_that("inline footnotes leave a footer line that is not a note alone", {
  ft <- note_b(note_a(add_footer_lines(base, "Source : compta")))
  expect_equal(footer_text(ft), c("Source : compta", "aPrix HT.; bRupture."))
  ft <- note_b(add_footer_lines(note_a(base), "Source"))
  expect_equal(footer_text(ft), c("aPrix HT.", "Source", "bRupture."))
})

test_that("inline footnotes reuse an empty footer line", {
  expect_equal(footer_text(note_a(add_footer_lines(base, ""))), "aPrix HT.")
})
