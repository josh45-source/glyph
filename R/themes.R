#' @title Token-Based Theming
#' @name theming
#' @description A theme is set with design tokens: a small set of named
#'   values (font, colours, spacing, sizes) that cascade through the whole
#'   plot, much like CSS custom properties.
#'
#' @details
#' Tokens cascade: setting `bg` changes the background, but also automatically
#' adjusts text color for contrast, grid line opacity, and tooltip styling.
#' You override only what you want; everything else adapts.
NULL

#' Set theme tokens
#'
#' @description Sets the plot's design tokens: fonts, colours, grid, border,
#'   padding and facet strips.
#'
#'   Calls combine in order, and for each token the last call wins. A
#'   `preset` sets every token, so it replaces tokens set by earlier calls;
#'   tokens named in the same call as the preset, or in later calls, override
#'   it. `theme_tokens()` never changes the title, subtitle or caption set
#'   with [titles()], whichever is called first.
#'
#' @param spec A glyph_spec
#' @param preset A named preset: "light" (default), "dark", "minimal",
#'   "publication", "presentation". Presets set all tokens to coherent defaults.
#' @param font Font family for all text
#' @param font_size Base font size in px (axis labels scale relative to this)
#' @param bg Background color
#' @param fg Primary text/axis color
#' @param accent Primary accent color (used for single-series marks)
#' @param grid Grid line visibility: TRUE, FALSE, "x", "y"
#' @param border Plot border: `TRUE` draws a line around the plot area (each
#'   panel's, in a facet grid) in the `fg` colour; `FALSE` draws none. The
#'   `publication` preset sets it.
#' @param padding Padding around the plot area in px: the least room left on
#'   each side. A side gets more when it needs it, to fit the tick labels and
#'   axis title on the left and bottom, the title and subtitle on top, and the
#'   caption at the bottom.
#' @param title_size Title font size multiplier (relative to font_size)
#' @param legend Where the colour legend goes: `"right"` (the default),
#'   `"bottom"`, or `"none"` for no legend. A plot that maps colour draws
#'   one, titled with the colour scale's label (the mapping, or
#'   `set_scale("color", label =)`), with an entry for each colour in factor
#'   level order. The plot area makes room for it: on the right, entries
#'   stack in as many columns as they need; at the bottom, they flow in rows
#'   under the x axis. Long labels are cut short with an ellipsis and shown
#'   in full on hover. A facet grid has one legend for all its panels; an
#'   [inset()] plot, too small for one, has none. With
#'   `selection(type = "legend")`, clicking an entry filters by it, and the
#'   legend is drawn (on the right) even with `"none"`.
#' @param strip_size Font size of facet strip labels in px. Follows
#'   `font_size` (at 0.9 of it) unless set.
#' @param strip_weight Font weight of facet strip labels: "normal", "bold",
#'   or a number from 100 to 900.
#' @param strip_fg Text colour of facet strip labels. Follows `fg` unless
#'   set.
#' @param strip_bg Background colour of facet strips, or "transparent".
#'   Follows `bg` (a shade towards `fg`) unless set.
#' @return Modified glyph_spec
#' @export
#'
#' @examples
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point() |>
#'   theme_tokens(preset = "dark")
#'
#' # The last call wins: a dark preset with a border, then a larger font.
#' # The preset keeps the titles set before it.
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point() |>
#'   titles(title = "Motor Trend Cars", caption = "Source: mtcars") |>
#'   theme_tokens(border = TRUE) |>         # replaced by the preset below
#'   theme_tokens(preset = "dark", border = TRUE) |>
#'   theme_tokens(font_size = 14)
#'
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point() |>
#'   theme_tokens(font = "IBM Plex Sans", bg = "#fafafa", grid = "y")
#'
#' # The colour legend under the plot, or none at all.
#' p <- glyph(mtcars, x = wt, y = mpg) |> mark_point(color = factor(cyl))
#' p |> theme_tokens(legend = "bottom")
#' p |> theme_tokens(legend = "none")
#'
#' # Facet strips: larger, normal-weight labels on a pale blue strip.
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point() |>
#'   facet(rows = cyl, cols = gear) |>
#'   theme_tokens(strip_size = 13, strip_weight = "normal", strip_bg = "#e8eef8")
theme_tokens <- function(spec,
                         preset = NULL,
                         font = NULL,
                         font_size = NULL,
                         bg = NULL,
                         fg = NULL,
                         accent = NULL,
                         grid = NULL,
                         border = NULL,
                         padding = NULL,
                         title_size = NULL,
                         legend = NULL,
                         strip_size = NULL,
                         strip_weight = NULL,
                         strip_fg = NULL,
                         strip_bg = NULL) {
  stopifnot(inherits(spec, "glyph_spec"))
  if (!is.null(strip_weight) && !(
    (is.character(strip_weight) && length(strip_weight) == 1 && strip_weight %in% c("normal", "bold")) ||
    (is.numeric(strip_weight) && length(strip_weight) == 1 && strip_weight >= 100 && strip_weight <= 900))) {
    cli::cli_abort('{.arg strip_weight} must be "normal", "bold", or a number from 100 to 900.')
  }
  if (!is.null(legend) && !(is.character(legend) && length(legend) == 1 &&
                            legend %in% c("right", "bottom", "none"))) {
    cli::cli_abort('{.arg legend} must be "right", "bottom" or "none".')
  }

  # Start from preset if given. It sets every token but never the title,
  # subtitle or caption, which belong to titles() (#69).
  if (!is.null(preset)) {
    preset <- match.arg(preset, c("light", "dark", "minimal",
                                   "publication", "presentation"))
    old <- spec$theme
    spec$theme <- get_preset(preset)
    for (nm in c("title", "subtitle", "caption")) {
      if (!is.null(old[[nm]])) spec$theme[[nm]] <- old[[nm]]
    }
  }

  # Override individual tokens
  overrides <- list(
    font       = font,
    font_size  = font_size,
    bg         = bg,
    fg         = fg,
    accent     = accent,
    grid       = grid,
    border     = border,
    padding    = padding,
    title_size = title_size,
    legend     = legend,
    strip_size   = strip_size,
    strip_weight = strip_weight,
    strip_fg     = strip_fg,
    strip_bg     = strip_bg
  )
  overrides <- Filter(Negate(is.null), overrides)

  spec$theme <- utils::modifyList(spec$theme, overrides)

  # Auto-derive contrast color if bg changed but fg didn't

  if (!is.null(bg) && is.null(fg)) {
    spec$theme$fg <- auto_contrast(bg)
  }
  # Strips follow the text size and colours unless set themselves.
  if (!is.null(font_size) && is.null(strip_size)) {
    spec$theme$strip_size <- round(font_size * 0.9)
  }
  if ((!is.null(fg) || !is.null(bg)) && is.null(strip_fg)) {
    spec$theme$strip_fg <- spec$theme$fg
  }
  if (!is.null(bg) && is.null(strip_bg)) {
    spec$theme$strip_bg <- strip_shade(bg, spec$theme$fg)
  }

  spec
}

#' Add a title, subtitle, or caption
#'
#' @description The title and subtitle are centred above the plot and the
#'   caption sits at its bottom right, under the right edge of the plot
#'   area. The subtitle and caption are drawn smaller than the title, and the
#'   plot area shrinks to make room for all three. A facet grid has them once,
#'   around the whole grid.
#' @param spec A glyph_spec
#' @param title Main title
#' @param subtitle Subtitle (below title)
#' @param caption Caption (bottom of plot, for source attribution)
#' @return Modified \code{glyph_spec} object with updated title metadata
#' @export
#' @examples
#' glyph(mtcars, x = wt, y = mpg) |>
#'   mark_point() |>
#'   titles(title = "Motor Trend Cars", subtitle = "Weight vs fuel efficiency",
#'          caption = "Source: mtcars")
titles <- function(spec, title = NULL, subtitle = NULL, caption = NULL) {
  stopifnot(inherits(spec, "glyph_spec"))
  if (!is.null(title))    spec$theme$title    <- title
  if (!is.null(subtitle)) spec$theme$subtitle <- subtitle
  if (!is.null(caption))  spec$theme$caption  <- caption
  spec
}

# ---- Presets -----------------------------------------------------------------

#' @noRd
default_theme_tokens <- function() {
  list(
    font       = "system-ui, -apple-system, sans-serif",
    font_size  = 12,
    bg         = "#ffffff",
    fg         = "#333333",
    accent     = "#4269d0",
    grid       = TRUE,
    grid_color = "#e5e5e5",
    border     = FALSE,
    padding    = 40,
    title_size = 1.4,
    legend     = "right",
    strip_size   = 11,
    strip_weight = 600,
    strip_fg     = "#333333",
    strip_bg     = "#f0f0f0",
    title      = NULL,
    subtitle   = NULL,
    caption    = NULL
  )
}

#' @noRd
get_preset <- function(name) {
  presets <- list(
    light = default_theme_tokens(),
    dark = utils::modifyList(default_theme_tokens(), list(
      bg = "#1a1a2e", fg = "#e0e0e0", grid_color = "#2a2a4a", accent = "#6ec6ff",
      strip_fg = "#e0e0e0", strip_bg = "#2a2a4a"
    )),
    minimal = utils::modifyList(default_theme_tokens(), list(
      grid = "y", border = FALSE, grid_color = "#f0f0f0",
      strip_bg = "transparent"
    )),
    publication = utils::modifyList(default_theme_tokens(), list(
      font = "Palatino, Georgia, serif", border = TRUE, grid = FALSE,
      strip_weight = "normal", strip_bg = "#e5e5e5"
    )),
    presentation = utils::modifyList(default_theme_tokens(), list(
      font_size = 18, title_size = 1.6, padding = 60,
      strip_size = 16
    ))
  )
  presets[[name]]
}

# A strip background for `bg`: 8% of the way from `bg` to `fg`.
#' @noRd
strip_shade <- function(bg, fg) {
  if (identical(bg, "transparent")) return("transparent")
  rgb <- grDevices::col2rgb(c(bg, fg))
  mixed <- rgb[, 1] + (rgb[, 2] - rgb[, 1]) * 0.08
  grDevices::rgb(mixed[1], mixed[2], mixed[3], maxColorValue = 255)
}

#' @noRd
auto_contrast <- function(bg) {
  # Simple luminance check
  rgb <- grDevices::col2rgb(bg)
  luminance <- (0.299 * rgb[1] + 0.587 * rgb[2] + 0.114 * rgb[3]) / 255
  if (luminance > 0.5) "#333333" else "#e0e0e0"
}
