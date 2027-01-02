css_font_stack <- function(x) {
  fonts <- cbind(x$font.family, x$eastasia.family, x$cs.family, x$hansi.family)
  stack <- apply(fonts, 1, function(f) {
    f <- unique(f[!is.na(f) & nzchar(f)])
    paste0("'", f, "'", collapse = ",")
  })
  sprintf("font-family:%s;", stack)
}

text_css_styles <- function(x) {
  shading <- rep("background-color:transparent;", nrow(x))
  has_shading <- colalpha(x$shading.color) > 0
  shading[has_shading] <- sprintf(
    "background-color:%s;",
    colcodecss(x$shading.color[has_shading])
  )

  color <- rep("", nrow(x))
  has_color <- colalpha(x$color) > 0
  color[has_color] <- sprintf("color:%s;", colcodecss(x$color[has_color]))

  family <- css_font_stack(x)

  # superscripts and subscripts: the baseline is shifted by a length computed
  # from the font size of the text (see script_shift), as in Word;
  # "vertical-align:super" and "sub" shift it from the font size of the
  # parent element, which is not the one of the text in a cell
  vertical.align <- rep("", nrow(x))
  has_vertical_align <- x$vertical.align %in% c("superscript", "subscript")
  vertical.align[has_vertical_align] <- sprintf(
    "vertical-align:%.2fpt;",
    script_shift[x$vertical.align[has_vertical_align]] *
      x$font.size[has_vertical_align]
  )
  font.size <- sprintf("font-size:%s;", css_pt(x$font.size))
  font.size[has_vertical_align] <- sprintf(
    "font-size:%s;",
    css_pt(x$font.size[has_vertical_align] * script_size)
  )

  bold <- rep("font-weight:normal;", nrow(x))
  bold[x$bold] <- "font-weight:bold;"
  italic <- rep("font-style:normal;", nrow(x))
  italic[x$italic] <- "font-style:italic;"
  has_underline <- x$underlined %in% TRUE
  has_strike <- x$strike %in% TRUE
  underline <- rep("text-decoration:none;", nrow(x))
  underline[has_underline] <- "text-decoration:underline;"
  underline[has_strike] <- "text-decoration:line-through;"
  underline[has_underline & has_strike] <-
    "text-decoration:underline line-through;"

  style_column <- paste0(
    family,
    font.size,
    bold,
    italic,
    underline,
    color,
    shading,
    vertical.align
  )

  paste0(".", x$classname, "{", style_column, "}", collapse = "")
}
runs_as_html <- function(x, chunk_data = information_data_chunk(x)) {
  # data can be (1.) from a df computed by information_data_chunk
  # or (2.) a single paragraph from x$caption$value and there will be only .chunk_index
  order_columns <-
    intersect(
      x = colnames(chunk_data),
      y = c(".part", ".row_id", ".col_id", ".chunk_index")
    )

  # prepare the by col for aggregation
  by_columns <- intersect(
    colnames(chunk_data),
    c(".part", ".row_id", ".col_id")
  )
  if (length(by_columns) < 1) {
    by_columns <- NULL
  }

  unique_text_props <- distinct_text_properties(chunk_data)

  spans_dataset <- as.data.table(chunk_data)
  spans_dataset <- merge(
    spans_dataset,
    unique_text_props,
    by = intersect(colnames(unique_text_props), colnames(chunk_data))
  )

  span_style_str <- text_css_styles(unique_text_props)

  runs_types_lst <- runs_types(spans_dataset)
  warn_left_out_runs(runs_types_lst, "HTML", "field")
  spans_dataset[
    runs_types_lst$is_text == TRUE,
    c("txt") := list(sprintf(
      "<span class=\"%s\">%s</span>",
      .SD$classname,
      htmlize(.SD$txt)
    ))
  ]
  spans_dataset[
    runs_types_lst$is_raster == TRUE,
    c("txt") := list(img_as_html(
      img_data = .SD$img_data,
      width = .SD$width,
      height = .SD$height,
      alt = .SD$alt
    ))
  ]
  spans_dataset[runs_types_lst$is_word_field == TRUE, c("txt") := list("")]
  spans_dataset[runs_types_lst$is_soft_return == TRUE, c("txt") := list("<br>")]
  spans_dataset[runs_types_lst$is_tab == TRUE, c("txt") := list("&emsp;")]
  spans_dataset[
    runs_types_lst$is_hlink == TRUE,
    c("txt") := list(paste0("<a href=\"", .SD$url, "\">", .SD$txt, "</a>"))
  ]
  spans_dataset[
    runs_types_lst$is_qmd == TRUE,
    c("txt") := list(
      sprintf(
        "<span data-qmd-base64=\"%s\">%s</span>",
        officer::as_base64(.SD$qmd_data),
        htmlize(.SD$txt)
      )
    )
  ]

  if (
    requireNamespace("equatags", quietly = TRUE) &&
      any(runs_types_lst$is_equation)
  ) {
    transform_mathjax <- getFromNamespace("transform_mathjax", "equatags")
    spans_dataset[, ".eq_display" := eq_display_of(spans_dataset)]
    spans_dataset[
      runs_types_lst$is_equation == TRUE,
      c("txt") := list(
        sprintf(
          "<span class=\"%s\">%s</span>",
          .SD$classname,
          transform_mathjax(
            display_style_tex(drop_equation_tag(.SD$eq_data), .SD$.eq_display),
            to = "html"
          )
        )
      )
    ]
  }

  setorderv(spans_dataset, cols = order_columns)
  spans_dataset <- spans_dataset[,
    list(span_tag = paste0(get("txt"), collapse = "")),
    by = by_columns
  ]
  setorderv(spans_dataset, cols = by_columns)

  setDF(spans_dataset)
  attr(spans_dataset, "css") <- span_style_str
  spans_dataset
}
runs_as_text <- function(x, chunk_data = information_data_chunk(x)) {
  # data can be (1.) from a df computed by information_data_chunk
  # or (2.) a single paragraph from x$caption$value and there will be only .chunk_index
  order_columns <-
    intersect(
      x = colnames(chunk_data),
      y = c(".part", ".row_id", ".col_id", ".chunk_index")
    )

  # prepare the by col for aggregation
  by_columns <- intersect(
    colnames(chunk_data),
    c(".part", ".row_id", ".col_id")
  )
  if (length(by_columns) < 1) {
    by_columns <- NULL
  }

  spans_dataset <- as.data.table(chunk_data)

  runs_types_lst <- runs_types(spans_dataset)

  spans_dataset[runs_types_lst$is_word_field == TRUE, c("txt") := list("")]
  spans_dataset[runs_types_lst$is_raster == TRUE, c("txt") := list("")]
  spans_dataset[runs_types_lst$is_soft_return == TRUE, c("txt") := list("\n")]
  spans_dataset[runs_types_lst$is_tab == TRUE, c("txt") := list("\t")]
  spans_dataset[
    which(runs_types_lst$is_equation == TRUE),
    c("txt") := list(paste("$", .SD$eq_data, "$"))
  ]

  setorderv(spans_dataset, cols = order_columns)
  spans_dataset <- spans_dataset[,
    list(span_txt = paste0(get("txt"), collapse = "")),
    by = by_columns
  ]
  setorderv(spans_dataset, cols = by_columns)

  setDF(spans_dataset)
  spans_dataset
}

#' @importFrom data.table setkeyv
runs_as_latex <- function(
  x,
  chunk_data = information_data_chunk(x),
  ls_df = NULL
) {
  txt_data <- chunk_data

  # data can be (1.) from a df computed by information_data_chunk
  # or (2.) a single paragraph from x$caption$value and there will be only .chunk_index
  order_columns <-
    intersect(
      x = colnames(txt_data),
      y = c(".part", ".row_id", ".col_id", ".chunk_index")
    )

  # prepare the by col for aggregation
  by_columns <- intersect(colnames(txt_data), c(".part", ".row_id", ".col_id"))
  if (length(by_columns) < 1) {
    by_columns <- NULL
  }

  txt_data <- as.data.table(txt_data)

  if (".col_id" %in% colnames(txt_data)) {
    txt_data$.col_id <- factor(txt_data$.col_id, levels = x$col_keys)
  }

  if (
    !is.null(ls_df) &&
      all(c(".part", ".row_id", ".col_id") %in% colnames(txt_data))
  ) {
    txt_data <- merge(txt_data, ls_df, by = c(".part", ".row_id", ".col_id"))
  } else {
    txt_data$line_spacing <- 1.2
  }

  unique_text_props <- distinct_text_properties(
    as.data.frame(txt_data),
    add_columns = "line_spacing"
  )

  txt_data <- merge(
    x = txt_data,
    y = unique_text_props,
    by = intersect(colnames(unique_text_props), colnames(txt_data))
  )

  span_latexstyle_lr <- as_table_latexstyle_lr(
    unique_text_props,
    fonts_ignore = table_fonts_ignore(x)
  )

  dat <- merge(txt_data, span_latexstyle_lr, by = "classname")
  setkeyv(dat, cols = NULL)

  runs_types_lst <- runs_types(dat)
  warn_left_out_runs(runs_types_lst, "LaTeX", "field")

  dat[
    runs_types_lst$is_text == TRUE,
    c("txt") := list(sanitize_latex_str(.SD$txt))
  ]
  dat[
    runs_types_lst$is_qmd == TRUE,
    c("txt") := list(
      sprintf("\\tblqmd{%s}", officer::as_base64(.SD$qmd_data))
    )
  ]
  dat[, ".eq_display" := eq_display_of(dat)]
  dat[
    runs_types_lst$is_equation == TRUE,
    c("txt") := list(paste0(
      "$",
      display_style_tex(drop_equation_tag(.SD$eq_data), .SD$.eq_display),
      "$"
    ))
  ]
  dat[
    runs_types_lst$is_hlink & grepl("^#", dat$url),
    c("txt") := list(paste0(
      "\\hyperref[",
      gsub("^#", "", .SD$url),
      "]{",
      .SD$txt,
      "}"
    ))
  ]
  dat[
    runs_types_lst$is_hlink & !grepl("^#", dat$url),
    c("txt") := list(paste0(
      "\\href{",
      sanitize_latex_str(.SD$url),
      "}{",
      .SD$txt,
      "}"
    ))
  ]
  dat[
    runs_types_lst$is_raster == TRUE,
    c("txt", "left", "right") := list(
      img_to_latex(.SD$img_data, .SD$width, .SD$height),
      "",
      ""
    )
  ]
  dat[
    runs_types_lst$is_word_field == TRUE,
    c("left", "right", "txt") := list("", "", "")
  ]
  dat[runs_types_lst$is_soft_return == TRUE, c("txt") := list("\\linebreak ")]
  dat[runs_types_lst$is_tab == TRUE, c("txt") := list("\\quad ")]

  dat[, c("txt") := list(sprintf("%s%s%s", .SD$left, .SD$txt, .SD$right))]

  setorderv(dat, cols = order_columns)
  dat <- dat[, list(txt = paste0(get("txt"), collapse = "")), by = by_columns]
  setorderv(dat, cols = by_columns)

  setDF(dat)
  dat
}
# Equations in RTF: PNG images drawn by equatags::equation_grob(), at the
# size computed by equatags::equation_size(), lowered by their depth (`\\dn`,
# in half points) so that their baseline is the baseline of the text. Without
# 'equatags' or with R < 4.3, the LaTeX source as text, with a warning.
equations_as_rtf <- function(eq, size, colour, display) {
  if (!can_draw_equations()) {
    warning(
      "Equations are written as LaTeX text in RTF: drawing them needs ",
      "R >= 4.3 and the package 'equatags'.",
      call. = FALSE
    )
    return(str_encode_to_rtf(eq))
  }
  colour[is.na(colour)] <- "black"
  display <- as.logical(display)
  display[is.na(display)] <- FALSE
  key <- paste(eq, size, colour, display, sep = "\r")
  first <- !duplicated(key)
  out <- mapply(
    equation_as_rtf,
    eq = eq[first],
    size = size[first],
    colour = colour[first],
    display = display[first],
    USE.NAMES = FALSE
  )
  out[match(key, key[first])]
}

#' @importFrom grid grid.newpage
equation_as_rtf <- function(eq, size, colour, display) {
  s <- equation_sizes(eq, size, display = display)
  height <- s$height + s$depth
  if (is.na(s$width) || s$width <= 0 || height <= 0) {
    return(str_encode_to_rtf(eq))
  }
  path <- tempfile(fileext = ".png")
  on.exit(unlink(path))
  agg_png(
    filename = path,
    width = s$width,
    height = height,
    units = "in",
    res = 300,
    background = "transparent"
  )
  grid.newpage()
  grid.draw(equatags::equation_grob(
    eq,
    size = size,
    display = display,
    x0 = 0,
    y0 = 0,
    hjust = 0,
    vjust = 0,
    colour = colour
  ))
  dev.off()
  img <- to_rtf(officer::external_img(
    src = path,
    width = s$width,
    height = height
  ))
  lower <- round(s$depth * 72 * 2)
  if (lower > 0) {
    img <- sprintf("{\\dn%.0f %s}", lower, img)
  }
  img
}

#' @importFrom officer str_encode_to_rtf
runs_as_rtf <- function(x, chunk_data = information_data_chunk(x)) {
  txt_data <- chunk_data

  # data can be (1.) from a df computed by information_data_chunk
  # or (2.) a single paragraph from x$caption$value and there will be only .chunk_index
  order_columns <-
    intersect(
      x = colnames(txt_data),
      y = c(".part", ".row_id", ".col_id", ".chunk_index")
    )

  # prepare the by col for aggregation
  by_columns <- intersect(colnames(txt_data), c(".part", ".row_id", ".col_id"))
  if (length(by_columns) < 1) {
    by_columns <- NULL
  }

  txt_data <- as.data.table(txt_data)

  if (".col_id" %in% colnames(txt_data)) {
    txt_data$.col_id <- factor(txt_data$.col_id, levels = x$col_keys)
  }

  unique_text_props <- distinct_text_properties(as.data.frame(txt_data))

  txt_data <- merge(
    x = txt_data,
    y = unique_text_props,
    by = intersect(colnames(unique_text_props), colnames(txt_data))
  )
  span_rtfstyle <- vapply(
    split_by_classname(unique_text_props),
    function(x) {
      z <- do.call(officer::fp_text_lite, x)
      format(z, type = "rtf")
    },
    FUN.VALUE = "",
    USE.NAMES = FALSE
  )
  span_rtfstyle <- data.frame(
    rpr_rtf = span_rtfstyle,
    classname = unique_text_props$classname,
    stringsAsFactors = FALSE
  )

  dat <- merge(txt_data, span_rtfstyle, by = "classname")
  setkeyv(dat, cols = NULL)
  runs_types_lst <- runs_types(dat)

  image_fun <- function(img_data, width, height) {
    mapply(
      function(src, w, h) {
        to_rtf(officer::external_img(src = src, width = w, height = h))
      },
      img_data,
      width,
      height,
      SIMPLIFY = TRUE
    )
  }
  dat[runs_types_lst$is_text, c("txt") := list(str_encode_to_rtf(.SD$txt))]
  dat[runs_types_lst$is_qmd, c("txt") := list(str_encode_to_rtf(.SD$txt))]
  dat[
    runs_types_lst$is_raster == TRUE,
    c("txt") := list(image_fun(
      img_data = .SD$img_data,
      width = .SD$width,
      height = .SD$height
    ))
  ]
  dat[runs_types_lst$is_soft_return == TRUE, c("txt") := list("\\line")]
  dat[runs_types_lst$is_tab == TRUE, c("txt") := list("\\tab")]
  if (any(runs_types_lst$is_equation)) {
    is_eq <- which(runs_types_lst$is_equation)
    dat[
      is_eq,
      c("txt") := list(equations_as_rtf(
        eq = .SD$eq_data,
        size = .SD$font.size,
        colour = .SD$color,
        display = eq_display_of(dat)[is_eq]
      ))
    ]
  }
  dat[
    runs_types_lst$is_word_field == TRUE,
    c("txt") := list(sprintf("{\\field{\\*\\fldinst %s}}", .SD$word_field_data))
  ]

  dat[, c("shadingl", "shadingr") := list("", "")]
  dat[
    colalpha(dat$shading.color) > 0,
    c("shadingl") := list(paste0("%ftshading:", .SD$shading.color, "%"))
  ]

  dat[,
    c("txt") := list(sprintf(
      "{%s%s%s%s}",
      .SD$shadingl,
      .SD$rpr_rtf,
      .SD$txt,
      .SD$shadingr
    ))
  ]
  dat[
    runs_types_lst$is_hlink,
    c("txt") := list(sprintf(
      "{\\field{\\*\\fldinst HYPERLINK \"%s\"}{\\fldrslt %s}}",
      .SD$url,
      .SD$txt
    ))
  ]

  setorderv(dat, cols = order_columns)
  dat <- dat[, list(txt = paste0(get("txt"), collapse = "")), by = by_columns]
  setorderv(dat, cols = by_columns)

  setDF(dat)
  dat
}

#' @importFrom officer officer_url_encode
# Run properties of equations: only the size and the color of the chunk, so
# that equations keep the math font of the document. `type` is "wml" (Word)
# or "pml" (PowerPoint).
equation_rpr <- function(font.size, color, type = "wml") {
  rgb <- grDevices::col2rgb(color, alpha = TRUE)
  hex <- sprintf("%02X%02X%02X", rgb[1, ], rgb[2, ], rgb[3, ])
  if (type == "wml") {
    sz <- round(font.size * 2)
    sprintf(
      "<w:rPr><w:sz w:val=\"%.0f\"/><w:szCs w:val=\"%.0f\"/><w:color w:val=\"%s\"/></w:rPr>",
      sz,
      sz,
      hex
    )
  } else {
    alpha <- ifelse(
      rgb[4, ] < 255,
      sprintf("<a:alpha val=\"%.0f\"/>", rgb[4, ] / 255 * 100000),
      ""
    )
    sprintf(
      "<a:rPr sz=\"%.0f\"><a:solidFill><a:srgbClr val=\"%s\">%s</a:srgbClr></a:solidFill></a:rPr>",
      round(font.size * 100),
      hex,
      alpha
    )
  }
}

# Equations in Word and PowerPoint, in the style of their paragraph (see
# equation_display(); equatags < 0.4.0 always wrote the display style), with
# the run properties of the chunk when the installed version of 'equatags'
# supports them (argument `rpr`, equatags >= 0.3.0); otherwise equations get
# the default size of the document.
equations_as_omml <- function(
  eq_data,
  font.size,
  color,
  type = "wml",
  display = TRUE
) {
  transform_mathjax <- getFromNamespace("transform_mathjax", "equatags")
  display <- rep_len(display, length(eq_data))
  has_rpr <- "rpr" %in% names(formals(transform_mathjax))
  rpr <- if (has_rpr) equation_rpr(font.size, color, type = type)
  out <- character(length(eq_data))
  for (d in unique(display)) {
    i <- which(display == d)
    out[i] <- if (has_rpr) {
      transform_mathjax(eq_data[i], to = "mml", display = d, rpr = rpr[i])
    } else {
      transform_mathjax(eq_data[i], to = "mml", display = d)
    }
  }
  out
}

runs_as_wml <- function(x, txt_data = information_data_chunk(x)) {
  # data can be (1.) from a df computed by information_data_chunk
  # or (2.) a single paragraph from x$caption$value and there will be only .chunk_index
  order_columns <-
    intersect(
      x = colnames(txt_data),
      y = c(".part", ".row_id", ".col_id", ".chunk_index")
    )

  # prepare the by col for aggregation
  by_columns <- intersect(colnames(txt_data), c(".part", ".row_id", ".col_id"))
  if (length(by_columns) < 1) {
    by_columns <- NULL
  }

  unique_text_props <- distinct_text_properties(as.data.frame(txt_data))

  rpr <- vapply(
    split_by_classname(unique_text_props),
    function(x) {
      z <- do.call(officer::fp_text_lite, x)
      format(z, type = "wml")
    },
    FUN.VALUE = "",
    USE.NAMES = FALSE
  )

  style_dat <- data.frame(
    rpr = rpr,
    classname = unique_text_props$classname,
    stringsAsFactors = FALSE
  )

  txt_data <- merge(
    as.data.table(txt_data),
    unique_text_props,
    by = colnames(unique_text_props)[-ncol(unique_text_props)]
  )
  txt_data <- merge(txt_data, style_dat, by = "classname")

  runs_types_lst <- runs_types(txt_data)

  txt_data <- add_raster_as_filecolumn(txt_data, runs_types_lst$is_raster)

  txt_data[runs_types_lst$is_raster, c("run_openxml") := list(.SD$img_str)]
  txt_data[
    runs_types_lst$is_text,
    c("run_openxml") := list(
      paste0("<w:t xml:space=\"preserve\">", htmlEscape(.SD$txt), "</w:t>")
    )
  ]
  in_quarto <- is_in_quarto()
  if (in_quarto) {
    txt_data[
      runs_types_lst$is_qmd,
      c("run_openxml") := list(
        sprintf("<!--TBLQMD:%s-->", officer::as_base64(.SD$qmd_data))
      )
    ]
  } else {
    # no filter outside Quarto: the display text, as in HTML
    txt_data[
      runs_types_lst$is_qmd,
      c("run_openxml") := list(
        paste0("<w:t xml:space=\"preserve\">", htmlEscape(.SD$txt), "</w:t>")
      )
    ]
  }
  if (in_quarto && any(grepl("^\\s*REF\\b", txt_data$word_field_data[runs_types_lst$is_word_field]))) {
    warn_quarto_reference()
  }
  txt_data[runs_types_lst$is_soft_return, c("run_openxml") := list("<w:br/>")]
  txt_data[runs_types_lst$is_tab, c("run_openxml") := list("<w:tab/>")]
  txt_data[
    runs_types_lst$is_text |
      runs_types_lst$is_tab |
      runs_types_lst$is_soft_return |
      (runs_types_lst$is_qmd & !in_quarto),
    c("run_openxml") := list(
      paste0(sprintf("<w:r %s>", base_ns), .SD$rpr, .SD$run_openxml, "</w:r>")
    )
  ]
  txt_data[
    runs_types_lst$is_word_field,
    c("run_openxml") := list(to_wml_word_field(
      .SD$word_field_data,
      pr_txt = .SD$rpr
    ))
  ]
  txt_data[
    runs_types_lst$is_hlink,
    c("run_openxml") := list(paste0(
      ifelse(
        startsWith(.SD$url, "#"),
        paste0("<w:hyperlink w:anchor=\"", htmlEscape(substring(.SD$url, 2)), "\">"),
        paste0("<w:hyperlink r:id=\"", officer_url_encode(.SD$url), "\">")
      ),
      .SD$run_openxml,
      "</w:hyperlink>"
    ))
  ]
  if (
    requireNamespace("equatags", quietly = TRUE) &&
      any(runs_types_lst$is_equation)
  ) {
    txt_data[, ".eq_display" := eq_display_of(txt_data)]
    txt_data[
      runs_types_lst$is_equation,
      c("run_openxml") := list(equations_as_omml(
        .SD$eq_data,
        font.size = .SD$font.size,
        color = .SD$color,
        type = "wml",
        display = .SD$.eq_display
      ))
    ]
  }
  # paragraphs made of equations only (display style, see
  # equation_display()): their other runs are empty and dropped, so that
  # wml_rows() can wrap the equations in a math paragraph
  txt_data[, ".math_par" := eq_display_of(txt_data)]
  if (is.null(by_columns)) {
    txt_data[, ".math_par" := any(.SD$.math_par)]
  } else {
    txt_data[, ".math_par" := any(.SD$.math_par), by = by_columns]
  }
  txt_data[
    txt_data$.math_par & !runs_types_lst$is_equation,
    c("run_openxml") := ""
  ]
  setorderv(txt_data, cols = order_columns)
  txt_data <- txt_data[,
    list(
      run_openxml = paste0(.SD$run_openxml, collapse = ""),
      math_par = any(.SD$.math_par)
    ),
    by = by_columns
  ]
  if (!is.null(by_columns)) {
    setorderv(txt_data, cols = by_columns)
  }

  setDF(txt_data)
  txt_data
}

runs_as_pml <- function(
  value,
  txt_data = information_data_chunk(value),
  par_data = information_data_paragraph(value)
) {
  txt_data$.col_id <- factor(txt_data$.col_id, levels = value$col_keys)

  unique_text_props <- distinct_text_properties(as.data.frame(txt_data))

  rpr <- sapply(
    split_by_classname(unique_text_props),
    function(x) {
      z <- do.call(officer::fp_text_lite, x)
      format(z, type = "pml")
    }
  )
  style_dat <- data.frame(
    rpr = rpr,
    classname = unique_text_props$classname,
    stringsAsFactors = FALSE
  )

  setDT(txt_data)
  txt_data <- merge(
    txt_data,
    unique_text_props,
    by = colnames(unique_text_props)[-ncol(unique_text_props)]
  )
  txt_data <- merge(txt_data, style_dat, by = "classname")

  runs_types_lst <- runs_types(txt_data)
  # a slide has no bookmark: the text of a link to one is kept, the link dropped
  runs_types_lst$is_anchor <- runs_types_lst$is_hlink & startsWith(txt_data$url, "#")
  runs_types_lst$is_hlink <- runs_types_lst$is_hlink & !runs_types_lst$is_anchor
  warn_left_out_runs(runs_types_lst, "PowerPoint", c("field", "image", "link to a bookmark"))

  txt_data[,
    c("text_nodes_str") := list(paste0("<a:t>", htmlEscape(.SD$txt), "</a:t>"))
  ]
  # a line of a cell reaches its single decimal tab only through a tab
  to_tab <- lines_to_decimal_tab(txt_data, par_data, runs_types_lst)
  txt_data[
    to_tab,
    c("text_nodes_str") := list(paste0("<a:t>\t", htmlEscape(.SD$txt), "</a:t>"))
  ]

  txt_data[
    runs_types_lst$is_word_field == TRUE,
    c("text_nodes_str") := list("<a:t></a:t>")
  ]
  txt_data[
    runs_types_lst$is_raster == TRUE,
    c("text_nodes_str") := list("<a:t></a:t>")
  ]
  txt_data[
    runs_types_lst$is_soft_return == TRUE,
    c("text_nodes_str") := list("")
  ]
  txt_data[
    runs_types_lst$is_tab == TRUE,
    c("text_nodes_str") := list("<a:t>\t</a:t>")
  ]

  # manage hlinks
  link_pr <- ifelse(
    runs_types_lst$is_hlink,
    paste0("<a:hlinkClick r:id=\"", officer_url_encode(txt_data$url), "\"/>"),
    ""
  )
  gmatch <- gregexpr(pattern = "</a:rPr>", txt_data$rpr, fixed = TRUE)
  end_tag <- paste0(link_pr, "</a:rPr>")
  regmatches(txt_data$rpr, gmatch) <- as.list(end_tag)

  # manage formula
  if (
    requireNamespace("equatags", quietly = TRUE) &&
      any(runs_types_lst$is_equation)
  ) {
    txt_data[, ".eq_display" := eq_display_of(txt_data)]
    # PowerPoint, as Word, displays the equations alone in their paragraph in
    # display style, aligned by the justification of the math paragraph:
    # the alignment of the paragraph is used
    par_align <- information_data_paragraph(value)
    key <- function(d) paste(d$.part, d$.row_id, d$.col_id, sep = "\r")
    align <- par_align$text.align[match(key(txt_data), key(par_align))]
    jc <- c(left = "left", right = "right", center = "center", justify = "left")[
      align
    ]
    jc[is.na(jc) | !txt_data$.eq_display] <- "centerGroup"
    txt_data[, ".eq_jc" := jc]
    txt_data[
      runs_types_lst$is_equation == TRUE,
      c("text_nodes_str") := list(
        paste0(
          "<mc:AlternateContent xmlns:mc=\"http://schemas.openxmlformats.org/markup-compatibility/2006\"><mc:Choice xmlns:a14=\"http://schemas.microsoft.com/office/drawing/2010/main\" Requires=\"a14\">",
          "<a14:m xmlns:a14=\"http://schemas.microsoft.com/office/drawing/2010/main\"><m:oMathPara xmlns:m=\"http://schemas.openxmlformats.org/officeDocument/2006/math\"><m:oMathParaPr><m:jc m:val=\"",
          .SD$.eq_jc,
          "\"/></m:oMathParaPr>",
          equations_as_omml(
            .SD$eq_data,
            font.size = .SD$font.size,
            color = .SD$color,
            type = "pml",
            display = .SD$.eq_display
          ),
          "</m:oMathPara></a14:m>",
          "</mc:Choice></mc:AlternateContent>"
        )
      )
    ]
  }

  txt_data[, c("opening_tag", "closing_tag") := list("<a:r>", "</a:r>")]
  txt_data[
    runs_types_lst$is_equation,
    c("opening_tag", "closing_tag") := list("", "")
  ]
  txt_data[
    runs_types_lst$is_soft_return,
    c("opening_tag", "closing_tag") := list("<a:br>", "</a:br>")
  ]

  txt_data_is_empty <- txt_data[,
    list(is_empty = all(.SD$text_nodes_str %in% "<a:t></a:t>")),
    by = c(".part", ".row_id", ".col_id")
  ]
  txt_data[runs_types_lst$is_equation, c("rpr") := list("")]
  txt_data[,
    c("par_nodes_str") := list(
      paste0(.SD$opening_tag, .SD$rpr, .SD$text_nodes_str, .SD$closing_tag)
    )
  ]

  setorderv(txt_data, cols = c(".part", ".row_id", ".col_id", ".chunk_index"))

  txt_data <- txt_data[,
    lapply(
      .SD,
      function(x) {
        paste0(x, collapse = "")
      }
    ),
    by = c(".part", ".row_id", ".col_id"),
    .SDcols = "par_nodes_str"
  ]
  txt_data <- merge(
    txt_data,
    txt_data_is_empty,
    by = c(".part", ".row_id", ".col_id")
  )
  setDF(txt_data)
  txt_data
}

# utils ----
lines_to_decimal_tab <- function(txt_data, par_data, types) {
  key <- function(d) paste(d$.part, d$.row_id, d$.col_id, sep = "\r")
  keys <- key(txt_data)
  tabs <- par_data$tabs[match(keys, key(par_data))]
  single_decimal <- !is.na(tabs) & grepl("^decimal_[^&]*$", tabs)
  if (!any(single_decimal)) {
    return(single_decimal)
  }
  o <- order(
    txt_data$.part,
    txt_data$.row_id,
    txt_data$.col_id,
    txt_data$.chunk_index
  )
  k <- keys[o]
  first <- c(TRUE, k[-1] != k[-length(k)])
  after_br <- !first & c(FALSE, types$is_soft_return[o][-length(o)])
  starts <- logical(length(keys))
  starts[o] <- first | after_br
  starts & single_decimal & types$is_text &
    !startsWith(txt_data$txt, "\t") %in% TRUE
}

runs_types <- function(dat) {
  x <- list(
    is_soft_return = dat$txt %in% "<br>",
    is_tab = dat$txt %in% "<tab>",
    is_equation = !is.na(dat$eq_data),
    is_word_field = !is.na(dat$word_field_data),
    is_qmd = !is.na(dat$qmd_data),
    is_hlink = !is.na(dat$url),
    is_raster = sapply(dat$img_data, function(x) {
      inherits(x, "raster") || is.character(x)
    })
  )
  x$is_text <- Reduce(
    function(a, b) a & b,
    list(
      !x$is_soft_return,
      !x$is_tab,
      !x$is_equation,
      !x$is_word_field,
      !x$is_qmd,
      !x$is_raster
    )
  )
  x
}

#' @import data.table
add_raster_as_filecolumn <- function(x, is_raster) {
  whichs_ <- which(is_raster)
  alt_vals <- if (!is.null(x$alt)) x$alt[whichs_] else rep("", length(whichs_))
  files <- mapply(
    function(x, width, height, alt) {
      if (inherits(x, "raster")) {
        file <- plot_in_png(
          code = {
            op <- par(mar = rep(0, 4))
            plot(x, interpolate = FALSE, asp = NA)
            par(op)
          },
          width = width,
          height = height,
          res = 300,
          units = "in",
          path = tempfile(fileext = ".png")
        )
      } else if (is.character(x)) {
        file <- x
      } else {
        stop("unknown image format")
      }

      alt <- if (is.na(alt)) "" else alt
      data.frame(
        file = file,
        img_str = wml_image(file, width, height, alt = alt),
        stringsAsFactors = FALSE
      )
    },
    x$img_data[whichs_],
    x$width[whichs_],
    x$height[whichs_],
    alt_vals,
    SIMPLIFY = FALSE,
    USE.NAMES = FALSE
  )
  files <- rbindlist(files)
  setDF(files)

  x$file <- rep(NA_character_, nrow(x))
  x$img_str <- rep(NA_character_, nrow(x))

  x[whichs_, c("file", "img_str")] <- files

  x
}
