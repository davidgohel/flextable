# Excel output ----
#
# Every cell of the table is written as a rich text cell: the chunks that
# flextable has already computed, with their properties, and the format of
# the cell. Nothing is written as a number: the separators of a number cell
# follow whoever opens the workbook and cannot be fixed in the file, so text
# is the only way to show what the other outputs show.

# The chunks of one cell (rows of `information_data_chunk()`, in order) as a
# fpar. A cell of 'Excel' holds text: a line break and a tab become the
# characters a cell shows, a link and markdown for Quarto keep their text (the
# one shown in the other outputs without them), and an image, an equation or
# a field are left out. Attribute "lost" names what was left out, or lost
# along, as officer names it, for one warning by the caller.
chunks_as_fpar <- function(chunks, text_align = NA) {
  types <- runs_types(chunks)
  lost <- c(
    rep("image", sum(types$is_raster)),
    rep("equation", sum(types$is_equation)),
    rep("field", sum(types$is_word_field)),
    rep("link", sum(types$is_hlink))
  )
  left_out <- types$is_equation | types$is_raster | types$is_word_field
  runs <- list()
  for (i in seq_len(nrow(chunks))) {
    if (left_out[i]) {
      next
    }
    txt <- if (types$is_soft_return[i]) {
      "\n"
    } else if (types$is_tab[i]) {
      "\t"
    } else {
      chunks$txt[i]
    }
    if (is.na(txt) || !nzchar(txt)) {
      next
    }
    va <- chunks$vertical.align[i]
    runs[[length(runs) + 1L]] <- officer::ftext(
      txt,
      officer::fp_text_lite(
        font.size = chunks$font.size[i],
        italic = chunks$italic[i],
        bold = chunks$bold[i],
        underlined = chunks$underlined[i],
        strike = chunks$strike[i],
        color = chunks$color[i],
        font.family = chunks$font.family[i],
        vertical.align = if (va %in% c("superscript", "subscript")) {
          va
        } else {
          "baseline"
        }
      )
    )
  }
  fp_p <- officer::fp_par(
    text.align = if (is.na(text_align)) "left" else text_align
  )
  out <- do.call(officer::fpar, c(runs, list(fp_p = fp_p)))
  attr(out, "lost") <- lost
  out
}

# One warning for what the cells of a table left out, in the words of
# officer::sheet_write_data().
warn_left_out_of_cells <- function(lost) {
  if (!length(lost)) {
    return(invisible())
  }
  counts <- table(lost)
  kinds <- paste(
    sprintf("%s (%d)", names(counts), as.integer(counts)),
    collapse = ", "
  )
  warning(
    "Left out of the cells of the workbook: ",
    kinds,
    ". ",
    "A cell of 'Excel' holds text",
    if (any(lost %in% c("image", "equation"))) {
      ": an image or an equation goes in a drawing, with officer::sheet_add_drawing()."
    } else {
      "."
    },
    call. = FALSE
  )
}

# `start_row` and `start_col`, refused unless a cell of a sheet.
check_xlsx_start <- function(start_row, start_col) {
  for (arg in c("start_row", "start_col")) {
    v <- if (arg == "start_row") start_row else start_col
    if (
      !is.numeric(v) || length(v) != 1L || is.na(v) || v < 1 || v != round(v)
    ) {
      stop(
        "`",
        arg,
        "` must be a whole number from 1, as rows and columns are ",
        "numbered in 'Excel'; it is ",
        format(v),
        ".",
        call. = FALSE
      )
    }
  }
}

# One fp_cell from a row of `information_data_cell()`.
xlsx_fp_cell <- function(cell) {
  border <- function(side) {
    officer::fp_border(
      color = cell[[paste0("border.color.", side)]],
      style = cell[[paste0("border.style.", side)]],
      width = cell[[paste0("border.width.", side)]]
    )
  }
  officer::fp_cell(
    border.bottom = border("bottom"),
    border.top = border("top"),
    border.left = border("left"),
    border.right = border("right"),
    background.color = cell$background.color,
    vertical.align = cell$vertical.align,
    text.direction = cell$text.direction
  )
}

#' @export
#' @importFrom officer sheet_write_data
#' @title Add a 'flextable' into a sheet of an 'Excel' workbook
#' @family officer_integration
#' @description [officer::sheet_write_data()] method for adding a
#' flextable into a sheet of an 'Excel' workbook made with
#' [officer::read_xlsx()].
#'
#' Every cell is written as text, with the formatting of its content
#' (font, size, bold, italic, colour, superscript...) and of the cell
#' (background, borders, alignments, text direction); merged cells are
#' merged and the widths of the columns are set. Numbers are written as
#' they are displayed, as text: they cannot be summed in 'Excel'. To get
#' the data, write the data.frame with [officer::sheet_write_data()].
#'
#' A cell of 'Excel' holds text: a line break and a tab are written as the
#' characters a cell shows, a link and markdown for Quarto keep their text,
#' and an image, an equation or a field are left out. One warning names what
#' was left out or lost. A sheet of 'Excel' has no caption: the caption of the
#' table, if any, is left out, with a warning, as on a slide.
#'
#' A column of a sheet has one width. A column that already has a width of
#' its own, different from the one of the table, keeps it, and a warning
#' names it: two tables over the same columns would want two widths.
#' [save_as_xlsx()] gives each table its own sheet, so that this cannot
#' happen there.
#' @param x an rxlsx object, made with [officer::read_xlsx()]
#' @param value a flextable
#' @param sheet sheet name
#' @param start_row,start_col position of the top left cell of the table
#' @param widths if `TRUE`, the widths of the columns of the table are set
#' on the columns of the sheet, except where a column already has another
#' width; if `FALSE`, the widths of the sheet are left as they are.
#' @param ... unused
#' @return the rxlsx object
#' @examples
#' library(officer)
#' x <- read_xlsx()
#' x <- sheet_write_data(x, value = flextable(head(iris)), sheet = "Feuil1")
#' print(x, target = tempfile(fileext = ".xlsx"))
#' @seealso [save_as_xlsx()]
sheet_write_data.flextable <- function(
  x,
  value,
  sheet,
  start_row = 1L,
  start_col = 1L,
  widths = TRUE,
  ...
) {
  value <- flextable_global$defaults$post_process_all(value)
  check_xlsx_start(start_row, start_col)
  start_row <- as.integer(start_row)
  start_col <- as.integer(start_col)
  col_keys <- value$col_keys
  lost <- character(0)

  # a sheet has no caption: left out, with a warning
  warn_caption_left_out(value, "workbook")

  cells <- as.data.frame(information_data_cell(value))
  pars <- as.data.frame(information_data_paragraph(value))
  spans <- as.data.frame(fortify_span(value))
  chunks <- as.data.frame(information_data_chunk(value))
  key <- function(d) paste(d$.part, d$.row_id, d$.col_id, sep = "|")
  cell_key <- key(cells)
  pars <- pars[match(cell_key, key(pars)), ]
  spans <- spans[match(cell_key, key(spans)), ]
  chunks <- chunks[order(chunks$.chunk_index), ]
  chunk_groups <- split(chunks, key(chunks))

  # rows of the sheet: the parts one after the other
  parts <- c("header", "body", "footer")
  nrows <- vapply(parts, function(p) nrow_part(value, p), integer(1L))
  offset <- cumsum(c(0L, nrows))[seq_along(parts)]
  names(offset) <- parts
  sheet_row <- start_row +
    offset[as.character(cells$.part)] +
    cells$.row_id -
    1L
  sheet_col <- start_col + match(cells$.col_id, col_keys) - 1L

  # in fortify_span(), `rowspan` is the span along the row (columns) and
  # `colspan` the span along the column (rows)
  across <- spans$rowspan
  down <- spans$colspan
  text_align <- pars$text.align

  # one fp_cell for each distinct format: most cells share theirs
  style_cols <- c(
    paste0(
      "border.",
      rep(c("color", "style", "width"), each = 4),
      ".",
      c("bottom", "top", "left", "right")
    ),
    "background.color",
    "vertical.align",
    "text.direction"
  )
  style_data <- cells[style_cols]
  style_sig <- do.call(paste, c(style_data, sep = "|"))
  fp_cells <- list()

  for (i in seq_len(nrow(cells))) {
    covered <- across[i] < 1L || down[i] < 1L
    content <- if (covered) {
      officer::fpar("")
    } else {
      f <- chunks_as_fpar(chunk_groups[[cell_key[i]]], text_align[i])
      lost <- c(lost, attr(f, "lost"))
      f
    }
    fpc <- fp_cells[[style_sig[i]]]
    if (is.null(fpc)) {
      fpc <- xlsx_fp_cell(lapply(style_data, `[[`, i))
      fp_cells[[style_sig[i]]] <- fpc
    }
    x <- sheet_write_data(
      x,
      content,
      sheet = sheet,
      start_row = sheet_row[i],
      start_col = sheet_col[i],
      fp_c = fpc
    )
    if (!covered && (across[i] > 1L || down[i] > 1L)) {
      x <- officer::sheet_merge_cells(
        x,
        sheet = sheet,
        ref = officer::xlsx_range_ref(
          NULL,
          sheet_row[i],
          sheet_col[i],
          sheet_row[i] + down[i] - 1L,
          sheet_col[i] + across[i] - 1L,
          absolute = FALSE
        )
      )
    }
  }

  if (isTRUE(widths)) {
    x <- xlsx_set_widths(x, value, sheet, start_col)
  }

  # a height is set only where the table says it is exact: elsewhere
  # 'Excel' fits the row to its wrapped text
  heights <- fortify_height(value)
  hrule <- fortify_hrule(value)
  exact <- unique(merge(heights, hrule, by = c(".part", ".row_id")))
  exact <- exact[exact$hrule %in% "exact", ]
  if (nrow(exact)) {
    x <- officer::sheet_set_heights(
      x,
      sheet = sheet,
      rows = start_row + offset[as.character(exact$.part)] + exact$.row_id - 1L,
      heights = exact$height
    )
  }

  warn_left_out_of_cells(lost)
  x
}

# The widths of the table onto the columns of the sheet. A column that
# already has another width keeps it, and is named in a warning.
xlsx_set_widths <- function(x, value, sheet, start_col) {
  cols <- start_col + seq_along(value$col_keys) - 1L
  wanted <- dim(value)$widths
  already <- officer::sheet_get_widths(x, sheet = sheet, cols = cols)
  # a width read back has been through Excel's unit, rounded to a
  # hundredth of a digit: a smaller difference is the same width
  conflict <- !is.na(already) & abs(already - wanted) > 0.001
  for (k in which(conflict)) {
    warning(
      sprintf(
        paste0(
          "column %s of this sheet is %s in wide and the column '%s' of ",
          "this table wants %s in: a worksheet column has one width, so ",
          "the one already there was kept."
        ),
        officer::xlsx_col_letters(cols[k]),
        format(round(already[k], 2)),
        value$col_keys[k],
        format(round(wanted[k], 2))
      ),
      call. = FALSE
    )
  }
  if (any(!conflict)) {
    x <- officer::sheet_set_widths(
      x,
      sheet = sheet,
      cols = cols[!conflict],
      widths = wanted[!conflict]
    )
  }
  x
}

#' @export
#' @title Save flextable objects in an 'Excel' file
#' @description Save flextable objects in an 'Excel' workbook, one table
#' to a sheet, with [sheet_write_data.flextable()]. The name of a sheet is
#' the name of the table in `...` or `values`, otherwise "Table 1",
#' "Table 2"... A sheet name follows the rules of 'Excel', 31 characters at
#' most among them, and two names cannot differ only by their case: see
#' [officer::xlsx_check_sheet_name()]. The names are checked before anything
#' is written.
#' @inheritParams save_as_docx
#' @return a string containing the full name of the generated file
#' @family flextable print function
#' @examples
#' ft1 <- flextable(head(iris))
#' tf <- tempfile(fileext = ".xlsx")
#' save_as_xlsx(ft1, path = tf)
#'
#' ft2 <- flextable(head(mtcars))
#' tf <- tempfile(fileext = ".xlsx")
#' save_as_xlsx(`iris table` = ft1, `mtcars table` = ft2, path = tf)
save_as_xlsx <- function(..., values = NULL, path) {
  if (is.null(values)) {
    values <- list(...)
  }
  values <- Filter(function(x) inherits(x, "flextable"), values)
  if (!length(values)) {
    stop("`save_as_xlsx()` needs at least one flextable.", call. = FALSE)
  }
  titles <- names(values)
  if (is.null(titles)) {
    titles <- rep("", length(values))
  }
  missing <- !nzchar(titles)
  titles[missing] <- paste("Table", which(missing))
  # the names are sheet names: checked before anything is written
  for (title in titles) {
    officer::xlsx_check_sheet_name(title)
  }

  x <- officer::read_xlsx()
  # the sheet of the template goes before the tables come, so that a table
  # may take its name ("Feuil1"); a sheet waits meanwhile, a workbook having a
  # sheet at least
  template_sheet <- officer::sheet_names(x)
  waiting <- "flextable waiting sheet"
  x <- officer::add_sheet(x, label = waiting)
  x <- officer::sheet_remove(x, sheet = template_sheet)
  for (i in seq_along(values)) {
    x <- officer::add_sheet(x, label = titles[i])
    x <- sheet_write_data(x, values[[i]], sheet = titles[i])
  }
  x <- officer::sheet_remove(x, sheet = waiting)
  x <- officer::sheet_select(x, sheet = titles[1])
  print(x, target = path)
  invisible(path)
}
