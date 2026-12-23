jc_of_tables <- function(path) {
  doc <- officer::read_docx(path)
  body <- officer::docx_body_xml(doc)
  xml2::xml_attr(
    xml2::xml_find_all(body, "//w:tbl/w:tblPr/w:jc"),
    "val"
  )
}

test_that("save_as_docx() places each table as its own alignment says", {
  right <- set_table_properties(flextable(head(cars, 2)), align = "right")
  plain <- flextable(head(iris, 2))
  path <- save_as_docx(right, plain, path = tempfile(fileext = ".docx"))
  expect_identical(jc_of_tables(path), c("end", "center"))
})

test_that("align of save_as_docx() replaces the table's own, without a word", {
  ft <- set_table_properties(flextable(head(cars, 2)), align = "right")
  path <- tempfile(fileext = ".docx")
  expect_no_warning(save_as_docx(ft, path = path, align = "left"))
  expect_identical(jc_of_tables(path), "start")
})

test_that("body_add_flextable() keeps the table's alignment unless told", {
  ft <- set_table_properties(flextable(head(cars, 2)), align = "right")
  path <- tempfile(fileext = ".docx")
  doc <- body_add_flextable(officer::read_docx(), ft)
  doc <- body_add_flextable(doc, ft, align = "left")
  print(doc, target = path)
  expect_identical(jc_of_tables(path), c("end", "start"))
})
