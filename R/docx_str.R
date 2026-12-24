# utils -----
#' @importFrom officer fp_tab fp_tabs fp_par_lite
ooxml_ppr <- function(paragraphs_properties, type = "wml") {
  data_ref_pars <- distinct_paragraphs_properties(paragraphs_properties)

  ## par style wml
  classnames <- data_ref_pars$classname
  fp_par_xml <- split_by_classname(data_ref_pars)
  fp_par_xml <- vapply(
    fp_par_xml,
    function(x) {
      zz <- as.list(x)
      zz$border.bottom <- fp_border(
        color = zz$border.color.bottom,
        width = zz$border.width.bottom,
        style = zz$border.style.bottom
      )
      zz$border.top <- fp_border(
        color = zz$border.color.top,
        width = zz$border.width.top,
        style = zz$border.style.top
      )
      zz$border.right <- fp_border(
        color = zz$border.color.right,
        width = zz$border.width.right,
        style = zz$border.style.right
      )
      zz$border.left <- fp_border(
        color = zz$border.color.left,
        width = zz$border.width.left,
        style = zz$border.style.left
      )

      if (!is.na(zz$tabs) && !isFALSE(zz$tabs)) {
        fp_tabs_ <- strsplit(zz$tabs, "&")[[1]]
        fp_tabs_ <- lapply(strsplit(fp_tabs_, "_"), function(x) {
          fp_tab(pos = as.numeric(x[2]), style = x[1])
        })
        zz$tabs <- do.call(fp_tabs, fp_tabs_)
      } else {
        zz$tabs <- NULL
      }

      # delete names not in formals
      zz[grepl(
        pattern = "^(border\\.color|border\\.width|border\\.style)",
        names(zz)
      )] <- NULL

      zz <- do.call(fp_par_lite, zz)
      format(zz, type = type)
    },
    FUN.VALUE = "",
    USE.NAMES = FALSE
  )

  style_dat <- data.frame(
    fp_par_xml = fp_par_xml,
    classname = classnames,
    stringsAsFactors = FALSE
  )

  # organise everything
  setDT(paragraphs_properties)

  paragraphs_properties <- merge(
    paragraphs_properties,
    data_ref_pars,
    by = intersect(colnames(paragraphs_properties), colnames(data_ref_pars))
  )
  paragraphs_properties <- merge(
    paragraphs_properties,
    style_dat,
    by = "classname"
  )
  paragraphs_properties <- paragraphs_properties[,
    .SD,
    .SDcols = c(
      ".part",
      ".row_id",
      ".col_id",
      "fp_par_xml"
    )
  ]
  setDF(paragraphs_properties)
  paragraphs_properties
}

copy_border_bottom_to_next_border_top <- function(x, value) {
  first_partname <-
    if (nrow_part(value, "header")) {
      "header"
    } else if (nrow_part(value, "body")) {
      "body"
    } else {
      "footer"
    }

  if (nrow_part(value, "header")) {
    last_partname <- "header"
    max_n <- nrow_part(value, "header")
  }
  if (nrow_part(value, "body")) {
    last_partname <- "body"
    max_n <- nrow_part(value, "body")
  }
  if (nrow_part(value, "footer")) {
    last_partname <- "footer"
    max_n <- nrow_part(value, "footer")
  }

  x[
    !(x$.part %in% first_partname & x$.row_id %in% 1),
    c("border.width.top", "border.color.top", "border.style.top")
  ] <-
    x[
      !(x$.part %in% last_partname & x$.row_id %in% max_n),
      c("border.width.bottom", "border.color.bottom", "border.style.bottom")
    ]
  x
}
#' @importFrom data.table shift
wml_cells <- function(value, cell_data) {
  cell_heights <- fortify_height(value)
  cell_widths <- fortify_width(value)

  cell_data$width <- NULL # need to get rid of originals that are empty, should probably rm them
  cell_data$height <- NULL
  cell_data <- merge(cell_data, cell_widths, by = ".col_id")
  cell_data <- merge(cell_data, cell_heights, by = c(".part", ".row_id"))

  setDT(cell_data)
  setorderv(cell_data, cols = c(".part", ".row_id", ".col_id"))

  # fix for word horiz. borders, copying the bottom props to top props of the next cell
  cell_data <- copy_border_bottom_to_next_border_top(cell_data, value = value)

  data_ref_cells <- distinct_cells_properties(cell_data)

  ## cell style wml
  classnames <- data_ref_cells$classname
  fp_cell_wml <- split_by_classname(data_ref_cells)
  fp_cell_wml <- vapply(
    fp_cell_wml,
    function(x) {
      zz <- as.list(x)
      zz$border.bottom <- fp_border(
        color = zz$border.color.bottom,
        width = zz$border.width.bottom,
        style = zz$border.style.bottom
      )
      zz$border.top <- fp_border(
        color = zz$border.color.top,
        width = zz$border.width.top,
        style = zz$border.style.top
      )
      zz$border.right <- fp_border(
        color = zz$border.color.right,
        width = zz$border.width.right,
        style = zz$border.style.right
      )
      zz$border.left <- fp_border(
        color = zz$border.color.left,
        width = zz$border.width.left,
        style = zz$border.style.left
      )

      zz[c(
        "border.width.bottom",
        "border.width.top",
        "border.width.left",
        "border.width.right",
        "border.color.bottom",
        "border.color.top",
        "border.color.left",
        "border.color.right",
        "border.style.bottom",
        "border.style.top",
        "border.style.left",
        "border.style.right",
        "width",
        "height",
        "hrule"
      )] <- NULL
      zz <- do.call(fp_cell, zz)
      zz <- format(zz, type = "wml")
      zz
    },
    FUN.VALUE = "",
    USE.NAMES = FALSE
  )

  style_dat <- data.frame(
    fp_cell_wml = fp_cell_wml,
    classname = classnames,
    stringsAsFactors = FALSE
  )

  # organise everything
  cell_data <- merge(
    cell_data,
    data_ref_cells,
    by = intersect(colnames(cell_data), colnames(data_ref_cells))
  )
  cell_data <- merge(cell_data, style_dat, by = "classname")
  cell_data <- cell_data[,
    .SD,
    .SDcols = c(
      ".part",
      ".row_id",
      ".col_id",
      "fp_cell_wml"
    )
  ]
  setDF(cell_data)
  cell_data
}

default_fp_text_wml <- function(value) {
  default_chunks_properties <- information_data_default_chunk(value)
  unique_text_props <- distinct_text_properties(default_chunks_properties)
  rpr <- sapply(
    split_by_classname(unique_text_props),
    function(x) {
      z <- do.call(officer::fp_text_lite, x)
      format(z, type = "wml")
    }
  )

  unique_text_props$fp_txt_default <- unname(rpr[unique_text_props$classname])
  setDT(default_chunks_properties)

  by_cols <- c(
    "color",
    "font.size",
    "bold",
    "italic",
    "underlined",
    "strike",
    "font.family",
    "hansi.family",
    "eastasia.family",
    "cs.family",
    "vertical.align",
    "shading.color"
  )
  by_cols <- intersect(by_cols, colnames(default_chunks_properties))
  by_cols <- intersect(by_cols, colnames(unique_text_props))
  default_chunks_properties <- merge(
    default_chunks_properties,
    unique_text_props,
    by = by_cols
  )
  setDF(default_chunks_properties)
  default_chunks_properties <- default_chunks_properties[, c(
    ".part",
    ".row_id",
    ".col_id",
    "fp_txt_default"
  )]
  default_chunks_properties
}


wml_rows <- function(
  value,
  split = FALSE,
  repeat_headers = TRUE,
  page_break_before = FALSE,
  chunk_data = information_data_chunk(value)
) {
  # prepare cells formatting properties and add span information
  cell_attributes <- information_data_cell(value)
  span_data <- fortify_span(value)
  setDT(cell_attributes)
  cell_attributes <- merge(
    cell_attributes,
    span_data,
    by = c(".part", ".row_id", ".col_id")
  )
  setDF(cell_attributes)

  # prepare paragraphs formatting properties
  paragraphs_properties <- information_data_paragraph(value)
  warn_tabs_not_left(paragraphs_properties, "Word")

  # transform alignments for rotated text
  # and add them back to paragraphs_properties and cell_attributes
  new_pos <- ooxml_rotation_alignments(
    rotation = cell_attributes$text.direction,
    valign = cell_attributes$vertical.align,
    align = paragraphs_properties$text.align
  )
  paragraphs_properties$text.align <- new_pos$align
  cell_attributes$vertical.align <- new_pos$valign

  # get runs in wml format and get hyperlinks and images information
  run_data <- runs_as_wml(value, txt_data = chunk_data)

  # Equations alone in their paragraph are displayed by Word in display
  # style, aligned by the justification of their math paragraph (centered by
  # default) and without the indentation of the paragraph: they are wrapped
  # in a math paragraph with the alignment of the paragraph, and the left
  # and right paddings of the paragraph become margins of the cell.
  if (any(run_data$math_par)) {
    key <- function(d) paste(d$.part, d$.row_id, d$.col_id, sep = "\r")
    math_keys <- key(run_data)[run_data$math_par]
    par_math <- key(paragraphs_properties) %in% math_keys
    cell_pos <- match(key(paragraphs_properties)[par_math], key(cell_attributes))
    cell_attributes$margin.left[cell_pos] <-
      paragraphs_properties$padding.left[par_math]
    cell_attributes$margin.right[cell_pos] <-
      paragraphs_properties$padding.right[par_math]
    paragraphs_properties$padding.left[par_math] <- 0
    paragraphs_properties$padding.right[par_math] <- 0

    run_math <- which(run_data$math_par)
    align <- paragraphs_properties$text.align[
      match(key(run_data)[run_math], key(paragraphs_properties))
    ]
    jc <- c(left = "left", right = "right", center = "center", justify = "left")[
      align
    ]
    jc[is.na(jc)] <- "left"
    run_data$run_openxml[run_math] <- paste0(
      "<m:oMathPara xmlns:m=\"http://schemas.openxmlformats.org/officeDocument/2006/math\">",
      "<m:oMathParaPr><m:jc m:val=\"",
      jc,
      "\"/></m:oMathParaPr>",
      run_data$run_openxml[run_math],
      "</m:oMathPara>"
    )
  }
  run_data$math_par <- NULL

  cell_data <- wml_cells(value, cell_attributes)
  cell_heights <- fortify_height(value)
  cell_hrule <- fortify_hrule(value)

  setDT(cell_data)

  default_chunks_properties <- default_fp_text_wml(value)
  tab_data <- merge(
    cell_data,
    ooxml_ppr(paragraphs_properties),
    by = c(".part", ".row_id", ".col_id")
  )
  tab_data <- merge(
    tab_data,
    default_chunks_properties,
    by = c(".part", ".row_id", ".col_id")
  )
  tab_data[,
    c("fp_par_xml", "fp_txt_default") := list(
      paste0(
        substr(.SD$fp_par_xml, 1, nchar(.SD$fp_par_xml) - 8),
        .SD$fp_txt_default,
        "</w:pPr>"
      ),
      NULL
    )
  ]
  tab_data <- merge(tab_data, run_data, by = c(".part", ".row_id", ".col_id"))
  tab_data <- merge(tab_data, span_data, by = c(".part", ".row_id", ".col_id"))
  setorderv(tab_data, cols = c(".part", ".row_id", ".col_id"))

  tab_data[,
    c("wml", "fp_par_xml", "run_openxml") := list(
      paste0("<w:p>", .SD$fp_par_xml, .SD$run_openxml, "</w:p>"),
      NULL,
      NULL
    )
  ]

  tab_data[
    tab_data$colspan < 1,
    c("wml") := list(
      gsub("<w:r\\b[^<]*>[^<]*(?:<[^<]*)*</w:r>", "", .SD$wml)
    )
  ]

  tab_data[,
    c("wml") := list(
      paste0(
        "<w:tc>",
        .SD$fp_cell_wml,
        .SD$wml,
        "</w:tc>"
      )
    )
  ]
  tab_data[tab_data$rowspan < 1, c("wml") := list("")]

  cells <- dcast(
    data = tab_data,
    formula = .part + .row_id ~ .col_id,
    drop = TRUE,
    fill = "",
    value.var = "wml",
    fun.aggregate = I
  )
  setDF(cells)
  col_ids <- setdiff(colnames(cells), c(".part", ".row_id"))
  wml <- do.call(paste0, cells[col_ids])

  split_str <- ""
  if (!split) {
    split_str <- "<w:cantSplit/>"
  }

  hrule <- cell_hrule$hrule
  hrule[hrule %in% "atleast"] <- "atLeast"

  header_str <- rep("", nrow(cell_hrule))
  if (repeat_headers) {
    header_str[cell_hrule$.part %in% "header"] <- "<w:tblHeader/>"
  }

  rows <- paste0(
    "<w:tr><w:trPr>",
    split_str,
    "<w:trHeight",
    " w:val=",
    shQuote(round(cell_heights$height * 72 * 20, 0), type = "cmd"),
    " w:hRule=\"",
    hrule,
    "\"/>",
    header_str,
    "</w:trPr>",
    wml,
    "</w:tr>"
  )
  if (isTRUE(page_break_before) && length(rows)) {
    rows[1] <- sub(
      "(<w:pPr>(<w:pStyle[^>]*/>)?(<w:keepNext/>)?)",
      "\\1<w:pageBreakBefore/>",
      rows[1]
    )
  }

  paste0(rows, collapse = "")
}


# docx_str -----
# `page_break_before`: page break on the first row of the table; FALSE when
# the caption above the table carries it.
gen_raw_wml <- function(
  x,
  ...,
  page_break_before = isTRUE(x$properties$opts_word$page_break_before)
) {
  chunk_data <- information_data_chunk(x)
  warn_left_out_transparency(x, "Word", chunk_data)
  align <- x$properties$align

  align <- match.arg(align, c("center", "left", "right"), several.ok = FALSE)
  align <- c("center" = "center", "left" = "start", "right" = "end")[align]
  align <- as.character(align)

  dims <- dim(x)
  widths <- dims$widths

  out <- paste0(
    "<w:tbl xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\" ",
    "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\" ",
    "xmlns:w14=\"http://schemas.microsoft.com/office/word/2010/wordml\" ",
    "xmlns:wp=\"http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing\" ",
    "xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\" ",
    "xmlns:pic=\"http://schemas.openxmlformats.org/drawingml/2006/picture\"",
    ">"
  )
  if (x$properties$layout %in% "autofit") {
    pt <- prop_table(
      style = NULL,
      layout = table_layout(type = "autofit"),
      align = align,
      width = table_width(width = x$properties$width, unit = "pct"),
      colwidths = table_colwidths(double(0L)),
      word_title = x$properties$word_title,
      word_description = x$properties$word_description
    )
  } else {
    pt <- prop_table(
      style = NULL,
      layout = table_layout(type = "fixed"),
      align = align,
      width = table_width(
        unit = "in",
        width = sum(widths, na.rm = TRUE)
      ),
      colwidths = table_colwidths(widths),
      word_title = x$properties$word_title,
      word_description = x$properties$word_description
    )
  }

  properties_str <- to_wml(pt, add_ns = FALSE)
  if (x$properties$layout %in% "autofit") {
    properties_str <- paste0(
      properties_str,
      "<w:tblGrid>",
      strrep("<w:gridCol/>", length(x$col_keys)),
      "</w:tblGrid>"
    )
  }

  out <- paste0(out, properties_str)

  tab_str <- wml_rows(
    value = x,
    split = x$properties$opts_word$split,
    repeat_headers = x$properties$opts_word$repeat_headers,
    page_break_before = page_break_before,
    chunk_data = chunk_data
  )
  out <- paste0(out, tab_str, "</w:tbl>")

  out
}
