# Word ----
#' @importFrom officer run_bookmark ftext
caption_bookdown_docx_md <- function(x, tab_props = opts_current_table()) {
  # for bookdown::word_document2.
  # 'bookdown' wants a table reference as (#tab:bookmark) to enable cross-references
  # in a non raw block. It is then only possible to format chunk of text but
  # it is not possible to add paragraph settings as keep_with_next or ft.align.
  #
  # So, this caption use Word style name ('Table Caption' by default) as only
  # solution to control paragraph formattings. The chunks of text can be made
  # with `set_caption(caption=as_paragraph(...))`. It is defined with a custom
  # raw bloc (surrounded with ::::).
  #
  # Table captions formattings should be defined in the reference_docx file
  # and ft.align should be defined with the same value than the alignement
  # of the 'Table caption' paragraph properties
  if (!has_caption(x)) {
    return("")
  }
  style_start <- "::: {custom-style=\"Table Caption\"}\n"
  style_end <- "\n:::\n"

  caption_chunks_str <- caption_chunks_wml(x)
  caption_chunks_str <- paste("`", caption_chunks_str, "`{=openxml}", sep = "")

  caption_id <- if (!is.null(x$caption$autonum$bookmark)) {
    paste0(
      "(\\#",
      x$caption$autonum$seq_id,
      ":",
      x$caption$autonum$bookmark,
      ")"
    )
  } else {
    ""
  }

  caption <- paste(
    style_start,
    paste0("<caption>", caption_id, caption_chunks_str, "</caption>"),
    style_end,
    "",
    sep = "\n"
  )
  caption
}

caption_default_docx_openxml <- function(
  x,
  keep_with_next = FALSE,
  allow_autonum = TRUE,
  page_break_before = FALSE
) {
  # for rmarkdown::word_document
  # There is no table reference and no cross-references.
  # It is possible to format chunk of text and also define
  # paragraph settings as keep_with_next or ft.align.
  #
  # So, this caption use Word style name ('Table Caption' by default)
  # The chunks of text can be made
  # with `set_caption(caption=as_paragraph(...))`. The paragraph properties
  # can be defined with `set_caption(fp_p=fp_par(...))`.
  if (!has_caption(x)) {
    return("")
  }

  p_pr <- ""
  x <- process_caption_fp_par(
    x,
    keep_with_next = keep_with_next,
    page_break_before = page_break_before
  )
  if (!is.null(x$caption$fp_p)) {
    p_pr <- format(x$caption$fp_p, type = "wml")
    if (packageVersion("officer") > numeric_version("0.6.8")) {
      m <- regexpr("w:pstlname=\"[^\"]+\"", p_pr)
      pstlname <- regmatches(x = p_pr, m)
      style_name <- gsub("(w:pstlname=)(\")([^\"]+)(\")", "\\3", pstlname)
      style_id <- gsub("[^a-zA-Z0-9]", "", style_name)
      p_pr <- gsub(
        pstlname,
        sprintf("w:val=\"%s\"", style_id),
        p_pr,
        fixed = TRUE
      )
    }
  } else {
    cap_style_id <- gsub("[^a-zA-Z0-9]", "", x$caption$word_stylename)
    p_pr <- paste0(
      "<w:pPr>",
      sprintf("<w:pStyle w:val=\"%s\"/>", cap_style_id),
      if (keep_with_next) "<w:keepNext/>",
      if (page_break_before) "<w:pageBreakBefore/>",
      sprintf("<w:jc w:val=\"%s\"/>", x$properties$align),
      "</w:pPr>"
    )
  }

  caption_chunks_str <- caption_chunks_wml(x)

  autonum <- ""
  if (has_autonum(x) && allow_autonum) {
    autonum <- to_wml(x$caption$autonum)
  }

  caption_str <- paste0(
    c(
      wp_ns_yes,
      p_pr,
      autonum,
      caption_chunks_str,
      "</w:p>"
    ),
    collapse = ""
  )
  caption_str
}
caption_default_rtf <- function(
  x,
  keep_with_next = FALSE,
  page_break_before = FALSE
) {
  if (!has_caption(x)) {
    return("")
  }

  p_pr <- ""
  x <- process_caption_fp_par(
    x,
    keep_with_next = keep_with_next,
    page_break_before = page_break_before
  )
  if (!is.null(x$caption$fp_p)) {
    p_pr <- format(x$caption$fp_p, type = "rtf")
  } else if (page_break_before) {
    p_pr <- "\\pagebb "
  }

  caption_chunks_str <- caption_chunks_rtf(x)

  autonum <- ""
  if (has_autonum(x)) {
    autonum <- to_rtf(x$caption$autonum)
  }

  caption_str <- paste0(
    c(
      "{\\pard",
      p_pr,
      autonum,
      caption_chunks_str,
      "\\par}"
    ),
    collapse = ""
  )
  caption_str
}

# HTML ----

caption_bookdown_html <- function(x) {
  # for bookdown::html_document2.
  # 'bookdown' wants a table reference as (#tab:bookmark) to enable cross-references
  # in a non raw block. It is then only possible to format chunk of text but
  # it is not possible to add paragraph settings as keep_with_next or ft.align.
  #
  # So, this caption use Word style name ('Table Caption' by default) as only
  # solution to control paragraph formattings. The chunks of text can be made
  # with `set_caption(caption=as_paragraph(...))`. It is defined with a custom
  # raw bloc (surrounded with ::::).
  #
  # Table captions formattings should be defined in the reference_docx file
  # and ft.align should be defined with the same value than the alignement
  # of the 'Table caption' paragraph properties

  if (!has_caption(x)) {
    return("")
  }
  x <- process_caption_fp_par(x, keep_with_next = FALSE)

  reference_label <- ""
  if (!is.null(x$caption$autonum$bookmark)) {
    reference_label <- paste0(
      "(#",
      x$caption$autonum$seq_id,
      ":",
      x$caption$autonum$bookmark,
      ")"
    )
  }

  if (!is.null(x$caption$fp_p)) {
    inline_css <- sprintf(
      " style=\"display:table-caption;%s\"",
      format(x$caption$fp_p, type = "html")
    )
  } else {
    inline_css <- " style=\"display:table-caption;\""
  }

  if (is.null(x$caption$html_classes)) {
    caption_class <- ""
  } else {
    caption_class <- sprintf(" class=\"%s\"", x$caption$html_classes)
  }

  html_caption <- caption_chunks_html(x)
  caption_chunks_str <- html_caption$html
  css <- html_caption$css
  caption_str <- paste0(
    sprintf("\n<caption%s%s>", inline_css, caption_class),
    reference_label,
    caption_chunks_str,
    "</caption>\n"
  )

  attr(caption_str, "css") <- css
  caption_str
}

caption_default_html <- function(x) {
  if (!has_caption(x)) {
    caption_str <- ""
    attr(caption_str, "css") <- ""
    return(caption_str)
  }

  x <- process_caption_fp_par(x, keep_with_next = FALSE)
  reference_label <- ""

  if (!is.null(x$caption$autonum$bookmark)) {
    reference_label <- sprintf(" id=\"%s\"", x$caption$autonum$bookmark)
  }

  if (!is.null(x$caption$fp_p)) {
    inline_css <- sprintf(
      " style=\"display:table-caption;%s\"",
      format(x$caption$fp_p, type = "html")
    )
  } else {
    inline_css <- " style=\"display:table-caption;\""
  }

  if (is.null(x$caption$html_classes)) {
    caption_class <- ""
  } else {
    caption_class <- sprintf(" class=\"%s\"", x$caption$html_classes)
  }

  html_caption <- caption_chunks_html(x)
  caption_chunks_str <- html_caption$html
  has_caption_label <- !is.null(caption_chunks_str)
  css <- html_caption$css

  caption_str <- paste0(
    sprintf("<caption%s%s%s>", inline_css, caption_class, reference_label),
    caption_chunks_str,
    "</caption>"
  )
  attr(caption_str, "css") <- css

  caption_str
}

# PDF ----
caption_default_latex <- function(x) {
  if (!has_caption(x)) {
    return("")
  }
  caption_chunks_str <- caption_chunks_latex(x)

  caption <- paste0(
    "\\caption{",
    caption_chunks_str,
    "}",
    "\\\\"
  )
  caption
}

caption_bookdown_latex <- function(x) {
  if (!has_caption(x)) {
    return("")
  }

  reference_label <- ""
  if (!is.null(x$caption$autonum$bookmark)) {
    reference_label <- paste0(
      "(\\#",
      x$caption$autonum$seq_id,
      ":",
      x$caption$autonum$bookmark,
      ")"
    )
  }

  caption_chunks_str <- caption_chunks_latex(x)

  caption <- paste0(
    "\\caption{",
    caption_chunks_str,
    "}",
    reference_label,
    "\\\\"
  )
  caption
}

# utils -----
wp_ns_yes <- "<w:p xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\" xmlns:wp=\"http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\" xmlns:w14=\"http://schemas.microsoft.com/office/word/2010/wordml\">"
wp_ns_no <- "<w:p>"
# A caption is a notion of a document (Word, RTF, PDF, HTML): a slide and a
# workbook have none. It is left out of them, and a warning says so.
caption_shows_something <- function(x) {
  if (!has_caption(x)) {
    return(FALSE)
  }
  if (has_autonum(x)) {
    return(TRUE)
  }
  value <- x$caption$value
  if (is.character(value)) {
    return(any(nzchar(trimws(value))))
  }
  text <- !is.na(value$txt) & nzchar(trimws(value$txt))
  other <- c("img_data", "eq_data", "word_field_data", "qmd_data")
  shown <- vapply(intersect(other, names(value)), function(n) {
    v <- value[[n]]
    any(vapply(v, function(z) !is.null(z) && !(length(z) == 1 && is.atomic(z) && is.na(z)), NA))
  }, NA)
  any(text) || any(shown)
}

warn_caption_left_out <- function(x, where = c("slide", "workbook")) {
  if (!caption_shows_something(x)) {
    return(invisible())
  }
  where <- match.arg(where)
  warn_left_out(paste0(
    "The caption of the table is left out of the ",
    where,
    ": ",
    if (where == "slide") {
      "a slide has no caption. Its text can go in the title of the slide."
    } else {
      "a sheet of 'Excel' has no caption. save_as_xlsx() names the sheet after the table."
    }
  ))
}

warn_left_out_runs <- function(types, where, kinds) {
  counts <- c(
    field = sum(types$is_word_field %in% TRUE),
    image = sum(types$is_raster %in% TRUE),
    "link to a bookmark" = sum(types$is_anchor %in% TRUE)
  )[kinds]
  counts <- counts[counts > 0]
  if (!length(counts)) {
    return(invisible())
  }
  warn_left_out(paste0(
    "Left out of the table in ",
    where,
    ": ",
    paste(sprintf("%s (%d)", names(counts), counts), collapse = ", "),
    ", which ",
    where,
    " has no place for."
  ))
}

warn_left_out_transparency <- function(x, where, chunk_data = information_data_chunk(x)) {
  colours <- unlist(
    chunk_data[, c("color", "shading.color")],
    use.names = FALSE
  )
  for (part in c("header", "body", "footer")) {
    for (kind in c("cells", "pars")) {
      styles <- x[[part]]$styles[[kind]]
      for (name in grep("color", names(styles), value = TRUE)) {
        colours <- c(colours, as.vector(styles[[name]]$data))
      }
    }
  }
  colours <- unique(colours[!is.na(colours)])
  alpha <- colalpha(colours)
  partial <- sum(alpha > 0 & alpha < 100000)
  if (partial < 1) {
    return(invisible())
  }
  warn_left_out(paste0(
    "Left out of the table in ",
    where,
    ": transparency (",
    partial,
    if (partial > 1) " colours" else " colour",
    ", written opaque), which ",
    where,
    " has no place for."
  ))
}

warn_text_background_left_out <- function(x, chunk_data = information_data_chunk(x)) {
  shading <- chunk_data$shading.color
  shading <- shading[!is.na(shading)]
  n <- sum(colalpha(shading) > 0)
  if (n < 1) {
    return(invisible())
  }
  warn_left_out(paste0(
    "Left out of the table in Excel: text background (",
    n,
    "), which Excel has no place for."
  ))
}

warn_layout_left_out <- function(x, where, autofit = FALSE) {
  if (!x$properties$layout %in% "autofit") {
    return(invisible())
  }
  lost <- character(0)
  if (autofit) {
    lost <- "autofit layout"
  }
  if (isTRUE(x$properties$width > 0)) {
    lost <- c(lost, sprintf("table width (%s)", format(x$properties$width)))
  }
  if (!length(lost)) {
    return(invisible())
  }
  hint <- if (autofit) {
    "Measure the widths of the columns with `autofit()`, or set them with `width()`."
  } else {
    "Set the widths of the columns with `width()`."
  }
  warn_left_out(
    paste0(
      "Left out of the table in ",
      where,
      ": ",
      paste(lost, collapse = " and "),
      ", which ",
      where,
      " has no place for."
    ),
    hint
  )
}

rows_keep_with_next <- function(x) {
  p <- as.data.table(information_data_paragraph(x))
  p[, list(keep = any(.SD$keep_with_next %in% TRUE)), by = c(".part", ".row_id")]
}

warn_height_left_out <- function(x, where, rules = c("atleast", "exact")) {
  hrule <- fortify_hrule(x)$hrule
  n <- sum(hrule %in% rules)
  if (n < 1) {
    return(invisible())
  }
  what <- if (identical(rules, "atleast")) "minimum row height" else "row height"
  warn_left_out(paste0(
    "Left out of the table in ",
    where,
    ": ",
    what,
    " (",
    n,
    "), which ",
    where,
    " has no place for."
  ))
}

warn_style_left_out <- function(
  x,
  where,
  lost = c("script fonts", "high ANSI font", "paragraph border",
           "paragraph shading", "tab stops", "indentation", "cell margins",
           "border style"),
  chunk_data = information_data_chunk(x)
) {
  asked <- character(0)
  if ("script fonts" %in% lost) {
    ch <- chunk_data
    d <- get_flextable_defaults()
    other <- function(f, default) {
      !is.na(f) & !is.na(ch$font.family) & f != ch$font.family & !f %in% default
    }
    if (any(other(ch$hansi.family, d$hansi.family) |
      other(ch$eastasia.family, d$eastasia.family) |
      other(ch$cs.family, d$cs.family))) {
      asked <- c(asked, "script fonts")
    }
  }
  if ("high ANSI font" %in% lost) {
    ch <- chunk_data
    d <- get_flextable_defaults()
    hansi <- ch$hansi.family
    if (any(!is.na(hansi) & !is.na(ch$font.family) & hansi != ch$font.family &
      !hansi %in% d$hansi.family)) {
      asked <- c(asked, "high ANSI font")
    }
  }
  p <- information_data_paragraph(x)
  if ("paragraph border" %in% lost) {
    w <- unlist(p[paste0("border.width.", c("top", "bottom", "left", "right"))])
    if (any(w > 0, na.rm = TRUE)) asked <- c(asked, "paragraph border")
  }
  if ("paragraph shading" %in% lost) {
    s <- p$shading.color[!is.na(p$shading.color)]
    if (length(s) && any(colalpha(s) > 0)) asked <- c(asked, "paragraph shading")
  }
  if ("tab stops" %in% lost && any(!is.na(p$tabs) & nzchar(p$tabs))) {
    asked <- c(asked, "tab stops")
  }
  if ("indentation" %in% lost) {
    ind <- c(p$first_line, p$hanging)
    if (any(!is.na(ind) & ind != 0)) asked <- c(asked, "indentation")
  }
  ce <- information_data_cell(x)
  if ("cell margins" %in% lost) {
    m <- unlist(ce[paste0("margin.", c("top", "bottom", "left", "right"))])
    if (any(m > 0, na.rm = TRUE)) asked <- c(asked, "cell margins")
  }
  if ("border style" %in% lost) {
    sides <- c("top", "bottom", "left", "right")
    st <- unlist(ce[paste0("border.style.", sides)])
    w <- unlist(ce[paste0("border.width.", sides)])
    if (any(w > 0 & !st %in% c("solid", "none"), na.rm = TRUE)) {
      asked <- c(asked, "border style")
    }
  }
  if (!length(asked)) {
    return(invisible())
  }
  warn_left_out(paste0(
    "Left out of the table in ",
    where,
    ": ",
    paste(asked, collapse = ", "),
    ", which ",
    where,
    " has no place for."
  ))
}

warn_tabs_not_left <- function(par_data, where) {
  off <- !is.na(par_data$tabs) & nzchar(par_data$tabs) &
    par_data$text.align %in% c("center", "right")
  if (!any(off)) {
    return(invisible())
  }
  warn_left_out(
    paste0(
      "Tab stops only align text in left-aligned cells in ", where,
      "; some cells with tab stops are centered or right-aligned."
    ),
    hint = "Use `align(align = \"left\")` on them."
  )
}

warn_left_out <- function(message, hint = NULL) {
  if (isFALSE(getOption("officer.left_out_warnings", TRUE))) {
    return(invisible())
  }
  if (!is.null(hint)) {
    names(hint) <- "i"
  }
  rlang::warn(
    c(
      message,
      hint,
      "i" = "Silence with `options(officer.left_out_warnings = FALSE)`."
    ),
    class = c("flextable_left_out", "officer_left_out")
  )
}

has_caption <- function(x) {
  has_it <- FALSE
  if (!is.null(x$caption$value)) {
    has_it <- TRUE
  }
  has_it
}

has_autonum <- function(x) {
  has_it <- FALSE
  if (!is.null(x$caption$autonum)) {
    has_it <- TRUE
  }
  has_it
}
process_caption_fp_par <- function(
  x,
  keep_with_next,
  page_break_before = FALSE
) {
  if (!is.null(x$caption$fp_p)) {
    fp_p <- x$caption$fp_p
    if (x$caption$align_with_table) {
      fp_p <- update(fp_p, text.align = x$properties$align)
    }
    fp_p <- update(fp_p, word_style = x$caption$word_stylename)
    if (keep_with_next) {
      fp_p <- update(fp_p, keep_with_next = TRUE)
    }
    if (page_break_before) {
      fp_p <- update(fp_p, page_break_before = TRUE)
    }
    x$caption$fp_p <- fp_p
  }
  x
}

caption_chunks_wml <- function(x) {
  if (!x$caption$simple_caption) {
    spans <- runs_as_wml(x, txt_data = x$caption$value)
    caption_chunks_str <- paste(spans$run_openxml, collapse = "")
  } else {
    caption_chunks_str <- paste0(
      "<w:r><w:t xml:space=\"preserve\">",
      htmlEscape(x$caption$value),
      "</w:t></w:r>"
    )
  }
  caption_chunks_str
}
caption_chunks_rtf <- function(x) {
  if (!x$caption$simple_caption) {
    spans <- runs_as_rtf(x, chunk_data = x$caption$value)
    caption_chunks_str <- paste(spans$txt, collapse = "")
  } else {
    caption_chunks_str <- x$caption$value
  }
  caption_chunks_str
}

caption_chunks_html <- function(x) {
  if (!x$caption$simple_caption) {
    caption_df <- x$caption$value
    caption_spans <- runs_as_html(x, chunk_data = caption_df)
    css <- attr(caption_spans, "css")
    caption_chunks_str <- paste0(caption_spans$span_tag, collapse = "")
  } else {
    css <- ""
    caption_chunks_str <- paste0(
      "<span>",
      htmlize(x$caption$value),
      "</span>"
    )
  }
  list(html = caption_chunks_str, css = css)
}

caption_chunks_typst <- function(x) {
  if (!x$caption$simple_caption) {
    runs <- runs_as_typst(x, chunk_data = x$caption$value)
    paste0(runs$span_tag, collapse = "")
  } else {
    gsub("\n", "#linebreak()", typst_escape(x$caption$value), fixed = TRUE)
  }
}

caption_default_typst <- function(x, topcaption = TRUE) {
  if (!has_caption(x)) {
    return(NULL)
  }
  autonum <- x$caption$autonum
  numbering <- if (has_autonum(x)) '"1"' else "none"
  supplement <- ""
  if (has_autonum(x) && !is.null(autonum$pre_label)) {
    supplement <- sprintf(", supplement: [%s]", typst_escape(trimws(autonum$pre_label)))
  }
  label <- ""
  if (!is.null(autonum$bookmark)) {
    label <- sprintf(" <%s>", autonum$bookmark)
  }
  list(
    open = sprintf(
      "#figure(kind: table, numbering: %s%s, caption: figure.caption(position: %s)[%s])[\n",
      numbering, supplement, if (topcaption) "top" else "bottom",
      caption_chunks_typst(x)
    ),
    close = paste0("]", label, "\n")
  )
}

caption_chunks_latex <- function(x) {
  if (!x$caption$simple_caption) {
    caption_str <- runs_as_latex(x = x, chunk_data = x$caption$value)
    caption_chunks_str <- paste(caption_str$txt, collapse = "")
    caption_chunks_str <- gsub(
      "\\linebreak ",
      "\\newline ",
      caption_chunks_str,
      fixed = TRUE
    )
  } else {
    caption_chunks_str <- sanitize_latex_str(x$caption$value)
    caption_chunks_str <- gsub(
      "\n",
      "\\newline ",
      caption_chunks_str,
      fixed = TRUE
    )
  }
  caption_chunks_str
}
