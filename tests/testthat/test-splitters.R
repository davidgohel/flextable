# --- split_columns ---

test_that("split_columns returns single page when table fits", {
  ft <- flextable(head(mtcars[, 1:3]))
  pages <- split_columns(ft, max_width = 20)
  expect_length(pages, 1)
})

test_that("split_columns splits wide table", {
  ft <- flextable(head(mtcars))
  pages <- split_columns(ft, max_width = 5)
  expect_gt(length(pages), 1)
  for (p in pages) {
    expect_s3_class(p, "flextable")
  }
})

test_that("split_columns rep_cols by name repeats columns", {
  ft <- flextable(head(mtcars))
  pages <- split_columns(ft, max_width = 5, rep_cols = c("mpg", "cyl"))
  for (p in pages) {
    expect_true(all(c("mpg", "cyl") %in% p$col_keys))
  }
})

test_that("split_columns rep_cols by index repeats columns", {
  ft <- flextable(head(mtcars))
  pages <- split_columns(ft, max_width = 5, rep_cols = 1:2)
  for (p in pages) {
    expect_true(all(c("mpg", "cyl") %in% p$col_keys))
  }
})

test_that("split_columns preserves rep_cols order", {
  ft <- flextable(head(mtcars))
  pages <- split_columns(ft, max_width = 5, rep_cols = c("am", "mpg"))
  for (p in pages) {
    idx_am <- match("am", p$col_keys)
    idx_mpg <- match("mpg", p$col_keys)
    expect_lt(idx_am, idx_mpg)
  }
})

test_that("split_columns warns on invalid column name", {
  ft <- flextable(head(mtcars))
  expect_warning(
    split_columns(ft, max_width = 5, rep_cols = "nonexistent"),
    "can not be found"
  )
})

test_that("split_columns warns when rep_cols exceed max_width", {
  ft <- flextable(head(mtcars))
  expect_warning(
    split_columns(ft, max_width = 0.01, rep_cols = names(mtcars)),
    "too small"
  )
})

test_that("split_columns respects unit conversion", {
  ft <- flextable(head(mtcars))
  p_in <- split_columns(ft, max_width = 5, unit = "in")
  p_cm <- split_columns(ft, max_width = 5 * 2.54, unit = "cm")
  expect_equal(length(p_in), length(p_cm))
})

test_that("split_columns preserves header on every page", {
  ft <- flextable(head(mtcars))
  pages <- split_columns(ft, max_width = 5)
  for (p in pages) {
    expect_gt(nrow_part(p, "header"), 0)
  }
})

# --- split_rows ---

test_that("split_rows returns single page when table fits", {
  ft <- flextable(head(iris))
  pages <- split_rows(ft, max_height = 20)
  expect_length(pages, 1)
})

test_that("split_rows splits tall table", {
  ft <- flextable(iris)
  pages <- split_rows(ft, max_height = 3)
  expect_gt(length(pages), 1)
  for (p in pages) {
    expect_s3_class(p, "flextable")
  }
})

test_that("split_rows keeps group together", {
  ft <- flextable(iris)
  # groups start at rows 1, 51, 101, all higher than the page: kept whole
  expect_warning(
    pages <- split_rows(ft, max_height = 3, group = c(1L, 51L, 101L)),
    "rows 1 to 50"
  )
  expect_length(pages, 3L)
  # each page should only contain rows from contiguous groups
  total_rows <- sum(sapply(pages, nrow_part, part = "body"))
  expect_equal(total_rows, 150)
})

test_that("split_rows errors on unsorted group", {
  ft <- flextable(iris)
  expect_error(
    split_rows(ft, max_height = 3, group = c(51L, 1L)),
    "strictly increasing"
  )
})

test_that("split_rows errors on out-of-range group", {
  ft <- flextable(iris)
  expect_error(
    split_rows(ft, max_height = 3, group = c(0L, 50L)),
    "between 1 and"
  )
})

test_that("split_rows warns when max_height too small", {
  ft <- flextable(iris)
  ft <- add_footer_lines(ft, values = rep("footer line", 50))
  expect_warning(
    split_rows(ft, max_height = 0.01),
    "too small"
  )
})

test_that("split_rows respects unit conversion", {
  ft <- flextable(iris)
  p_in <- split_rows(ft, max_height = 3, unit = "in")
  p_cm <- split_rows(ft, max_height = 3 * 2.54, unit = "cm")
  expect_equal(length(p_in), length(p_cm))
})

test_that("split_rows repeats footer on every page", {
  ft <- flextable(iris)
  ft <- add_footer_lines(ft, values = "a footnote")
  pages <- split_rows(ft, max_height = 3)
  for (p in pages) {
    expect_equal(nrow_part(p, "footer"), 1)
  }
})

# --- split_to_pages ---

test_that("split_to_pages with max_height only equals split_rows", {
  ft <- flextable(iris)
  p_pages <- split_to_pages(ft, max_height = 3)
  p_rows <- split_rows(ft, max_height = 3)
  expect_equal(length(p_pages), length(p_rows))
})

test_that("split_to_pages with max_width only equals split_columns", {
  ft <- flextable(head(mtcars))
  p_pages <- split_to_pages(ft, max_width = 5)
  p_cols <- split_columns(ft, max_width = 5)
  expect_equal(length(p_pages), length(p_cols))
})

test_that("split_to_pages with both produces more pages", {
  ft <- flextable(iris)
  p_h <- split_to_pages(ft, max_height = 3)
  p_w <- split_to_pages(ft, max_width = 4)
  p_both <- split_to_pages(ft, max_width = 4, max_height = 3)
  expect_gte(length(p_both), length(p_h))
  expect_gte(length(p_both), length(p_w))
})

test_that("split_to_pages with no constraints returns single-element list", {
  ft <- flextable(head(iris))
  pages <- split_to_pages(ft)
  expect_true(is.list(pages))
  expect_length(pages, 1)
  expect_s3_class(pages[[1]], "flextable")
})

test_that("split_to_pages always returns a list", {
  ft <- flextable(head(iris))
  # even when table fits
  pages <- split_to_pages(ft, max_width = 20, max_height = 20)
  expect_true(is.list(pages))
  expect_length(pages, 1)
})

test_that("split_to_pages every element is a flextable", {
  ft <- flextable(iris)
  pages <- split_to_pages(ft, max_width = 4, max_height = 3)
  for (p in pages) {
    expect_s3_class(p, "flextable")
  }
})

test_that("split_columns moves the spans and styles of repeated columns", {
  ft <- flextable(head(iris, 2))
  ft <- add_header_row(ft, values = c("Sepal", "Petal", "Sp"), colwidths = c(2, 2, 1))
  ft <- width(ft, j = "Species", width = 1)
  ft <- bg(ft, j = "Species", bg = "yellow", part = "body")
  pages <- split_columns(ft, max_width = 3, rep_cols = "Species")
  p <- pages[[1]]
  expect_identical(p$col_keys, c("Species", "Sepal.Length", "Sepal.Width"))
  # "Sp" on the repeated column, "Sepal" merged over the two next ones
  expect_equal(p$header$spans$rows[1, ], c(1, 2, 0))
  header_txt <- vapply(
    p$col_keys,
    function(k) paste(p$header$content$data[[1, k]]$txt, collapse = ""),
    ""
  )
  expect_identical(unname(header_txt), c("Sp", "Sepal", "Sepal"))
  expect_equal(p$header$colwidths, c(1, 0.75, 0.75))
  expect_identical(
    unname(p$body$styles$cells$background.color$data[1, ]),
    c("yellow", "transparent", "transparent")
  )
})

test_that("split_columns cuts the spans broken by a repeated column", {
  ft <- flextable(head(iris, 2))
  ft <- add_header_row(ft, values = c("Group", "Sp"), colwidths = c(4, 1))
  pages <- split_columns(ft, max_width = 2.5, rep_cols = "Sepal.Width")
  for (p in pages) {
    expect_true(flextable:::valid_row_spans(p$header$spans$rows))
  }
  # the repeated column, moved first, keeps "Group" on its own
  p <- pages[[1]]
  expect_identical(p$col_keys, c("Sepal.Width", "Sepal.Length", "Petal.Length"))
  expect_equal(p$header$spans$rows[1, ], c(1, 1, 1))
})

test_that("split_rows reads the groups of paginate()", {
  dat <- iris[c(1:4, 51:54, 101:104), ]
  ft <- paginate(flextable(dat), group = "Species", group_def = "rle")
  expect_identical(flextable:::keep_with_next_starts(ft), c(1L, 5L, 9L))
  pages <- split_rows(ft, max_height = 2.6, group = "keep_with_next")
  species <- lapply(pages, function(p) unique(as.character(p$body$dataset$Species)))
  # each species on one page, none split
  expect_true(all(lengths(species) == 1L))
  expect_setequal(unlist(species), c("setosa", "versicolor", "virginica"))
  # the same through split_to_pages()
  expect_length(
    split_to_pages(ft, max_height = 2.6, group = "keep_with_next"),
    length(pages)
  )
  expect_error(split_rows(ft, max_height = 2, group = "rows"), "keep_with_next")
})

test_that("row heights are measured with the text wrapped at the widths", {
  dat <- data.frame(
    term = c(
      "Gastrointestinal disorders - Nausea and vomiting",
      "Headache",
      "Skin and subcutaneous tissue disorders"
    ),
    n = c("12 (5.1%)", "3 (1.2%)", "7 (2.9%)")
  )
  # no wrapping: the heights of dim_pretty()
  ft <- autofit(flextable(dat))
  expect_equal(flextable:::wrapped_row_heights(ft), dim_pretty(ft)$heights)

  # a narrow column: the heights of the rows drawn by gen_grob()
  ft <- width(flextable(dat), j = "term", width = 1.2)
  wrapped <- flextable:::wrapped_row_heights(ft)
  drawn <- gen_grob(ft, fit = "fixed", autowidths = FALSE, wrapping = TRUE)$ftpar$heights
  expect_equal(wrapped, drawn, tolerance = 0.03)
  # the long terms take several lines
  expect_gt(wrapped[2], 2 * dim_pretty(ft)$heights[2])
})

test_that("split_rows uses the heights of wrapped text", {
  dat <- data.frame(
    term = rep("Gastrointestinal disorders - Nausea and vomiting", 12),
    n = sprintf("%d (5.1%%)", 1:12)
  )
  ft <- width(flextable(dat), j = "term", width = 1.2)
  max_height <- 3
  pages <- split_rows(ft, max_height = max_height)
  # each page holds in max_height once wrapped
  for (p in pages) {
    expect_lte(sum(flextable:::wrapped_row_heights(p)), max_height)
  }
  # more pages than when the text does not wrap
  expect_gt(length(pages), length(split_rows(autofit(ft), max_height = max_height)))
})

test_that("split_columns uses the widths of the table", {
  dat <- data.frame(
    term = c("Gastrointestinal disorders - Nausea and vomiting", "Headache"),
    a = c("12 (5.1%)", "3 (1.2%)"),
    b = c("7 (2.9%)", "1 (0.4%)"),
    c = c("4 (1.7%)", "2 (0.8%)"),
    e = c("9 (3.8%)", "5 (2.1%)")
  )
  page_widths <- function(pages) vapply(pages, function(p) sum(dim(p)$widths), 1)

  # autofit(): each page holds in max_width
  ft <- autofit(flextable(dat))
  pages <- split_columns(ft, max_width = 6, rep_cols = "term")
  expect_true(all(page_widths(pages) <= 6))

  # a narrow column set by width(): the other columns share the pages
  ft <- width(ft, j = "term", width = 1.2)
  pages <- split_columns(ft, max_width = 4, rep_cols = "term")
  expect_length(pages, 2L)
  expect_true(all(page_widths(pages) <= 4))
})

# text shown by the cells of a row (or a column) of a part
cell_txt <- function(part, i = NULL, j = NULL) {
  data <- part$content$data
  if (is.null(i)) i <- seq_len(nrow(data))
  if (is.null(j)) j <- seq_len(ncol(data))
  vapply(
    data[i, j, drop = FALSE],
    function(chunk) paste(chunk$txt, collapse = ""),
    ""
  )
}

test_that("splitting a table of one column keeps a data.frame", {
  ft <- flextable(data.frame(a = 1:60))
  for (pages in list(
    split_rows(ft, max_height = 4),
    split_to_pages(ft, max_height = 4, max_width = 1)
  )) {
    expect_gt(length(pages), 1L)
    for (p in pages) {
      expect_s3_class(p$body$dataset, "data.frame")
      expect_gt(nrow_part(p, "body"), 0L)
    }
  }
  # down to one column by split_columns()
  ft <- width(flextable(data.frame(a = 1:3, b = 1:3)), width = 2)
  pages <- split_columns(ft, max_width = 2)
  expect_length(pages, 2L)
  for (p in pages) {
    expect_s3_class(p$body$dataset, "data.frame")
    expect_identical(nrow_part(p, "body"), 3L)
  }
  # a row added to a table of one column
  ft <- add_body_row(flextable(data.frame(a = 1:3)), values = "x", top = FALSE)
  expect_identical(nrow_part(ft, "body"), 4L)
})

test_that("split_columns keeps the merges of the header, cut by the page", {
  wide <- data.frame(
    id = sprintf("S%02d", 1:3),
    matrix(1:27, 3, 9, dimnames = list(NULL, sprintf("V%d", 1:9)))
  )
  ft <- flextable(wide)
  ft <- add_header_row(
    ft,
    values = c("", "Visit 1", "Visit 2", "Visit 3"),
    colwidths = c(1, 3, 3, 3)
  )
  ft <- width(ft, width = 0.8)
  pages <- split_columns(ft, max_width = 0.8 * 5, rep_cols = "id")
  expect_length(pages, 3L)
  # page 1: Visit 1 kept whole, Visit 2 cut after its first column
  expect_equal(pages[[1]]$header$spans$rows[1, ], c(1, 3, 0, 0, 1))
  expect_identical(
    unname(cell_txt(pages[[1]]$header, i = 1)),
    c("", "Visit 1", "Visit 1", "Visit 1", "Visit 2")
  )
  # page 2: the rest of Visit 2, then the start of Visit 3
  expect_equal(pages[[2]]$header$spans$rows[1, ], c(1, 2, 0, 2, 0))
  expect_identical(
    unname(cell_txt(pages[[2]]$header, i = 1)),
    c("", "Visit 2", "Visit 2", "Visit 3", "Visit 3")
  )
  expect_equal(pages[[3]]$header$spans$rows[1, ], c(1, 1))
})

test_that("a cut merge shows its content on both pages", {
  # merge_at() keeps the content of the first cell only
  ft <- flextable(data.frame(a = c("x", "y"), b = 1:2, c = 3:4, d = 5:6))
  ft <- merge_at(ft, i = 1, j = 2:4)
  ft <- width(ft, width = 1)
  pages <- split_columns(ft, max_width = 3, rep_cols = "a")
  expect_equal(pages[[2]]$body$spans$rows[1, ], c(1, 1))
  expect_identical(unname(cell_txt(pages[[2]]$body, i = 1)), c("x", "1"))
})

test_that("split_rows keeps the vertical merges, cut by the page", {
  dat <- data.frame(grp = rep(c("A", "B"), each = 6), val = 1:12)
  ft <- merge_v(flextable(dat), j = "grp")
  ft <- merge_at(ft, i = 1:2, j = "val")
  heights <- flextable:::wrapped_row_heights(ft)
  # room for the header and 4 rows (the last row is a little higher)
  pages <- split_rows(ft, max_height = sum(heights[1:5]) + 0.05)
  expect_length(pages, 3L)
  # page 1: A over rows 1 to 4, val merged over rows 1 and 2
  expect_equal(pages[[1]]$body$spans$columns[, 1], c(4, 0, 0, 0))
  expect_equal(pages[[1]]$body$spans$columns[, 2], c(2, 0, 1, 1))
  # page 2: the end of A, then the start of B, each merged on its rows
  expect_equal(pages[[2]]$body$spans$columns[, 1], c(2, 0, 2, 0))
  expect_identical(unname(cell_txt(pages[[2]]$body, j = 1)), c("A", "A", "B", "B"))
  expect_equal(pages[[3]]$body$spans$columns[, 1], c(4, 0, 0, 0))
  for (p in pages) {
    expect_equal(p$body$spans$rows, matrix(1, nrow = 4, ncol = 2))
  }
})

# a table of two groups of rows: one of 31 rows, one of 4
two_groups_ft <- function() {
  dat <- data.frame(
    term = c("Block A", sprintf("term %d", 1:30), "Block B", sprintf("term %d", 1:3)),
    n = 1
  )
  ft <- width(flextable(dat), width = 2)
  paginate(ft, init = FALSE, hdr_ftr = TRUE, group = c(1L, 32L), group_def = "starts")
}
page_heights <- function(pages) {
  vapply(pages, function(p) sum(flextable:::wrapped_row_heights(p)), 1)
}

test_that("split_rows warns once for the groups higher than the page", {
  ft <- two_groups_ft()
  expect_warning(
    pages <- split_rows(ft, max_height = 3, group = "keep_with_next"),
    "Rows too high for the page, kept whole: rows 1 to 31"
  )
  # the group is kept whole, on its own page
  expect_length(pages, 2L)
  expect_identical(nrow_part(pages[[1]], "body"), 31L)
  # "keep": the same pages, no warning
  expect_no_warning(
    kept <- split_rows(ft, max_height = 3, group = "keep_with_next", oversized = "keep")
  )
  expect_identical(lengths(lapply(kept, `[[`, "body")), lengths(lapply(pages, `[[`, "body")))
  expect_error(split_rows(ft, max_height = 3, oversized = "cut"), "oversized")
})

test_that("split_rows cuts the groups higher than the page with oversized = 'split'", {
  ft <- two_groups_ft()
  expect_no_warning(
    pages <- split_rows(ft, max_height = 3, group = "keep_with_next", oversized = "split")
  )
  expect_gt(length(pages), 2L)
  expect_true(all(page_heights(pages) <= 3))
  # the other group is kept whole, on the last page
  last <- pages[[length(pages)]]
  expect_identical(last$body$dataset$term, c("Block B", sprintf("term %d", 1:3)))
  # a row higher than the page cannot be cut: kept, with a warning
  ft <- flextable(data.frame(x = c("a", paste(rep("word", 400), collapse = " "), "b")))
  ft <- width(ft, width = 1)
  expect_warning(
    split_rows(ft, max_height = 2, oversized = "split"),
    "row 2"
  )
  expect_no_warning(split_rows(ft, max_height = 2, oversized = "keep"))
})

test_that("split_rows takes the height of the first page, then of the next ones", {
  ft <- flextable(iris)
  pages <- split_rows(ft, max_height = c(2, 4))
  heights <- page_heights(pages)
  expect_lte(heights[1], 2)
  expect_true(all(heights[-1] <= 4))
  # the first page holds fewer rows than the next ones
  expect_lt(nrow_part(pages[[1]], "body"), nrow_part(pages[[2]], "body"))
  # the same through split_to_pages()
  expect_identical(
    length(split_to_pages(ft, max_height = c(2, 4))),
    length(pages)
  )
  expect_error(split_rows(ft, max_height = c(2, 3, 4)), "one or two numbers")
})

test_that("split_columns warns for a column wider than the page", {
  ft <- flextable(data.frame(a = "x", b = "y", c = 1))
  ft <- width(ft, j = "b", width = 5)
  expect_warning(
    pages <- split_columns(ft, max_width = 3, rep_cols = "a"),
    "Columns too wide for the page after the repeated columns, kept whole: column b"
  )
  expect_length(pages, 2L)
  expect_no_warning(split_columns(ft, max_width = 3, rep_cols = "a", oversized = "keep"))
  # through split_to_pages()
  expect_no_warning(
    split_to_pages(ft, max_width = 3, rep_cols = "a", oversized = "keep")
  )
})

# three visits of three columns, under a header row that merges them all
visits_ft <- function() {
  wide <- data.frame(
    id = sprintf("S%02d", 1:3),
    matrix(1:27, 3, 9, dimnames = list(NULL, sprintf("V%d", 1:9)))
  )
  ft <- flextable(wide)
  ft <- add_header_row(
    ft,
    values = c("", "Visit 1", "Visit 2", "Visit 3"),
    colwidths = c(1, 3, 3, 3)
  )
  ft <- add_header_row(ft, values = c("", "Treatment"), colwidths = c(1, 9))
  width(ft, width = 0.8)
}
page_keys <- function(pages) lapply(pages, `[[`, "col_keys")

test_that("split_columns keeps the groups of the header together", {
  ft <- visits_ft()
  pages <- split_columns(ft, max_width = 0.8 * 5, rep_cols = "id", group = "header")
  expect_identical(
    page_keys(pages),
    list(
      c("id", "V1", "V2", "V3"),
      c("id", "V4", "V5", "V6"),
      c("id", "V7", "V8", "V9")
    )
  )
  # "Treatment", over all the columns, is cut on each page
  expect_equal(pages[[2]]$header$spans$rows[1, ], c(1, 3, 0, 0))
  # without groups, the visits are cut
  expect_identical(
    page_keys(split_columns(ft, max_width = 0.8 * 5, rep_cols = "id"))[[1]],
    c("id", "V1", "V2", "V3", "V4")
  )
  # the same groups given by their first columns, by name or by position
  starts <- split_columns(
    ft,
    max_width = 0.8 * 5,
    rep_cols = "id",
    group = c("V1", "V4", "V7")
  )
  expect_identical(page_keys(starts), page_keys(pages))
  expect_identical(
    page_keys(split_columns(ft, max_width = 0.8 * 5, rep_cols = "id", group = c(2, 5, 8))),
    page_keys(pages)
  )
  # through split_to_pages()
  expect_identical(
    page_keys(split_to_pages(ft, max_width = 0.8 * 5, rep_cols = "id", group_cols = "header")),
    page_keys(pages)
  )
  expect_error(split_columns(ft, max_width = 4, group = "V10"), "unknown column")
  expect_error(split_columns(ft, max_width = 4, group = 11), "between 1 and 10")
})

test_that("split_columns warns for groups of columns wider than the page, or cuts them", {
  ft <- visits_ft()
  # room for two columns next to id: each visit is too wide
  expect_warning(
    pages <- split_columns(ft, max_width = 0.8 * 3, rep_cols = "id", group = "header"),
    "columns V1 to V3, 2.40 in for 1.60 in; columns V4 to V6"
  )
  expect_length(pages, 3L)
  expect_no_warning(
    pages <- split_columns(
      ft,
      max_width = 0.8 * 3,
      rep_cols = "id",
      group = "header",
      oversized = "split"
    )
  )
  widths <- vapply(pages, function(p) sum(dim(p)$widths), 1)
  expect_true(all(widths <= 0.8 * 3 + 1e-9))
})

test_that("a group too large is cut along the groups of the next level", {
  # two arms of two visits of two columns
  dat <- data.frame(id = "S01", matrix(1:8, 1, 8, dimnames = list(NULL, sprintf("V%d", 1:8))))
  ft <- flextable(dat)
  ft <- add_header_row(
    ft,
    values = c("", sprintf("Visit %d", 1:4)),
    colwidths = c(1, 2, 2, 2, 2)
  )
  ft <- add_header_row(ft, values = c("", "Arm A", "Arm B"), colwidths = c(1, 4, 4))
  ft <- width(ft, width = 1)
  # an arm (4 in) does not fit next to id (3 in left), a visit does
  pages <- split_columns(
    ft,
    max_width = 4,
    rep_cols = "id",
    group = "header",
    oversized = "split"
  )
  expect_identical(
    page_keys(pages),
    list(
      c("id", "V1", "V2"),
      c("id", "V3", "V4"),
      c("id", "V5", "V6"),
      c("id", "V7", "V8")
    )
  )
})

test_that("split_sizes measures the groups as the splitting functions do", {
  ft <- two_groups_ft()
  sizes <- split_sizes(ft, group = "keep_with_next")
  expect_identical(sizes$rows$first, c(1L, 32L))
  expect_identical(sizes$rows$last, c(31L, 35L))
  heights <- flextable:::wrapped_row_heights(ft)
  expect_equal(sum(sizes$rows$height) + sizes$fixed_height, sum(heights))
  # the group that split_rows() names is the one higher than the room
  room <- 3 - sizes$fixed_height
  expect_identical(which(sizes$rows$height > room), 1L)
  expect_warning(
    split_rows(ft, max_height = 3, group = "keep_with_next"),
    sprintf("rows 1 to 31, %.2f in for %.2f in", sizes$rows$height[1], room),
    fixed = TRUE
  )
  # without groups, one group per row
  expect_identical(nrow(split_sizes(ft)$rows), nrow_part(ft, "body"))
})

test_that("split_sizes measures the groups of columns and the repeated columns", {
  ft <- visits_ft()
  sizes <- split_sizes(ft, group_cols = "header", rep_cols = "id")
  expect_identical(sizes$columns$first, c("V1", "V4", "V7"))
  expect_identical(sizes$columns$last, c("V3", "V6", "V9"))
  expect_equal(sizes$columns$width, rep(2.4, 3))
  expect_equal(sizes$fixed_width, 0.8)
  # without groups and repeated columns, one group per column
  sizes <- split_sizes(ft)
  expect_identical(sizes$columns$first, ft$col_keys)
  expect_equal(sizes$fixed_width, 0)
  # in centimeters
  expect_equal(
    split_sizes(ft, group_cols = "header", rep_cols = "id", unit = "cm")$fixed_width,
    0.8 * 2.54
  )
})
