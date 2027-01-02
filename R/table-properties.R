#' @importFrom officer table_layout table_width table_colwidths prop_table
#' @export
#' @title Set table layout and width properties
#' @description Set table layout and table width. Default to fixed
#' algorithm.
#'
#' If layout is fixed, column widths will be used to display the table;
#' `width` is ignored.
#'
#' If layout is autofit, column widths will not be used;
#' table width is used (as a percentage).
#'
#' Each call sets all the properties of the table: an argument, or an
#' element of an `opts_*` list, that is not given takes its default value
#' again, from [set_flextable_defaults()], and what an earlier call set is
#' lost. Give all the properties of a table in one call.
#'
#' A wrong value stops the call, with its name and what it can be, and so
#' does a name that is not an element of `opts_html`, `opts_word`,
#' `opts_pdf` or `scroll`.
#' @note
#' PowerPoint output ignore 'autofit layout'.
#' @template params_x
#' @param layout 'autofit' or 'fixed' algorithm. Default to 'fixed'. An
#' 'autofit' layout lets HTML, Word, LaTeX, Typst and RTF work out the
#' widths of the columns from their content. In LaTeX, a column then
#' takes the width of its content and its text is not wrapped: a long text
#' can make the table wider than the page. A slide, a sheet of 'Excel' and
#' an image have no such layout: there the columns keep the widths of the
#' table, and a warning says so; measure them with [autofit()] or set them
#' with [width()].
#' @param width The parameter has a different effect depending on the
#' output format. Users should consider it as a minimum width.
#' In HTML, it is the minimum width of the space that the
#' table should occupy. In Word, it is a preferred size and Word
#' may decide not to strictly stick to it. It is used only with an
#' 'autofit' layout. LaTeX, RTF, PowerPoint, 'Excel' and an image have no
#' place for it, and a warning says so when it is set. Its default value is
#' 0, as an effect, it only use necessary width to display all content.
#' @param align alignment in document (Word, HTML, PDF, Typst and RTF),
#' supported values are 'left', 'center' and 'right'. A slide, a sheet and
#' an image have no container to align a table in: it is ignored there,
#' without a warning.
#' @param opts_html html options as a list. Supported elements are:
#' - 'extra_css': extra css instructions to be integrated with the HTML
#' code of the table.
#' - 'scroll': NULL or a list if you want to add a scroll-box.
#'     - Use an empty list to add an horizontal scroll.  The with
#'     is fixed, corresponding to the container's width.
#'     - If the list has a value named `height` it will be used as
#'     height and the scroll will happen also vertically. The height
#'     will be in pixel if numeric, if a string it should be a valid css
#'     measure.
#'     - If the list has a value named `freeze_first_column` set to `TRUE`,
#'     the first column is set as a *sticky* column.
#'     - If the list has a value named `add_css` it will be used as extra
#'     css to add, .i.e: `border:1px solid red;`.
#' - 'extra_class': extra classes to add in the table tag
#' @param opts_word Word options as a list. Supported elements are:
#' - 'split':  Word option 'Allow row to break across pages' can be
#' activated when TRUE.
#' - 'repeat_headers': the header rows are repeated at the top of each
#' page, in Word and RTF, when TRUE ('Word' option 'Repeat as header row').
#' Default is TRUE.
#' - 'page_break_before': the table starts a new page, in Word and RTF,
#' when TRUE ('Word' paragraph option 'Page break before' on its first
#' row, or on its caption when the caption is above the table).
#' [body_add_flextable()] and [rtf_add()] add before the table an empty
#' hidden paragraph that takes no room, so that a table that fills its
#' page leaves no blank page and two tables in a row are not joined. With
#' 'bookdown' and 'Quarto' captions, the page break stays on the table.
#' @param opts_pdf PDF options as a list. Supported elements are:
#' - 'tabcolsep': space between the text and the left/right border of its containing
#' cell.
#' - 'arraystretch': height of each row relative to its default
#' height, the default value is 1.5.
#' - 'padding_vertical': if TRUE, `padding.top` and `padding.bottom` are
#' applied with the "fixed" layout. The default value is FALSE for backward
#' compatibility (rows height only depends on 'arraystretch'). When
#' activated, `arraystretch = 1` is recommended.
#' - 'float': type of floating placement in the PDF document, one of:
#'     * 'none' (the default value), table is placed after the preceding
#' paragraph.
#'     * 'float', table can float to a place in the text where it fits best
#'     * 'wrap-r', wrap text around the table positioned to the right side of the text
#'     * 'wrap-l', wrap text around the table positioned to the left side of the text
#'     * 'wrap-i', wrap text around the table positioned inside edge-near the binding
#'     * 'wrap-o', wrap text around the table positioned outside edge-far from the binding
#'
#'   Only 'none' lets a table break across pages. A floating or wrapped
#'   table must fit on one page: LaTeX can not break a float, and the rows
#'   that do not fit are lost (the log only says "Float too large for
#'   page"). Keep 'none' for a table that can be longer than a page.
#' - 'fonts_ignore': if TRUE, the fonts of the table are not written, and
#' pdf-engine 'pdflatex' can be used instead of 'xelatex' or 'lualatex'
#' without a warning. If pdflatex is used, fonts are ignored because they
#' are not supported by pdflatex, whereas with the xelatex and lualatex
#' engines they are. Default is the value of
#' `set_flextable_defaults(fonts_ignore = )`.
#' - 'caption_repeat': a boolean that indicates if the caption should be
#' repeated along pages. Its default value is `TRUE`.
#' - 'footer_repeat': a boolean that indicates if the footer should be
#' repeated along pages. Its default value is `FALSE`.
#' - 'default_line_color': default line color, restored globally after
#' the flextable is produced.
#' @param word_title alternative text for Word table (used as title of the table)
#' @param word_description alternative text for Word table (used as description of the table)
#' @examples
#' library(flextable)
#' ft_1 <- flextable(head(cars))
#' ft_1 <- autofit(ft_1)
#' ft_2 <- set_table_properties(ft_1, width = .5, layout = "autofit")
#' ft_2
#' ft_3 <- set_table_properties(ft_1, width = 1, layout = "autofit")
#'
#' # add scroll for HTML ----
#' set.seed(2)
#' dat <- lapply(1:14, function(x) rnorm(n = 20))
#' dat <- setNames(dat, paste0("colname", 1:14))
#' dat <- as.data.frame(dat)
#'
#' ft_4 <- flextable(dat)
#' ft_4 <- colformat_double(ft_4)
#' ft_4 <- bg(ft_4, j = 1, bg = "#DDDDDD", part = "all")
#' ft_4 <- bg(ft_4, i = 1, bg = "#DDDDDD", part = "header")
#' ft_4 <- autofit(ft_4)
#' ft_4 <- set_table_properties(
#'   x = ft_4,
#'   opts_html = list(
#'     scroll = list(
#'       height = "500px",
#'       freeze_first_column = TRUE
#'     )
#'   )
#' )
#' ft_4
#' @seealso [flextable()], [as_flextable()], [autofit()],
#' [knit_print.flextable()]
#' @family functions for flextable size management
set_table_properties <- function(
  x,
  layout = "fixed",
  width = 0,
  align = NULL,
  opts_html = list(),
  opts_word = list(),
  opts_pdf = list(),
  word_title = NULL,
  word_description = NULL
) {
  check_prop_choice(layout, "layout", c("fixed", "autofit"))
  check_prop_number(width, "width", "a number from 0 to 1", max = 1)
  if (!is.null(align)) {
    check_prop_choice(align, "align", c("left", "center", "right"))
  }
  check_prop_string(word_title, "word_title")
  check_prop_string(word_description, "word_description")
  check_prop_list(opts_html, "opts_html", opts_ft_html)
  check_prop_list(opts_word, "opts_word", opts_ft_word)
  check_prop_list(opts_pdf, "opts_pdf", opts_ft_pdf)

  x$properties <- list(
    layout = layout,
    width = width,
    align = if (is.null(align)) get_flextable_defaults()$table_align else align,
    opts_html = do.call(opts_ft_html, opts_html),
    opts_word = do.call(opts_ft_word, opts_word),
    opts_pdf = do.call(opts_ft_pdf, opts_pdf),
    word_title = word_title,
    word_description = word_description
  )
  x
}

opts_ft_html <- function(
  extra_css = get_flextable_defaults()$extra_css,
  scroll = get_flextable_defaults()$scroll,
  extra_class = NULL
) {
  check_prop_string(extra_css, "extra_css", null_ok = FALSE)
  if (!is.null(scroll)) {
    if (!is.list(scroll)) {
      stop_prop("scroll", "NULL or a list", scroll)
    }
    check_prop_list(
      scroll,
      "scroll",
      allowed = c("height", "freeze_first_column", "add_css")
    )
    if (!is.null(scroll$height) && !is.character(scroll$height)) {
      check_prop_number(scroll$height, "scroll$height", "a number of pixels or a CSS length")
    }
    if (!is.null(scroll$freeze_first_column)) {
      check_prop_flag(scroll$freeze_first_column, "scroll$freeze_first_column")
    }
    check_prop_string(scroll$add_css, "scroll$add_css")
  }
  if (!is.null(extra_class) &&
    (!is.character(extra_class) || anyNA(extra_class))) {
    stop_prop("extra_class", "NULL or a character vector", extra_class)
  }

  z <- list(extra_css = extra_css, scroll = scroll, extra_class = extra_class)
  class(z) <- "opts_ft_html"
  z
}

opts_ft_word <- function(
  split = get_flextable_defaults()$split,
  keep_with_next = NULL,
  repeat_headers = TRUE,
  page_break_before = FALSE
) {
  check_prop_flag(split, "split")
  if (!is.null(keep_with_next)) {
    rlang::warn(
      "`keep_with_next` in `opts_word` has no effect and is ignored.",
      class = "flextable_ignored",
      body = c(
        "i" = "Use `paginate()` or `keep_with_next()` to keep rows together."
      )
    )
  }
  check_prop_flag(repeat_headers, "repeat_headers")
  check_prop_flag(page_break_before, "page_break_before")

  z <- list(
    split = split,
    repeat_headers = repeat_headers,
    page_break_before = page_break_before
  )
  class(z) <- "opts_ft_word"
  z
}

opts_ft_pdf <- function(
  tabcolsep = get_flextable_defaults()$tabcolsep,
  arraystretch = get_flextable_defaults()$arraystretch,
  padding_vertical = get_flextable_defaults()$padding_vertical,
  float = get_flextable_defaults()$float,
  fonts_ignore = get_flextable_defaults()$fonts_ignore,
  caption_repeat = TRUE,
  footer_repeat = FALSE,
  default_line_color = "black"
) {
  check_prop_flag(fonts_ignore, "fonts_ignore")
  check_prop_number(tabcolsep, "tabcolsep", "a number of points, 0 or more")
  check_prop_number(arraystretch, "arraystretch", "a number, 0 or more")
  check_prop_flag(padding_vertical, "padding_vertical")
  check_prop_choice(
    float,
    "float",
    c("none", "float", "wrap-r", "wrap-l", "wrap-i", "wrap-o")
  )
  check_prop_flag(caption_repeat, "caption_repeat")
  check_prop_flag(footer_repeat, "footer_repeat")
  check_prop_colour(default_line_color, "default_line_color")

  z <- list(
    tabcolsep = tabcolsep,
    arraystretch = arraystretch,
    padding_vertical = padding_vertical,
    float = float,
    default_line_color = default_line_color,
    caption_repeat = caption_repeat,
    footer_repeat = footer_repeat,
    fonts_ignore = fonts_ignore
  )
  class(z) <- "opts_ft_pdf"
  z
}


# Checks of set_table_properties() and of its `opts_*` lists: a wrong value
# stops here, with its name, rather than later in a writer.
prop_value_str <- function(value) {
  if (is.null(value)) {
    return("NULL")
  }
  if (is.character(value) && length(value) == 1 && !is.na(value)) {
    return(paste0("\"", value, "\""))
  }
  paste(deparse(value, width.cutoff = 60L), collapse = " ")
}

stop_prop <- function(name, expected, value) {
  stop(
    sprintf("`%s` must be %s, not %s.", name, expected, prop_value_str(value)),
    call. = FALSE
  )
}

check_prop_flag <- function(value, name) {
  if (!is.logical(value) || length(value) != 1 || is.na(value)) {
    stop_prop(name, "TRUE or FALSE", value)
  }
  invisible(TRUE)
}

check_prop_number <- function(value, name, expected, max = Inf) {
  if (!is.numeric(value) || length(value) != 1 || is.na(value) ||
    value < 0 || value > max) {
    stop_prop(name, expected, value)
  }
  invisible(TRUE)
}

check_prop_choice <- function(value, name, choices) {
  if (!is.character(value) || length(value) != 1 || !value %in% choices) {
    stop_prop(
      name,
      paste0("one of ", paste0("\"", choices, "\"", collapse = ", ")),
      value
    )
  }
  invisible(TRUE)
}

check_prop_string <- function(value, name, null_ok = TRUE) {
  if (is.null(value) && null_ok) {
    return(invisible(TRUE))
  }
  if (!is.character(value) || length(value) != 1 || is.na(value)) {
    stop_prop(name, "a single string", value)
  }
  invisible(TRUE)
}

check_prop_colour <- function(value, name) {
  ok <- is.character(value) && length(value) == 1 && !is.na(value) &&
    !inherits(try(col2rgb(value), silent = TRUE), "try-error")
  if (!ok) {
    stop_prop(name, "a colour", value)
  }
  invisible(TRUE)
}

check_prop_list <- function(value, name, fun = NULL, allowed = names(formals(fun))) {
  if (!is.list(value)) {
    stop_prop(name, "a list", value)
  }
  unknown <- setdiff(names(value), allowed)
  if (length(unknown) > 0 || (length(value) > 0 && is.null(names(value)))) {
    what <- if (length(unknown) > 0) unknown[1] else "an unnamed element"
    stop(
      sprintf(
        "%s is not an element of `%s`, which takes: %s.",
        if (length(unknown) > 0) paste0("`", what, "`") else what,
        name,
        paste(allowed, collapse = ", ")
      ),
      call. = FALSE
    )
  }
  invisible(TRUE)
}
