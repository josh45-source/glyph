# Define a scale for an aesthetic channel

Sets how an aesthetic (an axis, or colour) maps data to the plot: its
type, domain, colours, label, tick format and so on.

Calls for the same aesthetic add up. Each call changes only the options
it is given and keeps the others from earlier calls; for an option given
again, the last call wins. An option left out is never reset to its
default, so `set_scale("y", reverse = TRUE)` followed by
`set_scale("y", label = "Miles per gallon")` keeps the axis reversed.
The shortcuts
[`scale_color()`](https://josh45-source.github.io/glyph/reference/scales.md),
[`scale_log()`](https://josh45-source.github.io/glyph/reference/scales.md)
and
[`scale_time()`](https://josh45-source.github.io/glyph/reference/scales.md)
work the same way. To drop an option set earlier, give it again as
`NULL` (for `domain`, `range`, `label`, `format` or `base`) or as its
default.

## Usage

``` r
set_scale(
  spec,
  aesthetic,
  type = "auto",
  domain = NULL,
  range = NULL,
  nice = TRUE,
  zero = FALSE,
  reverse = FALSE,
  label = NULL,
  format = NULL,
  base = NULL,
  expand = 0.05
)
```

## Arguments

- spec:

  A glyph_spec

- aesthetic:

  Which channel: "x", "y", "color", "size", "shape", "alpha"

- type:

  Scale type: "linear", "log", "sqrt", "time", "ordinal", "band",
  "quantize", "threshold"

- domain:

  Explicit domain (data range). NULL for auto. A domain set here is used
  exactly as given, with no padding (`expand`) and no rounding (`nice`),
  so it is also how to start the value axis of a bar, area or histogram
  somewhere other than zero.

- range:

  Explicit output range. For `"color"`, the colours of the marks and the
  legend: a palette name (see
  [`color_palettes()`](https://josh45-source.github.io/glyph/reference/color_palettes.md);
  case doesn't matter) or a vector of colours, as R names
  (`"steelblue"`) or hex codes (`"#1b9e77"`), used in order and repeated
  if there are more categories than colours. Colour is always discrete:
  each category, or each distinct value of a numeric mapping, gets its
  own colour, in factor level order (sorted values otherwise). A
  sequential or diverging palette is sampled at that many evenly spaced
  colours. Continuous colour scales (a gradient with a colour bar)
  aren't supported yet.

- nice:

  Round domain to nice values (TRUE/FALSE). A `domain` set here is never
  rounded.

- zero:

  Force zero in domain (TRUE/FALSE). Bar, area and histogram marks
  always include zero on their value axis unless `domain` is set.

- reverse:

  `TRUE` flips a position axis (`"x"` or `"y"`): y runs from the top
  down, x from right to left. Brushing, zoom and selections work as
  usual.

- label:

  Axis/legend label (NULL for auto from column name)

- format:

  Format string for the tick labels of a position axis: a
  [d3-format](https://d3js.org/d3-format) specifier on a numeric axis,
  such as `",.0f"` (thousands separators, no decimals), `".1%"`
  (percentages) or `"$,.2f"` (dollars), or a
  [d3-time-format](https://d3js.org/d3-time-format) string on a date
  axis, such as `"%Y"` or `"%b %Y"`.
  [`compile()`](https://josh45-source.github.io/glyph/reference/compile.md)
  stops with an error for a numeric format that d3 can't read. Tooltips
  still show values as R prints them.

- base:

  Log base, used when `type = "log"` (default 10 if NULL)

- expand:

  Padding around the data on a position axis (`"x"` or `"y"`), as a
  fraction of the data's range added on each side before the axis is
  rounded to nice values, like ggplot2's default. The default, 0.05,
  keeps points at the data's minimum and maximum off the axis lines. `0`
  turns padding off. On a log scale the padding is a fraction of the
  range in log space. It applies to quantitative and date axes, not to a
  `domain` set here, which is used as given. Bars, areas and histograms
  still start flush on the axis at zero, padded only at their other end.
  Faceted and composed panels that share an axis are padded alike, so
  they still line up.

## Value

Modified glyph_spec

## Examples

``` r
glyph(mtcars, x = wt, y = mpg) |>
  mark_point(color = cyl) |>
  set_scale("y", "linear", zero = TRUE, label = "Miles per gallon") |>
  set_scale("color", "ordinal", range = "Set2")
#> <glyph_spec: 32 x 11, 1 mark(s)>

# A vector of colours, in order of the factor's levels.
glyph(mtcars, x = wt, y = mpg) |>
  mark_point(color = factor(cyl)) |>
  scale_color(c("#1b9e77", "#d95f02", "#7570b3"))
#> <glyph_spec: 32 x 11, 1 mark(s)>

# Tick formats: a thousands separator on y, dollars on x, and a reversed
# y axis.
glyph(mtcars, x = hp * 100, y = disp * 10) |>
  mark_point() |>
  set_scale("x", format = "$,.0f") |>
  set_scale("y", format = ",.0f", reverse = TRUE)
#> <glyph_spec: 32 x 11, 1 mark(s)>

# Years on a date axis.
econ <- data.frame(date = seq(as.Date("1970-01-01"), by = "month", length.out = 240),
                   rate = cumsum(rnorm(240)) / 100 + 0.05)
glyph(econ, x = date, y = rate) |>
  mark_line() |>
  set_scale("x", format = "%Y") |>
  set_scale("y", format = ".1%")
#> <glyph_spec: 240 x 2, 1 mark(s)>

# Calls add up: a label, then a palette, then a format, all kept.
glyph(mtcars, x = wt, y = mpg) |>
  mark_point(color = factor(cyl)) |>
  set_scale("color", label = "Cylinders") |>
  scale_color("Set2") |>
  set_scale("y", reverse = TRUE) |>
  set_scale("y", label = "Miles per gallon")
#> <glyph_spec: 32 x 11, 1 mark(s)>

# No padding: the axes end at the data's minimum and maximum.
glyph(mtcars, x = wt, y = mpg) |>
  mark_point() |>
  set_scale("x", expand = 0) |>
  set_scale("y", expand = 0)
#> <glyph_spec: 32 x 11, 1 mark(s)>
```
