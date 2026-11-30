#' @title Scales
#' @name scales
#' @description Scales map data values to visual properties. Every scale is
#'   set with one function, `set_scale(<aesthetic>, <type>, ...)`, where the
#'   aesthetic is the channel (such as `"x"` or `"color"`) and the type is
#'   how values are mapped (such as `"log"` or `"time"`). [scale_color()],
#'   [scale_log()] and [scale_time()] are shortcuts for common cases.
#'
#'   Calls for the same aesthetic add up: each changes only the options it
#'   is given and keeps the rest (see [set_scale()]).
NULL

#' Define a scale for an aesthetic channel
#'
#' @description Sets how an aesthetic (an axis, or colour) maps data to the
#'   plot: its type, domain, colours, label, tick format and so on.
#'
#'   Calls for the same aesthetic add up. Each call changes only the options
#'   it is given and keeps the others from earlier calls; for an option given
#'   again, the last call wins. An option left out is never reset to its
#'   default, so `set_scale("y", reverse = TRUE)` followed by
#'   `set_scale("y", label = "Miles per gallon")` keeps the axis reversed. The
#'   shortcuts [scale_color()], [scale_log()] and [scale_time()] work the same
#'   way. To drop an option set earlier, give it again as `NULL` (for
#'   `domain`, `range`, `label`, `format` or `base`) or as its default.
#'
#' @param spec A glyph_spec
#' @param aesthetic Which channel: "x", "y", "color", "size", "shape", "alpha"
#' @param type Scale type: "linear", "log", "sqrt", "time", "ordinal",
#'   "band", "quantize", "threshold"
#' @param domain Explicit domain (data range). NULL for auto. A domain set
#'   here is used exactly as given, with no padding (`expand`) and no
#'   rounding (`nice`), so it is also how to start the value axis of a bar,
#'   area or histogram somewhere other than zero.
#' @param range Explicit output range. For `"color"`, the colours of the
#'   marks and the legend: a palette name (see [color_palettes()]; case
#'   doesn't matter) or a vector of colours, as R names (`"steelblue"`) or
#'   hex codes (`"#1b9e77"`), used in order and repeated if there are more
#'   categories than colours. Colour is always discrete: each category, or
#'   each distinct value of a numeric mapping, gets its own colour, in factor
#'   level order (sorted values otherwise). A sequential or diverging palette
#'   is sampled at that many evenly spaced colours. Continuous colour scales
#'   (a gradient with a colour bar) aren't supported yet.
#' @param nice Round domain to nice values (TRUE/FALSE). A `domain` set
#'   here is never rounded.
#' @param zero Force zero in domain (TRUE/FALSE). Bar, area and histogram
#'   marks always include zero on their value axis unless `domain` is set.
#' @param reverse `TRUE` flips a position axis (`"x"` or `"y"`): y runs
#'   from the top down, x from right to left. Brushing, zoom and selections
#'   work as usual.
#' @param label Axis/legend label (NULL for auto from column name)
#' @param format Format string for the tick labels of a position axis: a
#'   [d3-format](https://d3js.org/d3-format) specifier on a numeric axis,
#'   such as `",.0f"` (thousands separators, no decimals), `".1%"`
#'   (percentages) or `"$,.2f"` (dollars), or a
#'   [d3-time-format](https://d3js.org/d3-time-format) string on a date
#'   axis, such as `"%Y"` or `"%b %Y"`. `compile()` stops with an error for
#'   a numeric format that d3 can't read. Tooltips still show values as R
#'   prints them.
#' @param base Log base, used when \code{type = "log"} (default 10 if NULL)
#' @param expand Padding around the data on a position axis (`"x"` or
#'   `"y"`), as a fraction of the data's range added on each side before the
#'   axis is rounded to nice values, like ggplot2's default. The default,
#'   0.05, keeps points at the data's minimum and maximum off the axis lines.
#'   `0` turns padding off. On a log scale the padding is a fraction of the
#'   range in log space. It applies to quantitative and date axes, not to a
#'   `domain` set here, which is used as given. Bars, areas and histograms
#'   still start flush on the axis at zero, padded only at their other end.
#'   Faceted and composed panels that share an axis are padded alike, so
#'   they still line up.
#' @return Modified glyph_spec
#' @export
#'
#' @examples
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point(color = cyl) |>
#'   set_scale("y", "linear", zero = TRUE, label = "Miles per gallon") |>
#'   set_scale("color", "ordinal", range = "Set2")
#'
#' # A vector of colours, in order of the factor's levels.
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point(color = factor(cyl)) |>
#'   scale_color(c("#1b9e77", "#d95f02", "#7570b3"))
#'
#' # Tick formats: a thousands separator on y, dollars on x, and a reversed
#' # y axis.
#' glyph(mtcars, x = hp * 100, y = disp * 10) |>
#'   mark_point() |>
#'   set_scale("x", format = "$,.0f") |>
#'   set_scale("y", format = ",.0f", reverse = TRUE)
#'
#' # Years on a date axis.
#' econ <- data.frame(date = seq(as.Date("1970-01-01"), by = "month", length.out = 240),
#'                    rate = cumsum(rnorm(240)) / 100 + 0.05)
#' glyph(econ, x = date, y = rate) |>
#'   mark_line() |>
#'   set_scale("x", format = "%Y") |>
#'   set_scale("y", format = ".1%")
#'
#' # Calls add up: a label, then a palette, then a format, all kept.
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point(color = factor(cyl)) |>
#'   set_scale("color", label = "Cylinders") |>
#'   scale_color("Set2") |>
#'   set_scale("y", reverse = TRUE) |>
#'   set_scale("y", label = "Miles per gallon")
#'
#' # No padding: the axes end at the data's minimum and maximum.
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point() |>
#'   set_scale("x", expand = 0) |>
#'   set_scale("y", expand = 0)
set_scale <- function(spec, aesthetic, type = "auto",
                      domain = NULL, range = NULL,
                      nice = TRUE, zero = FALSE, reverse = FALSE,
                      label = NULL, format = NULL, base = NULL,
                      expand = 0.05) {
  stopifnot(inherits(spec, "glyph_spec"))
  if (!is.numeric(expand) || length(expand) != 1 || is.na(expand) ||
      !is.finite(expand) || expand < 0) {
    got <- if (is.numeric(expand) && length(expand) == 1) "It is {expand}." else "It is {.obj_type_friendly {expand}}."
    cli::cli_abort(c("{.arg expand} must be a single number, 0 or more.", x = got))
  }
  if (!is.logical(reverse) || length(reverse) != 1 || is.na(reverse)) {
    cli::cli_abort("{.arg reverse} must be {.code TRUE} or {.code FALSE}.")
  }
  if (!is.null(format) && (!is.character(format) || length(format) != 1 || is.na(format))) {
    cli::cli_abort("{.arg format} must be a single string, such as {.str ,.0f} or {.str %Y}.")
  }
  if (identical(aesthetic, "color") && !is.null(range)) range <- color_range(range)

  # Only the options the caller gave change the scale (#75); the others keep
  # what earlier calls set, or their defaults for a new scale.
  given <- c(type = !missing(type), domain = !missing(domain), range = !missing(range),
             nice = !missing(nice), zero = !missing(zero), reverse = !missing(reverse),
             label = !missing(label), format = !missing(format), base = !missing(base),
             expand = !missing(expand))
  values <- list(type = type, domain = domain, range = range, nice = nice, zero = zero,
                 reverse = reverse, label = label, format = format, base = base,
                 expand = expand)
  sc <- spec$scales[[aesthetic]] %||% list(
    aesthetic = aesthetic,
    type      = "auto",
    domain    = NULL,
    range     = NULL,
    nice      = TRUE,
    zero      = FALSE,
    reverse   = FALSE,
    label     = NULL,
    format    = NULL,
    base      = NULL,
    expand    = 0.05
  )
  sc[names(given)[given]] <- values[given]

  spec$scales[[aesthetic]] <- sc
  spec
}

# ---- Convenience wrappers (optional syntactic sugar) -------------------------

#' @describeIn scales Set color palette by name
#' @param spec A glyph_spec
#' @param palette A palette name, such as "Tableau10" (the default), "Set2",
#'   "Blues" or "Viridis" (see [color_palettes()]), or a vector of colours.
#'   Colour is always discrete; see `range` in [set_scale()]. Left out, the
#'   colour scale keeps the palette set by an earlier call.
#' @param ... Additional arguments passed to \code{set_scale()}
#' @return Modified \code{glyph_spec} object
#' @export
scale_color <- function(spec, palette = "Tableau10", ...) {
  # A palette left out keeps an earlier one (#75).
  if (missing(palette)) return(set_scale(spec, "color", ...))
  set_scale(spec, "color", range = palette, ...)
}

#' @describeIn scales Log-transform an axis
#' @param aesthetic Which channel: "x", "y", "color", "size", "shape", "alpha"
#' @param base Log base (default 10). Left out, the scale keeps a base set by
#'   an earlier call.
#' @return Modified \code{glyph_spec} object
#' @export
scale_log <- function(spec, aesthetic = "y", base = 10, ...) {
  # A base left out keeps an earlier one (#75).
  if (missing(base)) return(set_scale(spec, aesthetic, type = "log", ...))
  set_scale(spec, aesthetic, type = "log", base = base, ...)
}

#' @describeIn scales Time/date axis
#' @return Modified \code{glyph_spec} object
#' @export
scale_time <- function(spec, aesthetic = "x", ...) {
  set_scale(spec, aesthetic, type = "time", ...)
}

# ---- Colour palettes -----------------------------------------------------------

#' Colour palettes
#'
#' @description The palette names that [scale_color()] and
#'   `set_scale("color", range =)` accept, the d3 colour schemes:
#'   * `"categorical"`: distinct colours for categories, such as
#'     `"Tableau10"` (the default), `"Set2"` or `"Dark2"`. With more
#'     categories than colours, the colours repeat.
#'   * `"sequential"`: light to dark, for ordered categories, such as
#'     `"Blues"` or `"Viridis"`.
#'   * `"diverging"`: two hues either side of a neutral middle, such as
#'     `"RdBu"`.
#'
#'   A sequential or diverging palette is sampled at as many evenly spaced
#'   colours as there are categories. Names are matched without regard to
#'   case, so `"viridis"` works too.
#' @return A named list of character vectors: the palette names of each kind.
#' @export
#' @examples
#' color_palettes()
#'
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point(color = factor(gear)) |>
#'   scale_color("Dark2")
color_palettes <- function() {
  list(
    categorical = c("Tableau10", "Category10", "Observable10", "Accent", "Dark2",
                    "Paired", "Pastel1", "Pastel2", "Set1", "Set2", "Set3"),
    sequential  = c("Blues", "Greens", "Greys", "Oranges", "Purples", "Reds",
                    "BuGn", "BuPu", "GnBu", "OrRd", "PuBu", "PuBuGn", "PuRd",
                    "RdPu", "YlGn", "YlGnBu", "YlOrBr", "YlOrRd",
                    "Viridis", "Inferno", "Magma", "Plasma", "Cividis", "Turbo"),
    diverging   = c("BrBG", "PRGn", "PiYG", "PuOr", "RdBu", "RdGy", "RdYlBu",
                    "RdYlGn", "Spectral")
  )
}

# The colour range sent to the browser (#52): a palette name, as d3 spells
# it, or a vector of hex colours (an array even when there is one).
#' @noRd
color_range <- function(range, call = rlang::caller_env()) {
  palettes <- unlist(color_palettes(), use.names = FALSE)
  if (!is.character(range) || length(range) == 0 || anyNA(range)) {
    cli::cli_abort(c(
      "A colour {.arg range} must be a palette name or a vector of colours.",
      x = "It is {.obj_type_friendly {range}}."
    ), call = call)
  }
  if (length(range) == 1) {
    hit <- palettes[tolower(palettes) == tolower(range)]
    if (length(hit)) return(hit[[1]])
  }
  ok <- vapply(range, function(col) {
    !inherits(tryCatch(grDevices::col2rgb(col), error = function(e) e), "error")
  }, logical(1))
  if (!all(ok)) {
    bad <- range[!ok]
    if (length(range) == 1) {
      cli::cli_abort(c(
        "Unknown palette or colour {.val {bad}}.",
        i = "Palettes: {.val {palettes}}. See {.fn color_palettes}."
      ), call = call)
    }
    cli::cli_abort("Unknown colour{?s} {.val {bad}} in {.arg range}.", call = call)
  }
  rgba <- grDevices::col2rgb(range, alpha = TRUE)
  hex <- if (all(rgba["alpha", ] == 255)) {
    grDevices::rgb(rgba[1, ], rgba[2, ], rgba[3, ], maxColorValue = 255)
  } else {
    grDevices::rgb(rgba[1, ], rgba[2, ], rgba[3, ], rgba[4, ], maxColorValue = 255)
  }
  I(unname(hex))
}
