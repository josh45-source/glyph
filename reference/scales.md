# Scales

Scales map data values to visual properties. Every scale is set with one
function, `set_scale(<aesthetic>, <type>, ...)`, where the aesthetic is
the channel (such as `"x"` or `"color"`) and the type is how values are
mapped (such as `"log"` or `"time"`). `scale_color()`, `scale_log()` and
`scale_time()` are shortcuts for common cases.

Calls for the same aesthetic add up: each changes only the options it is
given and keeps the rest (see
[`set_scale()`](https://josh45-source.github.io/glyph/reference/set_scale.md)).

## Usage

``` r
scale_color(spec, palette = "Tableau10", ...)

scale_log(spec, aesthetic = "y", base = 10, ...)

scale_time(spec, aesthetic = "x", ...)
```

## Arguments

- spec:

  A glyph_spec

- palette:

  A palette name, such as "Tableau10" (the default), "Set2", "Blues" or
  "Viridis" (see
  [`color_palettes()`](https://josh45-source.github.io/glyph/reference/color_palettes.md)),
  or a vector of colours. Colour is always discrete; see `range` in
  [`set_scale()`](https://josh45-source.github.io/glyph/reference/set_scale.md).
  Left out, the colour scale keeps the palette set by an earlier call.

- ...:

  Additional arguments passed to
  [`set_scale()`](https://josh45-source.github.io/glyph/reference/set_scale.md)

- aesthetic:

  Which channel: "x", "y", "color", "size", "shape", "alpha"

- base:

  Log base (default 10). Left out, the scale keeps a base set by an
  earlier call.

## Value

Modified `glyph_spec` object

Modified `glyph_spec` object

Modified `glyph_spec` object

## Functions

- `scale_color()`: Set color palette by name

- `scale_log()`: Log-transform an axis

- `scale_time()`: Time/date axis
