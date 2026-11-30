#' @title Scales
#' @name scales
#' @description Scales map data values to visual properties. Every scale is
#'   set with one function, `set_scale(<aesthetic>, <type>, ...)`, where the
#'   aesthetic is the channel (such as `"x"` or `"color"`) and the type is
#'   how values are mapped (such as `"log"` or `"time"`). [scale_color()],
#'   [scale_log()] and [scale_time()] are shortcuts for common cases.
NULL

#' Define a scale for an aesthetic channel
#'
#' @param spec A glyph_spec
#' @param aesthetic Which channel: "x", "y", "color", "size", "shape", "alpha"
#' @param type Scale type: "linear", "log", "sqrt", "time", "ordinal",
#'   "band", "quantize", "threshold"
#' @param domain Explicit domain (data range). NULL for auto. A domain set
#'   here is used exactly as given, with no padding (`expand`) and no
#'   rounding (`nice`), so it is also how to start the value axis of a bar,
#'   area or histogram somewhere other than zero.
#' @param range Explicit output range. For color: a palette name or vector.
#' @param nice Round domain to nice values (TRUE/FALSE). A `domain` set
#'   here is never rounded.
#' @param zero Force zero in domain (TRUE/FALSE). Bar, area and histogram
#'   marks always include zero on their value axis unless `domain` is set.
#' @param reverse Reverse the scale
#' @param label Axis/legend label (NULL for auto from column name)
#' @param format Format string for tick labels (e.g. "$.2f", "%b %Y")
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

  sc <- list(
    aesthetic = aesthetic,
    type      = type,
    domain    = domain,
    range     = range,
    nice      = nice,
    zero      = zero,
    reverse   = reverse,
    label     = label,
    format    = format,
    base      = base,
    expand    = expand
  )

  spec$scales[[aesthetic]] <- sc
  spec
}

# ---- Convenience wrappers (optional syntactic sugar) -------------------------

#' @describeIn scales Set color palette by name
#' @param spec A glyph_spec
#' @param palette A named palette: "viridis", "Set2", "Tableau10", "Blues", etc.
#' @param ... Additional arguments passed to \code{set_scale()}
#' @return Modified \code{glyph_spec} object
#' @export
scale_color <- function(spec, palette = "Tableau10", ...) {
  set_scale(spec, "color", range = palette, ...)
}

#' @describeIn scales Log-transform an axis
#' @param aesthetic Which channel: "x", "y", "color", "size", "shape", "alpha"
#' @param base Log base (default 10)
#' @return Modified \code{glyph_spec} object
#' @export
scale_log <- function(spec, aesthetic = "y", base = 10, ...) {
  set_scale(spec, aesthetic, type = "log", base = base, ...)
}

#' @describeIn scales Time/date axis
#' @return Modified \code{glyph_spec} object
#' @export
scale_time <- function(spec, aesthetic = "x", ...) {
  set_scale(spec, aesthetic, type = "time", ...)
}
