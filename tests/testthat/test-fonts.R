
test_that("the script fonts are written in each format that has a place for them", {
  ft <- flextable(data.frame(a = "abc"))
  ft <- style(ft, pr_t = fp_text_default(
    font.family = "Arial", hansi.family = "Arial",
    eastasia.family = "MS Mincho", cs.family = "Geeza Pro"
  ), part = "all")
  html <- gen_raw_html(ft)
  expect_match(html, "font-family:'Arial','MS Mincho','Geeza Pro';", fixed = TRUE)
  wml <- gen_raw_wml(ft)
  expect_match(wml, "w:ascii=\"Arial\" w:hAnsi=\"Arial\" w:eastAsia=\"MS Mincho\" w:cs=\"Geeza Pro\"", fixed = TRUE)
  pml <- gen_raw_pml(ft)
  expect_match(pml, "<a:latin typeface=\"Arial\"/><a:ea typeface=\"MS Mincho\"/><a:cs typeface=\"Geeza Pro\"/>", fixed = TRUE)
})

test_that("one font is a stack of one in HTML", {
  html <- gen_raw_html(flextable(data.frame(a = "abc")))
  expect_false(grepl("font-family:'[^;]*','", html))
})
