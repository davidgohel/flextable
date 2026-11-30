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
#' @param group Groups of columns kept together on a page. `integer(0)`
#'   (default) means no groups. The columns that start a group, as names or
#'   positions, or `"header"` to read the groups in the merged cells of the
#'   header: the columns under a merged cell are kept together. The groups
#'   of the header are nested, one level per header row; a header row that
#'   merges all the columns does not make a group. The repeated columns
#'   (`rep_cols`) are not part of the groups.
#' @param oversized What to do with a group of columns wider than the page:
#'   `NULL` (default) keeps it whole on its own page, wider than
#'   `max_width`, and warns once for all such groups; `"keep"` does the same
#'   without warning; `"split"` cuts these groups along the groups of the
#'   next header row, then between their columns. A single column wider
#'   than the page cannot be cut: it is kept and a warning is given, except
#'   with `"keep"`; make it narrower with [width()].
#' @return A list of flextable objects. If no splitting is needed, a
#' single-element list is returned.
#' @family table_structure
#' @examples
#' ft <- flextable(head(mtcars))
#' ft_pages <- split_columns(ft, max_width = 5)
#' length(ft_pages)
#'
#' # keep the columns of a merged header together
#' ft <- add_header_row(
#'   ft,
#'   values = c("", "Engine", "Performance", "Drivetrain"),
#'   colwidths = c(1, 3, 3, 4)
#' )
#' ft_pages <- split_columns(ft, max_width = 5, group = "header")
#' lapply(ft_pages, function(x) x$col_keys)
#' @export
split_columns <- function(
  x,
  max_width,
  rep_cols = NULL,
  unit = "in",
  group = integer(0),
  oversized = NULL
) {
  oversized <- check_oversized(oversized)
  max_width <- convin(unit = unit, x = max_width)
  all_keys <- x$col_keys
  cols <- column_measures(x, rep_cols, group)
  rep_keys <- cols$rep_keys
  data_keys <- cols$data_keys
  data_widths <- cols$widths
  available <- max_width - cols$fixed

  if (available <= 0) {
    warning(
      "max_width is too small to fit the repeated columns, no pagination performed."
    )
    return(list(x))
  }

  packed <- pack_pages(
    sizes = data_widths,
    levels = cols$levels,
    available = available,
    oversized = oversized
  )
  warn_oversized(
    packed,
    labels = data_keys,
    what = "column",
    dimension = "wide",
    unit = unit,
    available_note = if (length(rep_keys)) " after the repeated columns" else ""
  )
  pages <- packed$pages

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
  head <- span_heads(spans)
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
#' header and footer (in inches by default). Two values give the height of
#' the first page, then of the next ones: the first page often shares its
#' space with a title.
#' @param group Integer vector of body row indices that start a new group.
#' Rows belonging to the same group are kept together on a single page.
#' Default is `integer(0)` (no grouping, every row is independent).
#' `"keep_with_next"` reads the groups from the table: a row kept with the
#' next one, by [paginate()] or [keep_with_next()], is in the group of the
#' next row, as in 'Word'.
#' @param unit Unit for `max_height`, one of `"in"`, `"cm"`, `"mm"`.
#' @param oversized What to do with a group of rows higher than the page:
#'   `NULL` (default) keeps it on its own page, higher than `max_height`,
#'   and warns once for all such groups; `"keep"` does the same without
#'   warning; `"split"` cuts these groups between their rows, the other
#'   groups being kept whole. A single row higher than the page cannot be
#'   cut: it is kept and a warning is given, except with `"keep"`.
#' @return A list of flextable objects. If no splitting is needed, a
#' single-element list is returned.
#' @family table_structure
#' @examples
#' ft <- flextable(iris)
#' ft_pages <- split_rows(ft, max_height = 3)
#' length(ft_pages)
#' @export
split_rows <- function(
  x,
  max_height,
  group = integer(0),
  unit = "in",
  oversized = NULL
) {
  oversized <- check_oversized(oversized)
  if (
    !is.numeric(max_height) ||
      !length(max_height) %in% 1:2 ||
      anyNA(max_height)
  ) {
    stop("max_height must be one or two numbers.", call. = FALSE)
  }
  max_height <- convin(unit = unit, x = max_height)
  n_body <- nrow_part(x, "body")
  rows <- row_measures(x, group)
  body_heights <- rows$heights
  group_ids <- rows$group_ids
  # the room for the body on the first page, then on the next ones
  available <- max_height - rows$fixed

  if (any(available <= 0)) {
    warning(
      "max_height is too small to fit header and footer, no pagination performed."
    )
    return(list(x))
  }

  packed <- pack_pages(
    sizes = body_heights,
    levels = list(group_ids),
    available = available,
    oversized = oversized
  )
  warn_oversized(
    packed,
    labels = as.character(seq_len(n_body)),
    what = "row",
    dimension = "high",
    unit = unit
  )
  pages <- packed$pages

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
#'   footer (in inches by default), or two values for the first page and
#'   the next ones, see [split_rows()]. `NULL` means no row splitting.
#' @param rep_cols Columns to repeat on every horizontal page. Can be
#'   a character vector of column names, an integer vector of column
#'   positions, or `NULL` (default, no repetition).
#' @param group Integer vector of body row indices that start a new
#'   group, or `"keep_with_next"`, see [split_rows()]. Default is
#'   `integer(0)`.
#' @param group_cols Groups of columns kept together on a page: the
#'   columns that start a group, or `"header"`, see [split_columns()].
#'   Default is `integer(0)`.
#' @param unit Unit for `max_width` and `max_height`, one of
#'   `"in"`, `"cm"`, `"mm"`.
#' @param oversized What to do with a group of rows higher than the page,
#'   or a column wider than the page, see [split_rows()] and
#'   [split_columns()].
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
  unit = "in",
  group_cols = integer(0),
  oversized = NULL
) {
  ft_list <- list(x)

  if (!is.null(max_height)) {
    ft_list <- split_rows(
      x,
      max_height = max_height,
      group = group,
      unit = unit,
      oversized = oversized
    )
  }

  if (!is.null(max_width)) {
    ft_list <- unlist(
      lapply(
        ft_list,
        split_columns,
        max_width = max_width,
        rep_cols = rep_cols,
        unit = unit,
        group = group_cols,
        oversized = oversized
      ),
      recursive = FALSE
    )
  }

  ft_list
}

#' @export
#' @title Sizes of the groups of a table split into pages
#' @description Measure what [split_rows()], [split_columns()] and
#' [split_to_pages()] pack into pages: the height of each group of rows,
#' the width of each group of columns, and what is repeated on every page.
#' A program can compare them with the room of its pages and choose, before
#' splitting, to keep or cut the groups that do not fit (`oversized`), or
#' to group the rows or columns differently.
#'
#' The sizes are measured as the splitting functions measure them: the
#' heights with the text wrapped at the widths of the columns, the widths
#' of the columns as they are drawn.
#' @template params_x
#' @param group Groups of rows, as in [split_rows()]: body row indices
#'   that start a group, or `"keep_with_next"`. Default is `integer(0)`,
#'   every row is a group.
#' @param group_cols Groups of columns, as `group` in [split_columns()]:
#'   the columns that start a group, or `"header"`. Default is
#'   `integer(0)`, every column is a group. With `"header"`, the groups are
#'   those of the first level, the largest.
#' @param rep_cols Columns repeated on every page, as in [split_columns()].
#' @param unit Unit of the sizes, one of `"in"`, `"cm"`, `"mm"`.
#' @return A list:
#' - `rows`: a data.frame with one row per group of rows, the first and
#'   last body rows of the group (`first`, `last`) and its `height`;
#' - `columns`: a data.frame with one row per group of columns, without
#'   the repeated columns, the keys of its first and last columns (`first`,
#'   `last`) and its `width`;
#' - `fixed_height`: the height of the header and the footer, repeated on
#'   every page;
#' - `fixed_width`: the width of the repeated columns.
#'
#' The room of a page for the groups of rows is its height minus
#' `fixed_height`, for the groups of columns its width minus `fixed_width`.
#' @family table_structure
#' @examples
#' ft <- flextable(iris[c(1:4, 51:54, 101:104), ])
#' ft <- paginate(ft, group = "Species", group_def = "rle")
#' sizes <- split_sizes(ft, group = "keep_with_next")
#' sizes$rows
#' # the groups that would not fit a page 2 inches high
#' sizes$rows[sizes$rows$height > 2 - sizes$fixed_height, ]
split_sizes <- function(
  x,
  group = integer(0),
  group_cols = integer(0),
  rep_cols = NULL,
  unit = "in"
) {
  to_unit <- function(z) convmeters(unit = unit, x = z)
  rows <- row_measures(x, group)
  cols <- column_measures(x, rep_cols, group_cols)

  row_groups <- unique(rows$group_ids)
  row_first <- match(row_groups, rows$group_ids)
  row_last <- length(rows$group_ids) + 1L -
    match(row_groups, rev(rows$group_ids))
  row_sizes <- vapply(
    row_groups,
    function(g) sum(rows$heights[rows$group_ids == g]),
    0
  )

  col_ids <- if (length(cols$levels)) {
    cols$levels[[1L]]
  } else {
    seq_along(cols$data_keys)
  }
  col_groups <- unique(col_ids)
  col_first <- match(col_groups, col_ids)
  col_last <- length(col_ids) + 1L - match(col_groups, rev(col_ids))
  col_sizes <- vapply(
    col_groups,
    function(g) sum(cols$widths[col_ids == g]),
    0
  )

  list(
    rows = data.frame(
      first = row_first,
      last = row_last,
      height = to_unit(row_sizes)
    ),
    columns = data.frame(
      first = cols$data_keys[col_first],
      last = cols$data_keys[col_last],
      width = to_unit(unname(col_sizes))
    ),
    fixed_height = to_unit(rows$fixed),
    fixed_width = to_unit(cols$fixed)
  )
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

check_oversized <- function(oversized) {
  if (is.null(oversized)) {
    return(NULL)
  }
  if (!is.character(oversized) || length(oversized) != 1L ||
    !oversized %in% c("keep", "split")) {
    stop("oversized must be NULL, \"keep\" or \"split\".", call. = FALSE)
  }
  oversized
}

# Pack the units of a table (rows or columns, of sizes `sizes`) into pages,
# without cutting the groups. `levels` lists the groups from the largest to
# the smallest, each a vector of group ids, one per unit, nested in the
# groups of the level before; the units themselves are the last level.
# `available` is the room of the first page, then of the next ones (one or
# two values). A group larger than an empty page is kept whole on its own
# page, or, when `oversized` is "split", cut along the groups of the next
# level. Returns the pages (unit indices) and the groups larger than a page
# that were kept whole.
pack_pages <- function(sizes, levels, available, oversized = NULL) {
  levels <- c(levels, list(seq_along(sizes)))
  room <- function(page) available[[min(page, length(available))]]
  pages <- list()
  current <- integer(0)
  current_size <- 0
  too_large <- list()
  close_page <- function() {
    pages[[length(pages) + 1L]] <<- current
    current <<- integer(0)
    current_size <<- 0
  }
  # the room of an empty page for a group that does not fit the current one
  start_room <- function() {
    room(length(pages) + if (length(current) > 0L) 2L else 1L)
  }
  place <- function(units, size) {
    if (length(current) > 0L && current_size + size > room(length(pages) + 1L)) {
      close_page()
    }
    current <<- c(current, units)
    current_size <<- current_size + size
  }
  place_group <- function(units, level) {
    size <- sum(sizes[units])
    if (size <= start_room()) {
      place(units, size)
      return(invisible())
    }
    can_cut <- identical(oversized, "split") && level < length(levels)
    if (can_cut) {
      sub_ids <- levels[[level + 1L]][units]
      can_cut <- length(unique(sub_ids)) > 1L
    }
    if (can_cut) {
      for (g in unique(sub_ids)) {
        place_group(units[sub_ids == g], level + 1L)
      }
      return(invisible())
    }
    if (!identical(oversized, "keep")) {
      too_large[[length(too_large) + 1L]] <<- list(
        units = units,
        size = size,
        room = start_room()
      )
    }
    if (length(current) > 0L) {
      close_page()
    }
    place(units, size)
    invisible()
  }
  for (g in unique(levels[[1L]])) {
    place_group(which(levels[[1L]] == g), 1L)
  }
  if (length(current) > 0L) {
    close_page()
  }
  list(pages = pages, too_large = too_large)
}

# One warning for all the groups larger than a page.
warn_oversized <- function(
  packed,
  labels,
  what,
  dimension,
  unit,
  available_note = ""
) {
  items <- packed$too_large
  if (length(items) < 1L) {
    return(invisible())
  }
  fmt_size <- function(z) {
    sprintf("%.2f %s", convmeters(unit = unit, x = z), unit)
  }
  desc <- vapply(items, function(it) {
    u <- it$units
    where <- if (length(u) > 1L) {
      sprintf("%ss %s to %s", what, labels[u[1]], labels[u[length(u)]])
    } else {
      sprintf("%s %s", what, labels[u])
    }
    sprintf("%s, %s for %s", where, fmt_size(it$size), fmt_size(it$room))
  }, "")
  shown <- utils::head(desc, 5L)
  if (length(desc) > 5L) {
    shown <- c(shown, sprintf("and %d more", length(desc) - 5L))
  }
  warning(
    sprintf(
      "%ss too %s for the page%s, kept whole: %s.",
      toupper_first(what),
      dimension,
      available_note,
      paste(shown, collapse = "; ")
    ),
    call. = FALSE
  )
  invisible()
}

toupper_first <- function(x) {
  paste0(toupper(substr(x, 1L, 1L)), substr(x, 2L, nchar(x)))
}

# For each cell of a row of spans (or a column), the position of the cell
# that starts its merge.
span_heads <- function(spans) {
  head <- seq_along(spans)
  for (k in seq_along(spans)[-1L]) {
    if (spans[k] == 0L) {
      head[k] <- head[k - 1L]
    }
  }
  head
}

# The levels of groups of the columns `data_keys`, for pack_pages(): from
# the columns that start a group, or from the merged cells of the header,
# one level per header row, each nested in the level before.
column_group_levels <- function(x, group, data_keys) {
  all_keys <- x$col_keys
  if (length(group) < 1L || length(data_keys) < 1L) {
    return(list())
  }
  if (identical(group, "header")) {
    if (nrow_part(x, "header") < 1L) {
      return(list())
    }
    spans <- x$header$spans$rows
    at <- match(data_keys, all_keys)
    levels <- list()
    previous <- rep(1L, length(at))
    for (r in seq_len(nrow(spans))) {
      ids <- paste(previous, span_heads(spans[r, ])[at])
      refined <- match(ids, unique(ids))
      # a row that adds no group (or merges all the columns) adds no level
      if (length(unique(refined)) > length(unique(previous))) {
        levels[[length(levels) + 1L]] <- refined
        previous <- refined
      }
    }
    return(levels)
  }
  if (is.character(group)) {
    unknown <- setdiff(group, all_keys)
    if (length(unknown) > 0L) {
      stop(
        "group: unknown column(s) ",
        paste0("`", unknown, "`", collapse = ", "),
        ".",
        call. = FALSE
      )
    }
    start_keys <- group
  } else if (is.numeric(group)) {
    if (any(group < 1L | group > length(all_keys))) {
      stop(
        "group indices must be between 1 and ",
        length(all_keys),
        ".",
        call. = FALSE
      )
    }
    start_keys <- all_keys[group]
  } else {
    stop(
      "group must be column names, column positions or \"header\".",
      call. = FALSE
    )
  }
  starts <- data_keys %in% start_keys
  starts[1L] <- TRUE
  list(cumsum(starts))
}

# The heights of the body rows (text wrapped at the widths of the columns),
# the height repeated on each page (header and footer) and the group of
# each body row.
row_measures <- function(x, group) {
  heights <- wrapped_row_heights(x)
  n_hdr <- nrow_part(x, "header")
  n_body <- nrow_part(x, "body")
  body_at <- seq_len(n_body) + n_hdr
  if (is.character(group)) {
    if (!identical(group, "keep_with_next")) {
      stop(
        "group must be row indices or \"keep_with_next\".",
        call. = FALSE
      )
    }
    group <- keep_with_next_starts(x)
  }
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
  list(
    heights = heights[body_at],
    fixed = sum(heights) - sum(heights[body_at]),
    group_ids = group_ids
  )
}

# The repeated columns, in their order, the other columns, their widths (as
# drawn), the width repeated on each page and the levels of groups of the
# other columns.
column_measures <- function(x, rep_cols, group) {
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
  widths <- dim(x)$widths
  names(widths) <- all_keys
  list(
    rep_keys = rep_keys,
    data_keys = data_keys,
    widths = widths[data_keys],
    fixed = sum(widths[rep_keys]),
    levels = column_group_levels(x, group, data_keys)
  )
}
