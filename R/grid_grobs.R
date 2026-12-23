# flextable grob ----------------------------------------------------------

#' @export
#' @title Render a flextable as a graphic object
#' @description
#' `gen_grob()` converts a flextable into a Grid Graphics
#' object (`grob`) that can be drawn on any R graphic device.
#' This is the function behind [save_as_image()] and the
#' patchwork integration ([wrap_flextable()]).
#'
#' Typical uses:
#' * embed a flextable in a `ggplot2` plot (via
#'   [wrap_flextable()] or cowplot)
#' * export a flextable as a PNG or SVG image (via
#'   [save_as_image()])
#'
#' Text wrapping and scaling are supported. The `fit`
#' argument controls how the table adapts to the available
#' space (fixed size, auto-fit width, or fill the device).
#'
#' Not recommended for very large tables because the
#' grid calculations can be slow.
#'
#' Equations ([as_equation()]) are drawn with 'equatags' (>= 0.4.0) and
#' R >= 4.3; hyperlinks ([officer::hyperlink_ftext()]) are drawn as text.
#'
#' Text is measured with the kerning stored in the font files and with
#' fractional character widths. Use a 'ragg', 'svglite' or 'ggiraph'
#' device for correct rendering, they draw text the same way. Other
#' devices can draw text wider or narrower than measured: the default
#' `png()` device of macOS (Quartz) does not kern, and Cairo devices such
#' as `cairo_pdf()` round the width of each character,
#' so that the gap grows with the length of the text.
#' @inheritSection save_as_image caption
#' @section size:
#'
#' The size of the flextable can be known by using the method
#' \link[=dim.flextableGrob]{dim} on the grob.
#'
#' @template params_x
#'
#' @param fit Determines the fitting/scaling of the grob on its parent viewport.
#' One of `auto`, `width`, `fixed`, `TRUE`, `FALSE`:
#' \itemize{
#'   \item `auto` or `TRUE` (default): The grob is resized to fit in the parent viewport.
#'   The table row heights and column widths are resized proportionally.
#'   \item `width`: The grob is resized horizontally to fit the width
#'   of the parent viewport. The column widths are resized proportionally.
#'   The row heights are unaffected and the table height may be smaller or larger
#'   than the height of the parent viewport.
#'   \item `fixed` or `FALSE`: The grob will have fixed dimensions,
#'   as determined by the column widths and the row heights.
#' }
#'
#' @param scaling Determines the scaling of the table contents.
#' One of `min`, `full`, `fixed`, `TRUE`, `FALSE`:
#' \itemize{
#'   \item `min` or `TRUE` (default):
#'   When the parent viewport is smaller than the necessary,
#'   the various content sizes (text font size, line width and image dimensions)
#'   will decrease accordingly so that the content can still fit.
#'   When the parent viewport is larger than the necessary,
#'   the content sizes will remain the same, they will not increase.
#'   \item `full`: Same as `min`, except that the content sizes are scaled fully,
#'   they will increase or decrease, according to the size of the drawing surface.
#'   \item `fixed` or `FALSE`: The content sizes will not be scaled.
#' }
#'
#' @param wrapping Determines the soft wrapping (line breaking) method
#' for the table cell contents. One of `TRUE`, `FALSE`:
#' \itemize{
#'   \item `TRUE`: Text content may wrap into separate lines at normal word break points
#'   (such as a space or tab character between two words) or at newline characters
#'   anywhere in the text content. If a word does not fit in the available cell width,
#'   then the text content may wrap at any character.
#'   Non-text content (such as images) is also wrapped into new lines,
#'   according to the available cell width.
#'   \item `FALSE`: Text content may wrap only with a newline character.
#'   Non-text content is not wrapped.
#' }
#'
#' Superscript and subscript chunks do not wrap.
#' Newline and tab characters are removed from these chunk types.
#'
#' @param autowidths If `TRUE` (default) the column widths are adjusted
#' in order to fit the contents of the cells (taking into account the `wrapping` setting).
#'
#' @param just Justification of viewport layout,
#' same as `just` argument in [grid::grid.layout()].
#' When set to `NULL` (default), it is determined according to the `fit` argument.
#'
#' @param ... Reserved for extra arguments
#'
#' @return a grob (gTree) object made with package `grid`
#' @examples
#' \dontshow{
#' data.table::setDTthreads(1)
#' }
#' library(ragg)
#' library(gdtools)
#' register_liberationsans()
#'
#' set_flextable_defaults(font.family = "Liberation Sans")
#'
#' ft <- flextable(head(mtcars))
#' gr <- gen_grob(ft)
#' \dontshow{
#' cap <- ragg::agg_capture(width = 7, height = 4, units = "in", res = 150)
#' grDevices::dev.control("enable")
#' }
#' plot(gr)
#' \dontshow{
#' raster <- cap()
#' dev.off()
#' plot(as.raster(raster))
#' }
#' @family flextable_output_export
#' @importFrom grid gTree
gen_grob <- function(
  x,
  ...,
  fit = c("auto", "width", "fixed"),
  scaling = c("min", "full", "fixed"),
  wrapping = TRUE,
  autowidths = TRUE,
  just = NULL
) {
  x <- flextable_global$defaults$post_process_all(x)
  x <- fix_border_issues(x)
  warn_layout_left_out(x, "a drawing", autofit = TRUE)
  chunk_data <- information_data_chunk(x, expand_special_chars = FALSE)
  warn_style_left_out(x, "a drawing", lost = c("script fonts", "paragraph border", "paragraph shading", "tab stops", "indentation", "cell margins"), chunk_data = chunk_data)

  dots <- list(...)
  debug <- isTRUE(dots$debug)
  if (identical(fit, TRUE)) {
    fit <- "auto"
  }
  if (identical(fit, FALSE)) {
    fit <- "fixed"
  }
  if (identical(scaling, TRUE)) {
    scaling <- "min"
  }
  if (identical(scaling, FALSE)) {
    scaling <- "fixed"
  }
  fit <- match.arg(fit)
  scaling <- match.arg(scaling)
  wrapping <- isTRUE(wrapping)
  autowidths <- isTRUE(autowidths)
  if (fit %in% "fixed") {
    scaling <- "fixed"
  }

  # generate grid data
  dat <- get_grid_data(x, autowidths, wrapping)
  dat <- grid_data_add_cell_info(dat, x)
  dat <- grid_data_add_par_info(dat, x)
  dat <- grid_data_add_chunk_info(dat, x, autowidths, wrapping, chunk_data)
  setorderv(dat, cols = c("row_index", "col_index"))

  # create grob
  gr <- make_flextable_grob(dat, fit, scaling, wrapping, debug = debug)

  # calculate real row heights/column widths
  dims <- dim(x)
  widths <- calc_grob_widths(gr, dat, dims)
  heights <- calc_grob_heights(gr, dat, dims)

  # set parameter list
  gr$ftpar <- list(
    fit = fit,
    scaling = scaling,
    wrapping = wrapping,
    just = just,
    dims = dims,
    widths = widths,
    heights = heights,
    debug = debug
  )

  # set data
  gr$ftdat <- dat[, c("row_index", "col_index", "rowspan", "colspan")]

  # done
  invisible(gr)
}

#' @importFrom grid viewport grid.layout gList vpStack
make_flextable_grob <- function(dat, fit, scaling, wrapping, debug = FALSE) {
  gTree(
    cl = "flextableGrob",
    children = do.call(
      gList,
      mapply(
        function(
          row_index,
          col_index,
          cell_vp,
          cell_width,
          cell_height,
          cell_params,
          background,
          borders,
          contents_vp,
          chunk_data,
          chunk_part_data
        ) {
          # single cell grob
          gTree(
            children = gList(
              # background
              make_background_grob(background),
              # borders
              make_borders_grob(borders),
              # debug contents rect
              if (debug) {
                rectGrob(
                  gp = gpar(col = "red", fill = "yellow", alpha = 0.15),
                  vp = viewport(
                    width = unit(1, "npc") - unit(cell_params$paddingx, "in"),
                    height = unit(1, "npc") - unit(cell_params$paddingy, "in")
                  )
                )
              },
              # contents
              make_contents_grob(
                row_index = row_index,
                col_index = col_index,
                chunk_data = chunk_data,
                chunk_part_data = chunk_part_data,
                vp = contents_vp,
                params = cell_params,
                width = cell_width,
                height = cell_height,
                fit = fit,
                scaling = scaling,
                wrapping = wrapping,
                debug = debug
              ),
              # debug text
              if (debug) {
                textGrob(
                  label = paste(row_index, col_index, sep = "_"),
                  x = cell_params$just[[1]],
                  y = cell_params$just[[2]],
                  gp = gpar(col = "red", fontsize = 8),
                  just = cell_params$justr,
                  rot = cell_params$angle
                )
              }
            ),
            vp = do.call(viewport, cell_vp),
            name = paste("cell", row_index, col_index, sep = "_")
          )
        },
        row_index = dat$row_index,
        col_index = dat$col_index,
        cell_vp = dat$cell_vp,
        cell_width = dat$cell_width,
        cell_height = dat$cell_height,
        cell_params = dat$cell_params,
        background = dat$background,
        borders = dat$borders,
        contents_vp = dat$contents_vp,
        chunk_data = dat$chunk_data,
        chunk_part_data = dat$chunk_part_data,
        SIMPLIFY = FALSE
      )
    )
  )
}

#' Calculate column widths for a flextableGrob
#' @param x The flextable grob
#' @param dat The grid_data
#' @param dims The flextable dimensions
#' @return A numeric vector with the widths
#' @noRd
calc_grob_widths <- function(x, dat, dims) {
  # get the minimum width of each column
  col_dat <- dat[,
    list(width = min(.SD$cell_width, na.rm = TRUE)),
    by = "col_index"
  ]
  # dims contain all columns, but some of them might have been merged
  # completely into others and they should get a 0 size.
  col_dat <- merge(
    data.table(col_index = seq_along(dims$widths)),
    col_dat,
    by = "col_index",
    all.x = TRUE
  )
  col_dat[is.na(col_dat$width), "width" := 0]
  col_dat$width
}

#' Calculate the row heights for a flextableGrob
#' @param x The flextable grob
#' @param dat The grid_data
#' @param dims The flextable dimensions
#' @return A numeric vector with the heights
#' @noRd
#' @importFrom grid is.grob
calc_grob_heights <- function(x, dat, dims) {
  # get height info from the grob contents
  content_heights <- mapply(
    function(row_index, col_index, colspan) {
      cell_name <- paste("cell", row_index, col_index, sep = "_")
      gr <- x$children[[cell_name]]$children[["contents"]]
      if (is.grob(gr)) {
        list(
          row_index = gr$ftpar$row_index,
          col_index = gr$ftpar$col_index,
          colspan = colspan,
          height = gr$ftpar$height
        )
      }
    },
    dat$row_index,
    dat$col_index,
    dat$colspan,
    SIMPLIFY = FALSE
  )
  height_dat <- rbindlist(content_heights)
  # keep only the rows with minimum colspan
  height_dat <- merge(
    height_dat,
    dat[, list(colspan = min(.SD$colspan)), by = c("row_index")],
    by = c("row_index", "colspan")
  )
  # get the maximum height of each row
  height_dat <- height_dat[,
    list(height = max(.SD$height, na.rm = TRUE)),
    by = "row_index"
  ]
  # dims contain all rows, but some of them might have been merged
  # completely into others and they should get a 0 size.
  row_dat <- merge(
    data.table(row_index = seq_along(dims$heights)),
    height_dat,
    by = "row_index",
    all.x = TRUE
  )
  row_dat[is.na(row_dat$height), "height" := 0]
  row_dat$height
}

#' @importFrom grid makeContext unit convertWidth convertHeight
#' @export
makeContext.flextableGrob <- function(x) {
  params <- x$ftpar
  dat <- x$ftdat
  cex <- 1
  lex <- 1

  # dimensions of the table
  widths <- params$widths
  table_width <- sum(widths)
  heights <- params$heights
  table_height <- sum(heights)

  if (params$fit %in% c("auto", "width")) {
    # dimensions of drawing area
    norm_width <- convertWidth(unit(1, "npc"), unitTo = "in", valueOnly = TRUE)
    norm_height <- convertHeight(
      unit(1, "npc"),
      unitTo = "in",
      valueOnly = TRUE
    )
    # calculate table scale factor
    norm_surface <- norm_width * norm_height
    table_surface <- table_width * table_height
    surface_factor <- sqrt(norm_surface / table_surface)
    width_factor <- norm_width / table_width
    height_factor <- norm_height / table_height

    # set cex/lex as the smallest of the three
    scale_factor <- min(surface_factor, width_factor, height_factor)
    if (
      params$scaling %in%
        "full" ||
        (params$scaling %in% "min" && scale_factor < 1)
    ) {
      lex <- cex <- scale_factor
    }

    # rearrange the contents with new parameters
    cell_names <- paste("cell", dat$row_index, dat$col_index, sep = "_")
    for (cell_name in cell_names) {
      gr <- x$children[[cell_name]]$children[["contents"]]
      if (is.grob(gr)) {
        x$children[[cell_name]]$children[["contents"]] <- arrange_contents_grob(
          gr,
          width_factor = width_factor,
          height_factor = height_factor,
          cex = cex
        )
      }
    }

    # recalculate the heights
    heights <- calc_grob_heights(x, dat, params$dims)
    table_height <- sum(heights)

    # flex_body: redistribute body row heights to fill the panel
    if (isTRUE(params$flex_body)) {
      n_h <- params$n_header_rows
      n_b <- params$n_body_rows
      n_f <- params$n_footer_rows
      header_h <- if (n_h > 0) sum(heights[seq_len(n_h)]) else 0
      footer_h <- if (n_f > 0) {
        sum(heights[seq.int(n_h + n_b + 1L, length(heights))])
      } else {
        0
      }
      body_h <- norm_height - header_h - footer_h
      if (body_h > 0 && n_b > 0) {
        heights[seq.int(n_h + 1L, n_h + n_b)] <- body_h / n_b
        table_height <- sum(heights)
      }
    }

    # flex_cols: redistribute data column widths to fill the panel
    if (isTRUE(params$flex_cols)) {
      n_rh <- params$n_row_header_cols
      n_dc <- params$n_data_cols
      rh_w <- if (n_rh > 0) sum(widths[seq_len(n_rh)]) else 0
      data_w <- norm_width - rh_w
      if (data_w > 0 && n_dc > 0) {
        widths[seq.int(n_rh + 1L, n_rh + n_dc)] <- data_w / n_dc
        table_width <- sum(widths)
      }
    }
  }

  # create viewport
  layout_just <- params$just
  if (params$fit %in% "auto") {
    # convert to relative widths/heights
    layout_widths <- unit(widths / table_width, "npc")
    layout_heights <- unit(heights / table_height, "npc")
    if (is.null(layout_just)) layout_just <- c(0.5, 0.5)
  } else if (params$fit %in% "width") {
    layout_widths <- unit(widths / table_width, "npc")
    layout_heights <- unit(heights, "in")
    if (is.null(layout_just)) layout_just <- c(0.5, 1)
  } else {
    layout_widths <- unit(widths, "in")
    layout_heights <- unit(heights, "in")
    if (is.null(layout_just)) layout_just <- c(0, 1)
  }
  layout_vp <- viewport(
    gp = gpar(
      cex = cex,
      lex = lex
    ),
    layout = grid.layout(
      nrow = length(heights),
      ncol = length(widths),
      widths = layout_widths,
      heights = layout_heights,
      just = layout_just
    )
  )
  if (is.null(x$vp)) {
    x$vp <- layout_vp
  } else {
    x$vp <- vpStack(x$vp, layout_vp)
  }

  # done
  x
}

#' plot a flextable grob
#'
#' @param x a flextableGrob object
#' @param ... additional arguments passed to other functions
#' @importFrom grid grid.newpage grid.draw pushViewport popViewport
#' @export
plot.flextableGrob <- function(x, ...) {
  grid.newpage()
  # leave a 5pt margin around the plot
  pushViewport(viewport(
    width = unit(1, "npc") - unit(10, "pt"),
    height = unit(1, "npc") - unit(10, "pt")
  ))
  grid.draw(x)
  popViewport()
  invisible(x)
}

#' @title Get optimal width and height of a flextable grob
#' @description returns the optimal width and height for the grob,
#' according to the grob generation parameters.
#' @param x a flextableGrob object
#' @return a named list with two elements, `width` and `height`.
#' Values are expressed in inches.
#' @examples
#' ftab <- flextable(head(iris))
#' gr <- gen_grob(ftab)
#' dim(gr)
#' @export
dim.flextableGrob <- function(x) {
  list(
    width = sum(x$ftpar$widths, na.rm = TRUE),
    height = sum(x$ftpar$heights, na.rm = TRUE)
  )
}

# contents grob -----------------------------------------------------------

#' @importFrom data.table is.data.table
make_contents_grob <- function(
  row_index,
  col_index,
  chunk_data,
  chunk_part_data,
  vp,
  params,
  ...
) {
  if (
    !is.data.table(chunk_data) ||
      !nrow(chunk_data) ||
      !is.data.table(chunk_part_data) ||
      !nrow(chunk_part_data)
  ) {
    return(NULL)
  }

  dots <- list(...)
  params <- c(
    list(
      row_index = row_index,
      col_index = col_index
    ),
    params,
    dots
  )

  # create contents grob
  gr <- gTree(
    vp = do.call(viewport, vp),
    name = "contents"
  )

  # create chunk grobs
  gr$ftgrobs <- lapply(seq_len(nrow(chunk_data)), function(i) {
    make_chunk_grob(i, as.list(chunk_data[i]), params)
  })

  # set data
  gr$ftdat <- chunk_part_data

  # set parameters
  gr$ftpar <- params

  # arrange grob to get the real height
  # if the fit is fixed, make the changes permanent
  gr <- arrange_contents_grob(gr, do_update_grob = params$fit %in% "fixed")

  # done
  gr
}

#' @importFrom grid setChildren
arrange_contents_grob <- function(
  x,
  width_factor = 1,
  height_factor = 1,
  cex = 1,
  do_update_grob = TRUE
) {
  params <- x$ftpar
  dat <- x$ftdat

  # first-line/hanging indents: honored for horizontal, left-justified
  # content only. The contents viewport is already placed at the
  # first-line position (see grid_data_add_par_info), so the first line
  # uses the full width and continuation lines are indented by `hanging`
  # (`first_line` is the reverse: only the first line is indented).
  hanging_in <- params$hanging
  if (is.null(hanging_in) || is.na(hanging_in)) {
    hanging_in <- 0
  }
  first_line_in <- params$first_line
  if (is.null(first_line_in) || is.na(first_line_in)) {
    first_line_in <- 0
  }
  if (params$angle != 0 || !isTRUE(params$just[[1]] == 0)) {
    hanging_in <- 0
    first_line_in <- 0
  }

  if (nrow(dat) > 1) {
    # calculate real max width for the contents
    if (params$angle == 0) {
      max_width <- (params$width - params$paddingx) * width_factor
    } else {
      max_width <- (max(
        params$height,
        params$min_height,
        params$max_height,
        na.rm = TRUE
      ) -
        params$paddingy) *
        height_factor
    }
    indented_width <- max_width - max(hanging_in, first_line_in)

    child_count <- .chunk_index <- width <- NULL
    if (params$wrapping) {
      filtered <- c(
        unlist(dat[
          child_count > 0 & width * cex <= indented_width,
          "children_index"
        ]),
        unlist(dat[
          child_count > 0 & width * cex > indented_width,
          ".chunk_index"
        ])
      )
      dat <- dat[!.chunk_index %in% filtered, , drop = FALSE]
    }
    n <- nrow(dat)
    if (n > 1) {
      # lines are given by layout_lines(), columns group the pieces of a chunk
      row_index <- layout_lines(
        width = dat$width * cex,
        newline = dat$is_newline,
        space = dat$is_whitespace,
        max_width = if (params$wrapping) max_width else Inf,
        first_line = first_line_in,
        hanging = hanging_in,
        # the characters left here belong to a word wider than the line
        break_before = dat$first_char
      )
      col_index <- layout_columns(row_index, dat$chunk_index)
      dat$row_index <- row_index
      dat$col_index <- col_index
      dat <- dat[row_index > 0, ]
    }
  }

  make_row_grob <- function(row_index, grobs, layout) {
    # the grobs of a line are aligned on its baseline (see make_col_grob())

    if (params$debug) {
      grobs <- c(
        grobs,
        list(
          rectGrob(
            gp = gpar(lwd = 0.5, col = "red", fill = NA)
          )
        )
      )
    }

    gTree(
      children = do.call(gList, grobs),
      vp = viewport(
        layout.pos.row = row_index,
        layout.pos.col = 1,
        layout = layout
      ),
      name = paste("chunk_row", row_index, sep = "_")
    )
  }

  make_col_grob <- function(
    col_index,
    chunk_index,
    txt_data,
    from_.chunk_index,
    to_.chunk_index,
    width,
    height,
    baseline
  ) {
    gr <- x$ftgrobs[[chunk_index]]
    params <- gr$ftpar
    if (inherits(gr, "text") && params$txt_data != txt_data) {
      gr$label <- calc_grid_label(
        x = txt_data,
        valign = params$valign,
        is_underlined = params$is_underlined,
        is_bold = params$is_bold,
        is_italic = params$is_italic
      )
      gr$name <- paste(
        gr$name,
        "seq",
        from_.chunk_index,
        "to",
        to_.chunk_index,
        sep = "_"
      )
    }
    gr$vp <- viewport(
      layout.pos.row = 1,
      layout.pos.col = col_index
    )
    # chunks are placed on the baseline of their line, at `baseline` (the
    # part of the line below its baseline) from the bottom of the line, as
    # Word does: the part above the baseline is the ascent of the font
    baseline_y <- unit(baseline * cex, "in")
    if (inherits(gr, "text")) {
      gr$vjust <- 0
      # superscripts and subscripts: baseline shifted up or down
      gr$y <- baseline_y + unit((params$shift %||% 0) * cex, "in")
      text_baseline <- gr$y
      if (is.expression(gr$label)) {
        # expressions (underlined text) are justified on the bottom of their
        # box: their baseline is above it
        gr$y <- gr$y - grobDescent(gr)
      }
      if (isTRUE(params$is_strike)) {
        gr <- strike_text_grob(gr, text_baseline)
      }
    } else if (inherits(gr, "flextableEquationChunk")) {
      gr$cex <- cex
      gr$y <- baseline_y
    } else if (inherits(gr, "flextableRasterChunk")) {
      # images stand on the baseline
      gr$vp <- vpStack(
        gr$vp,
        viewport(
          y = baseline_y,
          width = unit(width * cex, "in"),
          height = unit(height * cex, "in"),
          just = c("centre", "bottom")
        )
      )
    }
    gr
  }

  if (nrow(dat) > 1) {
    # group data by row, column and chunk
    col_dat <- dat[,
      list(
        from = min(.SD$.chunk_index),
        to = max(.SD$.chunk_index),
        txt_data = paste0(.SD$txt_data, collapse = ""),
        width = sum(.SD$width),
        height = max(.SD$ascent) + max(.SD$descent),
        descent = max(.SD$descent)
      ),
      by = c("row_index", "col_index", "chunk_index")
    ]
    # baseline of each line: its largest descent
    col_dat[, "baseline" := max(.SD$descent), by = "row_index"]

    # per-line indent, materialized as an extra leading layout column
    # (first line for `first_line`, continuation lines for `hanging`)
    col_dat[,
      "row_indent" := fifelse(
        .SD$row_index == 1L,
        first_line_in,
        hanging_in
      )
    ]
    col_dat[, "col_index" := .SD$col_index + (.SD$row_indent > 0)]

    if (do_update_grob) {
      # create grobs for columns
      # grobs are kept out of the tables: they may hold large rasters
      col_grobs <- mapply(
        make_col_grob,
        col_dat$col_index,
        col_dat$chunk_index,
        col_dat$txt_data,
        col_dat$from,
        col_dat$to,
        col_dat$width,
        col_dat$height,
        col_dat$baseline,
        SIMPLIFY = FALSE
      )
    }

    # group data by row
    row_dat <- col_dat[,
      {
        row_indent <- first(.SD$row_indent)
        list(
          layout = list(grid.layout(
            nrow = 1,
            ncol = nrow(.SD) + (row_indent > 0),
            widths = unit(
              c(if (row_indent > 0) row_indent, .SD$width * cex),
              "in"
            ),
            # heights = unit(max(.SD$height * cex), "in"),
            just = params$justr
          )),
          width = row_indent + sum(.SD$width * cex),
          height = max(.SD$height * cex)
        )
      },
      by = "row_index"
    ]

    if (do_update_grob) {
      # create grobs for rows
      row_grobs <- split(col_grobs, col_dat$row_index)
      row_grobs <- mapply(
        make_row_grob,
        row_dat$row_index,
        row_grobs[as.character(row_dat$row_index)],
        row_dat$layout,
        SIMPLIFY = FALSE
      )
      children <- do.call(gList, unname(row_grobs))
    }
    widths <- row_dat$width
    heights <- row_dat$height
  } else {
    if (do_update_grob) {
      children <- gList(make_col_grob(
        1L,
        dat$chunk_index,
        dat$txt_data,
        dat$.chunk_index,
        dat$.chunk_index,
        dat$width,
        dat$height,
        dat$descent
      ))
    }
    widths <- dat$width * cex
    heights <- dat$height * cex
  }

  if (do_update_grob) {
    # set viewport layout
    x$vp$layout <- grid.layout(
      nrow = length(children),
      ncol = 1,
      heights = unit(heights, "in"),
      widths = unit(max(widths), "in"),
      just = params$justr
    )
  }

  # calculate real height of the contents
  if (params$angle == 0) {
    height <- sum(heights) + params$paddingy
  } else {
    height <- max(widths) + params$paddingy
  }
  height <- min(
    max(height, params$min_height, na.rm = TRUE),
    params$max_height,
    na.rm = TRUE
  )

  # set the height info
  x$ftpar$height <- height

  if (do_update_grob) {
    # set the children and return the updated grob
    setChildren(x, children)
  } else {
    # just return the grob
    x
  }
}

# misc grobs --------------------------------------------------------------

# plotmath has no strike through: a segment is drawn over the text, across
# its width, at about half the height of the lower case letters. The text
# and its segment share the viewport of the text, so that they move
# together when a line is rearranged.
#' @importFrom grid segmentsGrob gTree gList grobWidth
strike_text_grob <- function(gr, baseline) {
  vp <- gr$vp
  gr$vp <- NULL
  fontsize <- gr$gp$fontsize %||% 11
  half_width <- 0.5 * grobWidth(gr)
  # in "char" units, the offset follows the font size and any scaling
  y <- baseline + unit(0.28, "char")
  segment <- segmentsGrob(
    x0 = unit(0.5, "npc") - half_width,
    x1 = unit(0.5, "npc") + half_width,
    y0 = y,
    y1 = y,
    gp = gpar(
      col = gr$gp$col,
      fontsize = fontsize,
      lwd = 0.06 * fontsize * 96 / 72,
      lineend = "butt"
    )
  )
  gTree(children = gList(gr, segment), vp = vp, name = gr$name)
}

#' @importFrom grid textGrob rasterGrob
make_chunk_grob <- function(chunk_index, dat, params) {
  if (dat$is_text) {
    gr <- textGrob(
      label = calc_grid_label(
        x = paste(dat$txt_data[[1]], collapse = ""),
        valign = dat$valign,
        is_underlined = dat$is_underlined,
        is_bold = dat$is_bold,
        is_italic = dat$is_italic
      ),
      gp = dat$gp[[1]]
    )
    # store info for label
    gr$ftpar <- list(
      txt_data = dat$txt_data[[1]],
      valign = dat$valign,
      # shift of the baseline of superscripts and subscripts, in inches,
      # from the font size of the text around them
      shift = if (dat$valign %in% names(script_shift)) {
        unname(script_shift[dat$valign]) * dat$gp[[1]]$fontsize / script_size / 72
      } else {
        0
      },
      is_underlined = dat$is_underlined,
      is_strike = isTRUE(dat$is_strike),
      is_bold = dat$is_bold,
      is_italic = dat$is_italic
    )
  } else if (isTRUE(dat$is_equation) && can_draw_equations()) {
    gr <- equation_chunk_grob(
      eq = dat$eq_data,
      display = isTRUE(dat$eq_display),
      size = dat$gp[[1]]$fontsize,
      colour = dat$gp[[1]]$col
    )
  } else if (dat$is_raster) {
    image <- calc_grid_image(
      dat$img_data[[1]],
      width = dat$width,
      height = dat$height
    )
    if (inherits(image, "flextableRasterChunk")) {
      gr <- rasterGrob(
        image = image,
        width = unit(1, "npc"),
        height = unit(1, "npc"),
        gp = dat$gp[[1]]
      )
      class(gr) <- c("flextableRasterChunk", class(gr))
    } else {
      gr <- rasterGrob(
        image = image,
        gp = dat$gp[[1]]
      )
    }
  } else {
    gr <- rasterGrob(
      image = blank_raster_image,
      width = unit(1, "npc"),
      height = unit(1, "npc"),
      gp = dat$gp[[1]]
    )
  }
  if (!dat$shading_color %in% "transparent" || params$debug) {
    class(gr) <- c("flextableHighlightedGrob", class(gr))
    gr$highlight_gp <- gpar(
      lwd = 0.5,
      fill = dat$shading_color,
      col = ifelse(params$debug, "black", dat$shading_color)
    )
  }
  gr$name <- paste("chunk", chunk_index, sep = "_")
  gr
}

#' @importFrom grid rectGrob
make_background_grob <- function(args) {
  if (length(args) > 0) {
    args$name <- "background"
    do.call(rectGrob, args)
  }
}

#' @importFrom grid segmentsGrob
make_segment_grob <- function(args) {
  if (length(args) > 0) {
    do.call(segmentsGrob, args)
  }
}

make_borders_grob <- function(args) {
  if (length(args) > 0) {
    segments <- lapply(args, make_segment_grob)
    if (length(segments) > 0) {
      gTree(
        children = do.call(gList, segments),
        name = "borders"
      )
    }
  }
}

#' @importFrom grid drawDetails grid.rect grobWidth grobHeight grobDescent
#' @export
drawDetails.flextableHighlightedGrob <- function(x, recording) {
  if (!is.null(x$highlight_gp)) {
    # draw a rect around the grob, taking into account the descent
    # as grobHeight does not include it
    descent <- grobDescent(x)
    if (inherits(x, "text") && is.expression(x$label)) {
      yadd <- descent
      yoffset <- unit(0, "npc")
    } else {
      yadd <- descent * 2
      yoffset <- descent / 2
    }
    grid.rect(
      x = x$x,
      y = x$y - yoffset,
      just = x$just,
      width = grobWidth(x),
      height = grobHeight(x) + yadd,
      gp = x$highlight_gp
    )
  }
  NextMethod()
}

# equations ---------------------------------------------------------------

# Equations are drawn with equatags::equation_grob() (glyphs of the math
# font, R >= 4.3).
can_draw_equations <- function() {
  getRversion() >= "4.3.0" &&
    has_equation_size() &&
    "equation_grob" %in% getNamespaceExports("equatags")
}

# A chunk drawing an equation, placed on the baseline of its line: `y` is set
# by arrange_contents_grob(); the equation grob is only created when drawing.
#' @importFrom grid grob
equation_chunk_grob <- function(eq, size, colour, display = TRUE) {
  s <- equation_sizes(eq, size, display = display)
  grob(
    eq = eq,
    display = display,
    size = size,
    colour = if (is.null(colour) || is.na(colour)) "black" else colour,
    w = s$width,
    h = s$height,
    d = s$depth,
    cex = 1,
    x = unit(0.5, "npc"),
    y = unit(0.5, "npc"),
    cl = "flextableEquationChunk"
  )
}

#' @export
#' @importFrom grid widthDetails
widthDetails.flextableEquationChunk <- function(x) {
  unit(x$w * x$cex, "in")
}

#' @export
#' @importFrom grid heightDetails
heightDetails.flextableEquationChunk <- function(x) {
  unit(x$h * x$cex, "in")
}

#' @export
#' @importFrom grid grid.draw
drawDetails.flextableEquationChunk <- function(x, recording) {
  h <- x$h * x$cex
  d <- x$d * x$cex
  if (h + d <= 0) {
    return(invisible())
  }
  # `y` is the baseline of the line (see arrange_contents_grob())
  grid.draw(equatags::equation_grob(
    x$eq,
    size = x$size * x$cex,
    display = x$display,
    x0 = x$x,
    y0 = x$y,
    hjust = 0.5,
    vjust = d / (h + d),
    colour = x$colour
  ))
}
