gdtools::register_liberationsans()

init_flextable_defaults()

set_flextable_defaults(
  font.family = "Liberation Sans",
  border.color = "#333333"
)


test_that("png is created", {
  ft <- as_flextable(iris)
  file <- tempfile(fileext = ".png")
  try(invisible(save_as_image(x = ft, path = file, res = 150)), silent = TRUE)
  expect_true(file.exists(file))
  expect_gt(file.info(file)$size, 20000)
})

test_that("merged borders", {
  local_edition(3)

  dat <- data.frame(a = c(1, 1, 2, 2, 5), b = 6:10)

  ft <- flextable(dat)
  ft <- merge_v(ft, ~a, part = "body")
  ft <- hline(
    x = ft,
    i = 2,
    part = "body",
    border = fp_border(color = "red")
  )

  gr <- gen_grob(ft)

  expect_length(gr$children, 10)

  expect_equal(gr$children[[3]]$children$borders$children[[1]]$gp$col, "red")

  expect_length(gr$children[[1]]$children$borders$children, 2)
  expect_equal(
    gr$children[[1]]$children$borders$children[[1]]$gp$col,
    "#333333"
  )
  expect_equal(
    gr$children[[1]]$children$borders$children[[1]]$x0,
    grid::unit(0, "npc")
  )
  expect_equal(
    gr$children[[1]]$children$borders$children[[1]]$x1,
    grid::unit(1, "npc")
  )
  expect_equal(
    gr$children[[1]]$children$borders$children[[1]]$y0,
    grid::unit(1, "npc")
  )
  expect_equal(
    gr$children[[1]]$children$borders$children[[1]]$y1,
    grid::unit(1, "npc")
  )

  expect_equal(
    gr$children[[1]]$children$borders$children[[2]]$gp$col,
    "#333333"
  )
  expect_equal(
    gr$children[[1]]$children$borders$children[[2]]$x0,
    grid::unit(0, "npc")
  )
  expect_equal(
    gr$children[[1]]$children$borders$children[[2]]$x1,
    grid::unit(1, "npc")
  )
  expect_equal(
    gr$children[[1]]$children$borders$children[[2]]$y0,
    grid::unit(0, "npc")
  )
  expect_equal(
    gr$children[[1]]$children$borders$children[[2]]$y1,
    grid::unit(0, "npc")
  )

  expect_length(gr$children[[10]]$children$borders$children, 1)

  expect_equal(
    gr$children[[10]]$children$borders$children[[1]]$gp$col,
    "#333333"
  )
  expect_equal(
    gr$children[[10]]$children$borders$children[[1]]$x0,
    grid::unit(0, "npc")
  )
  expect_equal(
    gr$children[[10]]$children$borders$children[[1]]$x1,
    grid::unit(1, "npc")
  )
  expect_equal(
    gr$children[[10]]$children$borders$children[[1]]$y0,
    grid::unit(0, "npc")
  )
  expect_equal(
    gr$children[[10]]$children$borders$children[[1]]$y1,
    grid::unit(0, "npc")
  )
})

test_that("text wrapping", {
  text <- "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat."
  source1 <- "DATA_SOURCE_A.COURSE_TITLE\nDATA_SOURCE_A.SUBJECT_DESCR\nDATA_SOURCE_A.CATALOG_NUMBER"
  source2 <- "DATA_SOURCE_A.GRADING_BASIS\nDATA_SOURCE_A.OFFICIAL_GRADE\nDATA_SOURCE_B.STUDENT_GROUP"

  temp_dat <- data.frame(
    label = c("Sources", "", "Notes"),
    col1 = c(source1, "", text),
    col2 = c(source2, "", text)
  )

  # Create table
  ft <- flextable(temp_dat)
  ft <- merge_h(ft, part = "body")

  gr <- gen_grob(ft, fit = "fixed")

  expect_length(gr$children, 9)
  expect_equal(gr$children[[5]]$children$contents$ftgrobs[[1]]$label, source1)
  expect_equal(gr$children[[6]]$children$contents$ftgrobs[[1]]$label, source2)

  # check wrap on 3 rows
  expect_length(gr$children[[5]]$children$contents$children, 3)
  expect_length(gr$children[[6]]$children$contents$children, 3)
  expect_equal(gr$children[[8]]$children$contents$ftgrobs[[1]]$label, "Notes")
  expect_length(gr$children[[8]]$children$contents$children, 1)
  expect_equal(gr$children[[9]]$children$contents$ftgrobs[[1]]$label, text)
  # check wrap on 3 rows
  expect_length(gr$children[[9]]$children$contents$children, 3)

  # check that height and width are greater than those of smaller cells
  expect_gt(
    gr$children$cell_2_2$children$contents$ftpar$height,
    gr$children$cell_1_2$children$contents$ftpar$height
  )
  expect_gt(
    gr$children$cell_2_2$children$contents$ftpar$width,
    gr$children$cell_2_1$children$contents$ftpar$width
  )
})

test_that("grid with raster", {
  skip_if_not_installed("magick")

  img.file <- file.path(
    R.home("doc"),
    "html",
    "logo.jpg"
  )
  myft <- flextable(head(iris))
  myft <- prepend_chunks(
    x = myft,
    i = 1:2,
    j = 1,
    as_image(src = img.file),
    part = "body"
  )
  ft <- autofit(myft)

  gr <- gen_grob(ft)

  expect_s3_class(gr$children[[6]]$children$contents$ftgrobs[[1]], "rastergrob")
  expect_s3_class(gr$children[[6]]$children$contents$ftgrobs[[2]], "text")
  expect_s3_class(
    gr$children[[11]]$children$contents$ftgrobs[[1]],
    "rastergrob"
  )
  expect_s3_class(gr$children[[11]]$children$contents$ftgrobs[[2]], "text")
  expect_s3_class(gr$children[[12]]$children$contents$ftgrobs[[1]], "text")
})

test_that("a word wider than its cell starts on a new line, then is split", {
  skip_if_not_installed("ragg")
  # the drawn lines of the only body cell: the first label is the header
  cell_lines <- function(text) {
    ft <- flextable(data.frame(x = text))
    ft <- width(ft, j = 1, width = 1.5)
    gr <- gen_grob(ft, fit = "fixed", wrapping = TRUE, autowidths = FALSE)
    find_labels <- function(x) {
      labels <- if (inherits(x, "text")) as.character(x$label)
      c(labels, unlist(lapply(x$children, find_labels), use.names = FALSE))
    }
    ragg::agg_png(withr::local_tempfile(fileext = ".png"))
    on.exit(grDevices::dev.off())
    grid::grid.draw(gr)
    find_labels(grid::grid.force(gr))[-1]
  }
  long <- strrep("abcdefghij", 6)

  lines <- cell_lines(paste("short", long, "end"))
  expect_identical(lines[1], "short ")
  expect_gt(nchar(lines[2]), 1L)
  expect_identical(paste(lines[-1], collapse = ""), paste(long, "end"))

  # the word comes first: there is no empty line above it
  lines <- cell_lines(long)
  expect_gt(length(lines), 1L)
  expect_gt(nchar(lines[1]), 1L)
  expect_identical(paste(lines, collapse = ""), long)

  # a word that fits is not moved or split differently
  expect_identical(cell_lines("ab cd"), "ab cd")
})

test_that("line breaks give the expected lines", {
  count_lines <- function(text, width = 3, wrapping = TRUE) {
    ft <- flextable(data.frame(x = text))
    ft <- width(ft, j = 1, width = width)
    gr <- gen_grob(
      ft,
      fit = "fixed",
      wrapping = wrapping,
      autowidths = !wrapping
    )
    find_contents <- function(x) {
      if (!is.null(x$ftgrobs)) {
        return(list(x))
      }
      unlist(lapply(x$children, find_contents), recursive = FALSE)
    }
    max(vapply(find_contents(gr), function(z) length(z$children), integer(1)))
  }
  for (wrapping in c(TRUE, FALSE)) {
    expect_equal(count_lines("a\nb", wrapping = wrapping), 2L)
    expect_equal(count_lines("\na", wrapping = wrapping), 2L)
    expect_equal(count_lines("a\n", wrapping = wrapping), 1L)
    # consecutive line breaks give empty lines
    expect_equal(count_lines("a\n\nb", wrapping = wrapping), 3L)
    expect_equal(count_lines("a\n\n\nb", wrapping = wrapping), 4L)
    expect_equal(count_lines("\n\na", wrapping = wrapping), 3L)
    expect_equal(count_lines("a\n\n", wrapping = wrapping), 2L)
    expect_equal(count_lines("a\nb\n\nc", wrapping = wrapping), 4L)
    expect_equal(count_lines("a\n \nb", wrapping = wrapping), 3L)
  }
  # a line break just after a wrapped line does not add an empty line
  expect_equal(count_lines("word word word word \nb", width = .5), 5L)
  expect_equal(count_lines("word word word word\n\nb", width = .5), 6L)
  long_word <- strrep("a", 30)
  n <- count_lines(paste0(long_word, "\nb"), width = .5)
  expect_equal(count_lines(paste0(long_word, "\n\nb"), width = .5), n + 1L)
})

test_that("cells with empty lines can be drawn", {
  ft <- flextable(data.frame(x = "a\n\nb"))
  gr <- gen_grob(ft, fit = "fixed")
  png <- withr::local_tempfile(fileext = ".png")
  ragg::agg_png(png, width = 2, height = 2, units = "in", res = 72)
  expect_no_error(grid::grid.draw(gr))
  grDevices::dev.off()
})

test_that("the height of a line does not depend on its text", {
  gdtools::font_set_liberation()
  text_height <- function(text) {
    ft <- flextable(data.frame(x = text))
    ft <- font(ft, fontname = "Liberation Sans", part = "all")
    ft <- padding(ft, padding = 0, part = "all")
    # borders take space in the rows
    ft <- border_remove(ft)
    gen_grob(ft, fit = "fixed")$ftpar$heights[2]
  }
  one_line <- vapply(c("xxx", "Hello", "Mg", "(N=86)"), text_height, numeric(1))
  expect_length(unique(round(one_line, 6)), 1L)

  # an empty line has the height of a line of text
  expect_equal(text_height("a\nb"), 2 * text_height("a"), tolerance = 1e-6)
  expect_equal(text_height("a\n\nb"), 3 * text_height("a"), tolerance = 1e-6)
})

test_that("tables with a single cell can be drawn", {
  one_cell <- delete_part(flextable(data.frame(x = "a")), part = "header")
  merged <- merge_at(
    delete_part(flextable(data.frame(x = "a", y = "b")), part = "header"),
    i = 1,
    j = 1:2
  )
  image <- compose(
    one_cell,
    j = 1,
    value = as_paragraph(as_image(
      src = file.path(R.home("doc"), "html", "logo.jpg"),
      width = .3,
      height = .2
    ))
  )
  png <- withr::local_tempfile(fileext = ".png")
  ragg::agg_png(png, width = 2, height = 2, units = "in", res = 72)
  on.exit(grDevices::dev.off(), add = TRUE)

  for (ft in list(one_cell, merged, image)) {
    expect_no_error(grid::grid.draw(gen_grob(ft, fit = "fixed")))
  }

  # the background is kept, with or without a fill
  fill_of <- function(ft) {
    gen_grob(ft, fit = "fixed")$children[[1]]$children$background$gp$fill
  }
  expect_null(fill_of(one_cell))
  expect_equal(fill_of(bg(one_cell, bg = "yellow")), "yellow")
  expect_equal(fill_of(bg(merged, bg = "yellow")), "yellow")
})

test_that("a struck-through text gets a segment in the grob", {
  struck_names <- function(g) {
    out <- character(0)
    if (inherits(g, "gTree") && any(vapply(g$children, inherits, NA, "segments")) &&
        any(vapply(g$children, inherits, NA, "text"))) {
      out <- g$name
    }
    if (inherits(g, "gTree")) for (k in g$children) out <- c(out, struck_names(k))
    out
  }
  mk <- function(strike) {
    p <- fp_text_default()
    p$strike <- strike
    ft <- compose(
      flextable(data.frame(a = "x")), i = 1, j = "a",
      value = as_paragraph(as_chunk("ESSAI", props = p))
    )
    g <- gen_grob(ft)
    officer::plot_in_png(
      code = {
        grid::grid.newpage()
        grid::grid.draw(g)
        grid::grid.force()
        drawn <- grid::grid.grab()
      },
      width = 3,
      height = 2,
      path = withr::local_tempfile(fileext = ".png")
    )
    drawn
  }
  expect_length(struck_names(mk(TRUE)), 1)
  expect_length(struck_names(mk(FALSE)), 0)
})

test_that("a Word field is left out of a drawing, not an error", {
  # a field has no text (`txt` is NA): measured, its width was NA, and
  # layout_lines() stopped on `if (cur_width > available)`
  ft <- flextable(data.frame(a = "x"))
  ft <- compose(ft, j = "a", value = as_paragraph("before ", as_word_field("PAGE")))
  expect_no_error(gr <- gen_grob(ft))
  file <- tempfile(fileext = ".png")
  expect_no_error(save_as_image(ft, path = file))
  expect_true(file.exists(file))
  file <- tempfile(fileext = ".svg")
  save_as_image(ft, path = file)
  svg <- paste(readLines(file), collapse = "")
  expect_match(svg, "before", fixed = TRUE)
  expect_false(grepl("PAGE", svg, fixed = TRUE))
})
