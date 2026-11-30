## Release summary

This is an update release, from glyph 0.2.0 to 0.3.0: new features and bug
fixes, with some changes to how existing plots look.

* Facet grids are laid out like ggplot2's `facet_grid()`, with a new
  `labeller` argument and strip theme tokens. Facet strips show only the
  value, and free scales in a grid are shared along rows and columns.
* A colour mapping draws a legend by default; `scale_color()` palettes, tick
  formats (`set_scale(format =)`) and reversed axes now work, and the new
  `color_palettes()` lists the palettes.
* Plots have padding around the data, margins fit the tick labels,
  subtitles and captions are drawn, and `theme_tokens(border = TRUE)` draws
  a border.
* Dates are drawn where they belong, line and area tooltips work, and
  resizing a plot keeps its selection.
* Unknown mark types are an error, and scale calls for the same aesthetic
  merge instead of replacing each other.

The breaking changes are listed in NEWS.md. There are no reverse
dependencies.

## Test environments

* GitHub Actions, `R CMD check` on every pull request:
  * macOS (macos-latest), R release
  * Windows (windows-latest), R release
  * Ubuntu 24.04 (ubuntu-latest), R devel, R release and R oldrel-1
* local Ubuntu 24.04, R 4.3.3
* win-builder, R devel: [to be filled in]

## R CMD check results

0 errors | 0 warnings | 0 notes

The local check had no network access and no qpdf, chromote or LaTeX, so it
showed only notes and a warning about those ("unable to verify current
time", "Package suggested but not available for checking: 'chromote'", and
"'qpdf' is needed for checks on size reduction of PDFs"), and it did not
build the PDF manual.

## Tests

The browser tests (files `tests/testthat/test-browser*.R`) draw plots in a
headless Chrome through the chromote package, and one runs a Shiny app in a
background R process. They call `testthat::skip_on_cran()`, so they are
skipped on CRAN. They run on GitHub Actions. The other tests run on CRAN and
take about 15 seconds.

## Downstream dependencies

There are currently no downstream dependencies for this package.
