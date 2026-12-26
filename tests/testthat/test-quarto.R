skip_on_cran()

library(officer)
library(xml2)

# -- test data ---------------------------------------------------------------
dat <- data.frame(
  label = c("bold", "link", "code", "xref"),
  content = c(
    "This is **bold** text",
    "Visit [Quarto](https://quarto.org)",
    "Use `print()` here",
    "See @tbl-results"
  ),
  stringsAsFactors = FALSE
)

ft_qmd <- flextable(dat)
ft_qmd <- mk_par(ft_qmd, j = "content", value = as_paragraph(as_qmd(content)))

# -- as_qmd() object creation ------------------------------------------------
test_that("as_qmd creates a chunk with qmd_data", {
  chunk <- as_qmd("**bold**")
  expect_true(inherits(chunk, "data.frame"))
  expect_true("qmd_data" %in% colnames(chunk))
  expect_equal(chunk$qmd_data, "**bold**")
  expect_equal(chunk$txt, "**bold**")
})

test_that("as_qmd uses display as fallback text", {
  chunk <- as_qmd("@tbl-results", display = "Table 1")
  expect_equal(chunk$txt, "Table 1")
  expect_equal(chunk$qmd_data, "@tbl-results")
})

# -- DOCX markers (<!--TBLQMD:base64-->) ------------------------------------
test_that("DOCX output contains TBLQMD markers under Quarto", {
  flextable:::fake_quarto()
  withr::defer(knitr::opts_knit$set("quarto.version" = NULL))
  docx_file <- tempfile(fileext = ".docx")
  save_as_docx(ft_qmd, path = docx_file)
  doc <- read_docx(docx_file)
  body <- docx_body_xml(doc)

  # structure: header + data rows
  rows <- xml_find_all(body, "w:body/w:tbl/w:tr")
  expect_length(rows, nrow(dat) + 1)

  # label column: regular text
  labels <- xml_text(xml_find_all(
    body,
    "w:body/w:tbl/w:tr[position()>1]/w:tc[1]"
  ))
  expect_equal(labels, dat$label)

  # content column: TBLQMD markers in raw XML
  doc_str <- as.character(body)

  markers <- regmatches(
    doc_str,
    gregexpr("<!--TBLQMD:([A-Za-z0-9+/=]+)-->", doc_str)
  )[[1]]
  expect_length(markers, nrow(dat))

  # markers should NOT be wrapped in <w:r>...</w:r>
  expect_false(grepl("<w:r><!--TBLQMD:", doc_str))

  # decode each marker and verify content
  for (i in seq_along(markers)) {
    encoded <- sub("<!--TBLQMD:(.+)-->", "\\1", markers[i])
    expect_equal(officer::from_base64(encoded), dat$content[i])
  }
})

test_that("DOCX output shows the display text outside Quarto", {
  ft <- compose(
    flextable(data.frame(a = "x")),
    j = 1,
    value = as_paragraph("VOIR ", as_qmd("@tbl-cible", display = "REPLI"), " FIN")
  )
  doc_str <- flextable:::gen_raw_wml(ft)
  expect_match(doc_str, "<w:t xml:space=\"preserve\">REPLI</w:t></w:r>", fixed = TRUE)
  expect_no_match(doc_str, "TBLQMD", fixed = TRUE)
})

test_that("a REF field under Quarto warns, once per document", {
  flextable:::fake_quarto()
  withr::defer(knitr::opts_knit$set("quarto.version" = NULL))
  assign("quarto_reference_warned", NULL, envir = flextable:::flextable_global)
  ft <- compose(
    flextable(data.frame(a = "x")),
    j = 1,
    value = as_paragraph("voir ", as_word_field("REF cible \\h"))
  )
  expect_warning(flextable:::gen_raw_wml(ft), "as_qmd", class = "flextable_quarto_reference")
  expect_no_warning(flextable:::gen_raw_wml(ft))
})

# -- HTML markers (<span data-qmd-base64="...">) ----------------------------
test_that("HTML output contains data-qmd-base64 spans", {
  html_str <- flextable:::gen_raw_html(ft_qmd)

  # each cell should produce a data-qmd-base64 span
  spans <- regmatches(
    html_str,
    gregexpr('data-qmd-base64="[^"]+"', html_str)
  )[[1]]
  expect_length(spans, nrow(dat))

  # extract and decode the first marker
  encoded <- sub('data-qmd-base64="([^"]+)"', "\\1", spans[1])
  decoded <- officer::from_base64(encoded)
  expect_equal(decoded, dat$content[1])
})

# -- LaTeX markers (\tblqmd{base64}) ----------------------------------------
test_that("LaTeX output contains tblqmd markers", {
  latex_str <- flextable:::knit_to_latex(
    ft_qmd,
    bookdown = FALSE,
    quarto = TRUE
  )

  # each cell should produce a \tblqmd{...} marker
  markers <- regmatches(
    latex_str,
    gregexpr("\\\\tblqmd\\{([A-Za-z0-9+/=]+)\\}", latex_str)
  )[[1]]
  expect_length(markers, nrow(dat))

  # decode the first marker
  encoded <- sub("\\\\tblqmd\\{(.+)\\}", "\\1", markers[1])
  decoded <- officer::from_base64(encoded)
  expect_equal(decoded, dat$content[1])
})

# -- use_flextable_qmd() installs the extension -----------------------------
test_that("use_flextable_qmd copies extension files", {
  tmp_project <- tempfile("qmd_project_")
  dir.create(tmp_project)

  path <- use_flextable_qmd(path = tmp_project, quiet = TRUE)

  ext_dir <- file.path(tmp_project, "_extensions", "flextable-qmd")
  expect_true(dir.exists(ext_dir))
  expect_true(file.exists(file.path(ext_dir, "_extension.yml")))
  expect_true(file.exists(file.path(ext_dir, "flextable-qmd.lua")))
  expect_true(file.exists(file.path(ext_dir, "unwrap-float.lua")))

  unlink(tmp_project, recursive = TRUE, force = TRUE)
})

# -- mixed content: as_qmd alongside regular chunks -------------------------
test_that("as_qmd works alongside other chunk types in DOCX", {
  flextable:::fake_quarto()
  withr::defer(knitr::opts_knit$set("quarto.version" = NULL))
  mixed <- data.frame(
    a = c("row1", "row2"),
    b = c("plain text", "also plain"),
    stringsAsFactors = FALSE
  )
  ft_mix <- flextable(mixed)
  ft_mix <- mk_par(
    ft_mix,
    i = 1,
    j = "a",
    value = as_paragraph(
      as_chunk("prefix: "),
      as_qmd("**bold ref** to @tbl-x")
    )
  )

  docx_file <- tempfile(fileext = ".docx")
  save_as_docx(ft_mix, path = docx_file)
  doc <- read_docx(docx_file)
  doc_str <- as.character(docx_body_xml(doc))

  # regular chunk produces text run
  expect_true(grepl("prefix: ", doc_str))
  # as_qmd chunk produces TBLQMD marker
  expect_true(grepl("<!--TBLQMD:", doc_str))
  # only one marker (one as_qmd cell)
  marker_count <- lengths(regmatches(
    doc_str,
    gregexpr("<!--TBLQMD:", doc_str)
  ))
  expect_equal(marker_count, 1)
})

test_that("an as_qmd() image keeps the text around it in its cell (DOCX)", {
  flextable:::fake_quarto()
  withr::defer(knitr::opts_knit$set("quarto.version" = NULL))
  # the filter replaced the whole paragraph holding a marker with an image
  # by the marker alone: the text before and after it was lost
  quarto <- Sys.which("quarto")
  skip_if_not(nzchar(quarto), "no quarto")
  project <- tempfile("qmd_img_")
  dir.create(project)
  use_flextable_qmd(path = project, quiet = TRUE)
  img <- file.path(project, "carre.png")
  grDevices::png(img, width = 20, height = 20)
  graphics::par(mar = rep(0, 4))
  graphics::plot.new()
  grDevices::dev.off()
  ft <- flextable(data.frame(a = "x", stringsAsFactors = FALSE))
  ft <- compose(ft, j = "a", value = as_paragraph(
    as_chunk("BEFORE "),
    as_qmd("![](carre.png){width=0.2in}"),
    as_chunk(" AFTER")
  ))
  writeLines(
    c("---", "format: docx", "filters:", "  - flextable-qmd", "---",
      "", "```{=openxml}", gen_raw_wml(ft), "```", ""),
    file.path(project, "doc.qmd")
  )
  out <- suppressWarnings(system2(
    quarto, c("render", shQuote(file.path(project, "doc.qmd"))),
    stdout = TRUE, stderr = TRUE
  ))
  docx <- file.path(project, "doc.docx")
  skip_if_not(file.exists(docx), paste(out, collapse = "\n"))
  body <- docx_body_xml(read_docx(docx))
  cell <- xml_find_first(body, "//w:tbl/w:tr[2]/w:tc[1]")
  expect_equal(xml_text(cell), "BEFORE  AFTER")
  expect_length(xml_find_all(cell, ".//w:drawing"), 1)
  unlink(project, recursive = TRUE, force = TRUE)
})
