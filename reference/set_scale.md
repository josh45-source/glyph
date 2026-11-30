# Define a scale for an aesthetic channel

Define a scale for an aesthetic channel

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

  Explicit output range. For color: a palette name or vector.

- nice:

  Round domain to nice values (TRUE/FALSE). A `domain` set here is never
  rounded.

- zero:

  Force zero in domain (TRUE/FALSE). Bar, area and histogram marks
  always include zero on their value axis unless `domain` is set.

- reverse:

  Reverse the scale

- label:

  Axis/legend label (NULL for auto from column name)

- format:

  Format string for tick labels (e.g. "\$.2f", "%b %Y")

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

# No padding: the axes end at the data's minimum and maximum.
glyph(mtcars, x = wt, y = mpg) |>
  mark_point() |>
  set_scale("x", expand = 0) |>
  set_scale("y", expand = 0)
#> <glyph_spec: 32 x 11, 1 mark(s)>
```
