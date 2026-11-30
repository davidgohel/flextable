#' @title Split a flextable into pages by columns
#'
#' @description Split a flextable into a list of flextables whose columns
#' fit within a given width (in inches). This is useful for paginating
#' wide tables in Word or PowerPoint output.
#'
#' The widths of the columns are those of the table, as they are drawn: set
#' them before splitting (with [width()], [autofit()] or [fit_to_width()]).
#'
#' Merged cells are kept: a merge cut by a page is merged on each page, and
#' its content is shown on both sides.
#'
#' @template params_x
#' @param max_width Maximum width for each page (in inches by default).
#' @param rep_cols Columns to repeat on every page. Can be a character
#'   vector of column names or an integer vector of column positions.
#'   `NULL` (default) means no repetition. Repeated columns appear at
#'   the beginning of each page in the order specified.
#' @param unit Unit for `max_width`, one of `"in"`, `"cm"`, `"mm"`.
#' @return A list of flextable objects. If no splitting is needed, a
#' single-element list is returned.
#' @family table_structure
#' @examples
#' ft <- flextable(head(mtcars))
#' ft_pages <- split_columns(ft, max_width = 5)
#' length(ft_pages)
#' @export
split_columns <- function(x, max_width, rep_cols = NULL, unit = "in") {
  max_width <- convin(unit = unit, x = max_width)
  all_keys <- x$col_keys

  if (is.null(rep_cols)) {
    rep_keys <- character(0)
  } else {
    ref_part <- if (nrow_part(x, "header") > 0L) x$header else x$body
    # as_col_keys validates and resolves formulas/logicals/indices to names
    resolved <- as_col_keys(ref_part, j = rep_cols, blanks = character())
    # preserve user-specified order (as_col_keys reorders to dataset order)
    if (is.character(rep_cols)) {
      rep_keys <- rep_cols[rep_cols %in% resolved]
    } else if (is.numeric(rep_cols)) {
      rep_keys <- all_keys[rep_cols[
        rep_cols >= 1L & rep_cols <= length(all_keys)
      ]]
    } else {
      rep_keys <- resolved
    }
  }

  data_keys <- setdiff(all_keys, rep_keys)

  # the widths of the columns, as they are drawn
  widths <- dim(x)$widths
  names(widths) <- all_keys
  rep_width <- sum(widths[rep_keys])
  data_widths <- widths[data_keys]
  available <- max_width - rep_width

  if (available <= 0) {
    warning(
      "max_width is too small to fit the repeated columns, no pagination performed."
    )
    return(list(x))
  }

  # greedy packing
  pages <- list()
  current <- integer(0)
  current_sum <- 0
  for (k in seq_along(data_keys)) {
    if (current_sum + data_widths[k] > available && length(current) > 0L) {
      pages <- c(pages, list(current))
      current <- integer(0)
      current_sum <- 0
    }
    current <- c(current, k)
    current_sum <- current_sum + data_widths[k]
  }
  if (length(current) > 0L) {
    pages <- c(pages, list(current))
  }

  if (length(pages) <= 1L) {
    return(list(x))
  }

  lapply(pages, function(idx) {
    keep <- c(rep_keys, data_keys[idx])
    kept_at <- match(keep, all_keys)
    # merges of the kept cells, computed before the columns are deleted
    parts <- c("header", "body", "footer")
    parts <- parts[vapply(parts, function(pt) nrow_part(x, pt) > 0L, NA)]
    row_spans <- list()
    page <- x
    for (pt in parts) {
      cut <- cut_part_spans(x[[pt]], kept_at, by = "columns")
      row_spans[[pt]] <- cut$spans
      page[[pt]]$content <- cut$content
    }
    drop <- setdiff(all_keys, keep)
    if (length(drop) > 0L) {
      out <- delete_columns(page, j = drop)
    } else {
      out <- page
    }
    out$col_keys <- keep
    for (pt in parts) {
      out[[pt]] <- reorder_columns_part(out[[pt]], keep)
      out[[pt]]$spans$rows <- row_spans[[pt]]
      out[[pt]]$spans$columns <- x[[pt]]$spans$columns[, kept_at, drop = FALSE]
    }
    out
  })
}

# The spans of a merge, cut to the cells kept on a page: `spans` is a row of
# `spans$rows` (or a column of `spans$columns`), `kept_at` the positions kept,
# in their new order. Kept cells of a merge that stay side by side stay
# merged; a merge cut by the page gives one merge per side. `from` gives, for
# the first cell of a cut merge, the position of the cell that started the
# merge: its content has to be shown there.
cut_spans <- function(spans, kept_at) {
  head <- seq_along(spans)
  for (k in seq_along(spans)[-1L]) {
    if (spans[k] == 0L) {
      head[k] <- head[k - 1L]
    }
  }
  n <- length(kept_at)
  new_spans <- integer(n)
  from <- rep(NA_integer_, n)
  p <- 1L
  while (p <= n) {
    q <- p
    while (
      q < n &&
        kept_at[q + 1L] == kept_at[q] + 1L &&
        head[kept_at[q + 1L]] == head[kept_at[p]]
    ) {
      q <- q + 1L
    }
    new_spans[p] <- q - p + 1L
    if (q > p) {
      new_spans[seq(p + 1L, q)] <- 0L
    }
    if (head[kept_at[p]] != kept_at[p]) {
      from[p] <- head[kept_at[p]]
    }
    p <- q + 1L
  }
  list(spans = new_spans, from = from)
}

# Cut the merges of a part to the columns (`by = "columns"`) or the rows
# (`by = "rows"`) kept at `kept_at`. Returns the new spans of that direction,
# in the order of `kept_at`, and the content of the part where the first
# cell of each cut merge shows the content of the merge.
cut_part_spans <- function(part, kept_at, by = c("columns", "rows")) {
  by <- match.arg(by)
  content <- part$content
  if (by == "columns") {
    spans <- part$spans$rows
    new_spans <- matrix(1, nrow = nrow(spans), ncol = length(kept_at))
    for (r in seq_len(nrow(spans))) {
      cut <- cut_spans(spans[r, ], kept_at)
      new_spans[r, ] <- cut$spans
      for (p in which(!is.na(cut$from))) {
        content$data[[r, kept_at[p]]] <- content$data[[r, cut$from[p]]]
      }
    }
  } else {
    spans <- part$spans$columns
    new_spans <- matrix(1, nrow = length(kept_at), ncol = ncol(spans))
    for (j in seq_len(ncol(spans))) {
      cut <- cut_spans(spans[, j], kept_at)
      new_spans[, j] <- cut$spans
      for (p in which(!is.na(cut$from))) {
        content$data[[kept_at[p], j]] <- content$data[[cut$from[p], j]]
      }
    }
  }
  list(spans = new_spans, content = content)
}

# Put the columns of a part in the order of `keys`: their widths, spans,
# styles and content, which are stored by column, follow. A horizontal span
# broken by the new order (a repeated column moved out of a merged header)
# frees the spans of the part, as delete_columns() does.
reorder_columns_part <- function(x, keys) {
  idx <- match(keys, x$col_keys)
  x$colwidths <- x$colwidths[idx]
  x$spans$rows <- x$spans$rows[, idx, drop = FALSE]
  x$spans$columns <- x$spans$columns[, idx, drop = FALSE]
  for (st in c("cells", "pars", "text")) {
    for (property in names(x$styles[[st]])) {
      x$styles[[st]][[property]] <- reorder_col_fpstruct(
        x$styles[[st]][[property]],
        keys
      )
    }
  }
  x$content <- reorder_col_fpstruct(x$content, keys)
  x$col_keys <- keys
  if (!valid_row_spans(x$spans$rows)) {
    x <- span_free(x)
  }
  x
}

reorder_col_fpstruct <- function(x, keys) {
  x$data <- x$data[, keys, drop = FALSE]
  x$keys <- keys
  x
}

# TRUE when each horizontal span of `k` columns is followed by `k - 1`
# merged cells (0) in its row.
valid_row_spans <- function(spans) {
  for (i in seq_len(nrow(spans))) {
    row <- spans[i, ]
    j <- 1L
    while (j <= length(row)) {
      k <- row[j]
      if (k < 1L || j + k - 1L > length(row)) {
        return(FALSE)
      }
      if (k > 1L && any(row[seq(j + 1L, j + k - 1L)] != 0L)) {
        return(FALSE)
      }
      j <- j + k
    }
  }
  TRUE
}

#' @title Split a flextable into pages by rows
#'
#' @description Split a flextable into a list of flextables whose body
#' rows fit within a given height (in inches). Header and footer are
#' repeated on every page. An optional `group` argument keeps row groups
#' together (no page break inside a group).
#'
#' The height of a row is measured with its text wrapped at the widths of
#' the columns, as [gen_grob()] wraps it: set the widths before splitting
#' (with [width()], [autofit()] or [fit_to_width()]). The heights set with
#' [height()] are not used.
#'
#' Vertically merged cells are kept: a merge cut by a page is merged on each
#' page, and its content is shown on both sides.
#'
#' @note Footnotes are currently repeated on every page, even when
#' they reference rows that only appear on a specific page. This
#' limitation will be resolved in a future version when footnotes
#' are restructured to track their association with body rows.
#'
#' @template params_x
#' @param max_height Maximum height for each page, including
#' header and footer (in inches by default).
#' @param group Integer vector of body row indices that start a new group.
#' Rows belonging to the same group are kept together on a single page.
#' Default is `integer(0)` (no grouping, every row is independent).
#' `"keep_with_next"` reads the groups from the table: a row kept with the
#' next one, by [paginate()] or [keep_with_next()], is in the group of the
#' next row, as in 'Word'.
#' @param unit Unit for `max_height`, one of `"in"`, `"cm"`, `"mm"`.
#' @return A list of flextable objects. If no splitting is needed, a
#' single-element list is returned.
#' @family table_structure
#' @examples
#' ft <- flextable(iris)
#' ft_pages <- split_rows(ft, max_height = 3)
#' length(ft_pages)
#' @export
split_rows <- function(x, max_height, group = integer(0), unit = "in") {
  max_height <- convin(unit = unit, x = max_height)
  # heights with the text wrapped at the widths of the columns
  heights <- wrapped_row_heights(x)
  n_hdr <- nrow_part(x, "header")
  n_ftr <- nrow_part(x, "footer")
  n_body <- nrow_part(x, "body")

  hdr_height <- sum(heights[seq_len(n_hdr)])
  if (n_ftr > 0L) {
    ftr_height <- sum(heights[seq(n_hdr + n_body + 1L, length(heights))])
  } else {
    ftr_height <- 0
  }
  body_heights <- heights[seq(n_hdr + 1L, n_hdr + n_body)]
  available <- max_height - hdr_height - ftr_height

  if (available <= 0) {
    warning(
      "max_height is too small to fit header and footer, no pagination performed."
    )
    return(list(x))
  }

  if (is.character(group)) {
    if (!identical(group, "keep_with_next")) {
      stop(
        "group must be row indices or \"keep_with_next\".",
        call. = FALSE
      )
    }
    group <- keep_with_next_starts(x)
  }

  # Build groups from group starts (indices of group starts in body)
  if (length(group) > 0L) {
    if (is.unsorted(group, strictly = TRUE)) {
      stop(
        "group must be a strictly increasing vector of row indices.",
        call. = FALSE
      )
    }
    if (any(group < 1L | group > n_body)) {
      stop("group indices must be between 1 and ", n_body, ".", call. = FALSE)
    }
    group_ids <- findInterval(seq_len(n_body), group)
  } else {
    group_ids <- seq_len(n_body)
  }

  # Greedy packing of groups into pages
  pages <- list()
  current <- integer(0)
  current_height <- 0
  for (g in unique(group_ids)) {
    rows_in_group <- which(group_ids == g)
    group_height <- sum(body_heights[rows_in_group])
    if (current_height + group_height > available && length(current) > 0L) {
      pages <- c(pages, list(current))
      current <- integer(0)
      current_height <- 0
    }
    current <- c(current, rows_in_group)
    current_height <- current_height + group_height
  }
  if (length(current) > 0L) {
    pages <- c(pages, list(current))
  }

  if (length(pages) <= 1L) {
    return(list(x))
  }

  lapply(pages, function(keep_rows) {
    drop_rows <- setdiff(seq_len(n_body), keep_rows)
    if (length(drop_rows) < 1L) {
      return(x)
    }
    # vertical merges of the kept rows, computed before the rows are deleted
    cut <- cut_part_spans(x$body, keep_rows, by = "rows")
    page <- x
    page$body$content <- cut$content
    out <- delete_rows(page, i = drop_rows, part = "body")
    out$body$spans$columns <- cut$spans
    out$body$spans$rows <- x$body$spans$rows[keep_rows, , drop = FALSE]
    out
  })
}

#' @export
#' @title Split a flextable into pages by rows and columns
#' @description Split a flextable into a list of flextables that fit
#' within the given height and width constraints. Rows are split
#' first, then columns are split within each row page.
#'
#' This is a convenience wrapper around [split_rows()] and
#' [split_columns()].
#' @template params_x
#' @param max_width Maximum width per page (in inches by default).
#'   `NULL` means no column splitting.
#' @param max_height Maximum height per page, including header and
#'   footer (in inches by default). `NULL` means no row splitting.
#' @param rep_cols Columns to repeat on every horizontal page. Can be
#'   a character vector of column names, an integer vector of column
#'   positions, or `NULL` (default, no repetition).
#' @param group Integer vector of body row indices that start a new
#'   group, or `"keep_with_next"`, see [split_rows()]. Default is
#'   `integer(0)`.
#' @param unit Unit for `max_width` and `max_height`, one of
#'   `"in"`, `"cm"`, `"mm"`.
#' @return A list of flextable objects.
#' @family table_structure
#' @examples
#' ft <- flextable(iris)
#' ft_pages <- split_to_pages(ft, max_width = 4, max_height = 5)
#' length(ft_pages)
split_to_pages <- function(
  x,
  max_width = NULL,
  max_height = NULL,
  rep_cols = NULL,
  group = integer(0),
  unit = "in"
) {
  ft_list <- list(x)

  if (!is.null(max_height)) {
    ft_list <- split_rows(
      x,
      max_height = max_height,
      group = group,
      unit = unit
    )
  }

  if (!is.null(max_width)) {
    ft_list <- unlist(
      lapply(
        ft_list,
        split_columns,
        max_width = max_width,
        rep_cols = rep_cols,
        unit = unit
      ),
      recursive = FALSE
    )
  }

  ft_list
}

# The first rows of the groups of rows kept together in the body: a row
# whose paragraphs are kept with the next row (keep_with_next(), paginate())
# is in the group of the next row.
keep_with_next_starts <- function(x) {
  n_body <- nrow_part(x, "body")
  if (n_body < 1L) {
    return(integer(0))
  }
  kwn <- x$body$styles$pars$keep_with_next$data
  keep <- apply(kwn, 1, function(row) any(row %in% TRUE))
  c(1L, which(!keep[-n_body]) + 1L)
}
