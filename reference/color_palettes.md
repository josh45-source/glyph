# Colour palettes

The palette names that
[`scale_color()`](https://josh45-source.github.io/glyph/reference/scales.md)
and `set_scale("color", range =)` accept, the d3 colour schemes:

- `"categorical"`: distinct colours for categories, such as
  `"Tableau10"` (the default), `"Set2"` or `"Dark2"`. With more
  categories than colours, the colours repeat.

- `"sequential"`: light to dark, for ordered categories, such as
  `"Blues"` or `"Viridis"`.

- `"diverging"`: two hues either side of a neutral middle, such as
  `"RdBu"`.

A sequential or diverging palette is sampled at as many evenly spaced
colours as there are categories. Names are matched without regard to
case, so `"viridis"` works too.

## Usage

``` r
color_palettes()
```

## Value

A named list of character vectors: the palette names of each kind.

## Examples

``` r
color_palettes()
#> $categorical
#>  [1] "Tableau10"    "Category10"   "Observable10" "Accent"       "Dark2"       
#>  [6] "Paired"       "Pastel1"      "Pastel2"      "Set1"         "Set2"        
#> [11] "Set3"        
#> 
#> $sequential
#>  [1] "Blues"   "Greens"  "Greys"   "Oranges" "Purples" "Reds"    "BuGn"   
#>  [8] "BuPu"    "GnBu"    "OrRd"    "PuBu"    "PuBuGn"  "PuRd"    "RdPu"   
#> [15] "YlGn"    "YlGnBu"  "YlOrBr"  "YlOrRd"  "Viridis" "Inferno" "Magma"  
#> [22] "Plasma"  "Cividis" "Turbo"  
#> 
#> $diverging
#> [1] "BrBG"     "PRGn"     "PiYG"     "PuOr"     "RdBu"     "RdGy"     "RdYlBu"  
#> [8] "RdYlGn"   "Spectral"
#> 

glyph(mtcars, x = wt, y = mpg) |>
  mark_point(color = factor(gear)) |>
  scale_color("Dark2")
#> <glyph_spec: 32 x 11, 1 mark(s)>
```
