# Set theme tokens

Sets the plot's design tokens: fonts, colours, grid, border, padding and
facet strips.

Calls combine in order, and for each token the last call wins. A
`preset` sets every token, so it replaces tokens set by earlier calls;
tokens named in the same call as the preset, or in later calls, override
it. `theme_tokens()` never changes the title, subtitle or caption set
with
[`titles()`](https://josh45-source.github.io/glyph/reference/titles.md),
whichever is called first.

## Usage

``` r
theme_tokens(
  spec,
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
  strip_bg = NULL
)
```

## Arguments

- spec:

  A glyph_spec

- preset:

  A named preset: "light" (default), "dark", "minimal", "publication",
  "presentation". Presets set all tokens to coherent defaults.

- font:

  Font family for all text

- font_size:

  Base font size in px (axis labels scale relative to this)

- bg:

  Background color

- fg:

  Primary text/axis color

- accent:

  Primary accent color (used for single-series marks)

- grid:

  Grid line visibility: TRUE, FALSE, "x", "y"

- border:

  Plot border: `TRUE` draws a line around the plot area (each panel's,
  in a facet grid) in the `fg` colour; `FALSE` draws none. The
  `publication` preset sets it.

- padding:

  Padding around the plot area in px: the least room left on each side.
  A side gets more when it needs it, to fit the tick labels and axis
  title on the left and bottom, the title and subtitle on top, and the
  caption at the bottom.

- title_size:

  Title font size multiplier (relative to font_size)

- legend:

  Where the colour legend goes: `"right"` (the default), `"bottom"`, or
  `"none"` for no legend. A plot that maps colour draws one, titled with
  the colour scale's label (the mapping, or
  `set_scale("color", label =)`), with an entry for each colour in
  factor level order. The plot area makes room for it: on the right,
  entries stack in as many columns as they need; at the bottom, they
  flow in rows under the x axis. Long labels are cut short with an
  ellipsis and shown in full on hover. A facet grid has one legend for
  all its panels; an
  [`inset()`](https://josh45-source.github.io/glyph/reference/inset.md)
  plot, too small for one, has none. With `selection(type = "legend")`,
  clicking an entry filters by it, and the legend is drawn (on the
  right) even with `"none"`.

- strip_size:

  Font size of facet strip labels in px. Follows `font_size` (at 0.9 of
  it) unless set.

- strip_weight:

  Font weight of facet strip labels: "normal", "bold", or a number from
  100 to 900.

- strip_fg:

  Text colour of facet strip labels. Follows `fg` unless set.

- strip_bg:

  Background colour of facet strips, or "transparent". Follows `bg` (a
  shade towards `fg`) unless set.

## Value

Modified glyph_spec

## Examples

``` r
glyph(mtcars, x = wt, y = mpg) |>
  mark_point() |>
  theme_tokens(preset = "dark")
#> <glyph_spec: 32 x 11, 1 mark(s)>

# The last call wins: a dark preset with a border, then a larger font.
# The preset keeps the titles set before it.
glyph(mtcars, x = wt, y = mpg) |>
  mark_point() |>
  titles(title = "Motor Trend Cars", caption = "Source: mtcars") |>
  theme_tokens(border = TRUE) |>         # replaced by the preset below
  theme_tokens(preset = "dark", border = TRUE) |>
  theme_tokens(font_size = 14)
#> <glyph_spec: 32 x 11, 1 mark(s)>

glyph(mtcars, x = wt, y = mpg) |>
  mark_point() |>
  theme_tokens(font = "IBM Plex Sans", bg = "#fafafa", grid = "y")
#> <glyph_spec: 32 x 11, 1 mark(s)>

# The colour legend under the plot, or none at all.
p <- glyph(mtcars, x = wt, y = mpg) |> mark_point(color = factor(cyl))
p |> theme_tokens(legend = "bottom")
#> <glyph_spec: 32 x 11, 1 mark(s)>
p |> theme_tokens(legend = "none")
#> <glyph_spec: 32 x 11, 1 mark(s)>

# Facet strips: larger, normal-weight labels on a pale blue strip.
glyph(mtcars, x = wt, y = mpg) |>
  mark_point() |>
  facet(rows = cyl, cols = gear) |>
  theme_tokens(strip_size = 13, strip_weight = "normal", strip_bg = "#e8eef8")
#> <glyph_spec: 32 x 11, 1 mark(s)>
```
