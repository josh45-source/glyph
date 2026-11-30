# Add a title, subtitle, or caption

The title and subtitle are centred above the plot and the caption sits
at its bottom right, under the right edge of the plot area. The subtitle
and caption are drawn smaller than the title, and the plot area shrinks
to make room for all three. A facet grid has them once, around the whole
grid.

## Usage

``` r
titles(spec, title = NULL, subtitle = NULL, caption = NULL)
```

## Arguments

- spec:

  A glyph_spec

- title:

  Main title

- subtitle:

  Subtitle (below title)

- caption:

  Caption (bottom of plot, for source attribution)

## Value

Modified `glyph_spec` object with updated title metadata

## Examples

``` r
glyph(mtcars, x = wt, y = mpg) |>
  mark_point() |>
  titles(title = "Motor Trend Cars", subtitle = "Weight vs fuel efficiency",
         caption = "Source: mtcars")
#> <glyph_spec: 32 x 11, 1 mark(s)>
```
