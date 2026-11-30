test_that("glyph() creates a valid spec", {
  spec <- glyph(mtcars, x = wt, y = mpg)
  expect_s3_class(spec, "glyph_spec")
  expect_equal(nrow(spec$data), 32)
  expect_true("x" %in% names(spec$mappings))
  expect_true("y" %in% names(spec$mappings))
  expect_equal(spec$mappings$x$expr, "wt")
  expect_equal(spec$mappings$y$expr, "mpg")
})

test_that("glyph() with no data returns spec", {
  spec <- glyph()
  expect_s3_class(spec, "glyph_spec")
  expect_null(spec$data)
})

test_that("glyph() rejects non-data.frame input", {
  expect_error(glyph(data = "not_a_url"), "planned but not yet")
  expect_error(glyph(data = 42), "data.frame")
})

test_that("glyph() requires named mappings", {
  expect_error(glyph(mtcars, wt), "named")
})

test_that("marks are added correctly", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point(color = cyl) |>
    mark_line() |>
    mark_bar()

  expect_length(spec$marks, 3)
  expect_equal(spec$marks[[1]]$type, "point")
  expect_equal(spec$marks[[2]]$type, "line")
  expect_equal(spec$marks[[3]]$type, "bar")

  # Per-mark mappings
  expect_true("color" %in% names(spec$marks[[1]]$mappings))
  expect_equal(spec$marks[[1]]$mappings$color$expr, "cyl")
})

test_that("mark_point has correct defaults", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  style <- spec$marks[[1]]$style
  expect_equal(style$size, 5)
  expect_equal(style$opacity, 0.8)
})

test_that("mark_line has correct defaults", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_line()
  style <- spec$marks[[1]]$style
  expect_equal(style$stroke_width, 2)
  expect_equal(style$interpolate, "monotone")
})

test_that("mark_bar has correct defaults", {
  spec <- glyph(mtcars, x = cyl, y = mpg) |> mark_bar()
  style <- spec$marks[[1]]$style
  expect_equal(style$orient, "vertical")
  expect_equal(style$corner_radius, 2)
})

test_that("mark_text has smart_repel default TRUE", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_text()
  expect_true(spec$marks[[1]]$style$smart_repel)
})

test_that("mark_area has correct defaults", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_area()
  expect_equal(spec$marks[[1]]$style$opacity, 0.6)
})

test_that("mark_rule stores intercepts", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_rule(y_intercept = 25)
  expect_equal(spec$marks[[1]]$style$y_intercept, 25)
})

test_that("per-mark data override works", {
  overlay <- data.frame(x = c(1, 2), y = c(3, 4))
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    mark_point(data = overlay)

  expect_null(spec$marks[[1]]$data)
  expect_equal(nrow(spec$marks[[2]]$data), 2)
})

test_that("interact() sets interaction config", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    interact(
      tooltip = "{cyl} cyl",
      zoom = TRUE,
      brush = TRUE,
      hover = "enlarge"
    )

  expect_true(spec$interact$tooltip$enabled)
  expect_equal(spec$interact$tooltip$template, "{cyl} cyl")
  expect_true(spec$interact$zoom$enabled)
  expect_true(spec$interact$brush$enabled)
  expect_equal(spec$interact$hover$effect, "enlarge")
})

test_that("interact() with auto tooltip", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    interact(tooltip = TRUE)

  expect_equal(spec$interact$tooltip$template, "auto")
})

test_that("interact() with crossfilter and nearest", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    interact(crossfilter = TRUE, nearest = TRUE)

  expect_true(spec$interact$crossfilter$enabled)
  expect_true(spec$interact$nearest$enabled)
})

test_that("interact() rejects invalid hover type", {
  expect_error(
    glyph(mtcars, x = wt, y = mpg) |>
      mark_point() |>
      interact(hover = "invalid"),
    "arg"
  )
})

test_that("selection() adds named selections", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point(color = cyl) |>
    selection("legend_filter", type = "legend", fields = "cyl")

  expect_true("legend_filter" %in% names(spec$interact$selections))
  expect_equal(spec$interact$selections$legend_filter$type, "legend")
  expect_equal(spec$interact$selections$legend_filter$fields, "cyl")
})

test_that("animate() sets animation config", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    animate(transition = "fade", duration = 800, easing = "bounce")

  expect_equal(spec$animate$transition, "fade")
  expect_equal(spec$animate$duration, 800)
  expect_equal(spec$animate$easing, "bounce")
})

test_that("animate() with keyframe 'by' field", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    animate(by = cyl)

  expect_equal(spec$animate$by, "cyl")
})

test_that("animate() rejects invalid transition", {
  expect_error(
    glyph(mtcars, x = wt, y = mpg) |> mark_point() |>
      animate(transition = "invalid"),
    "arg"
  )
})

test_that("animate() rejects invalid easing", {
  expect_error(
    glyph(mtcars, x = wt, y = mpg) |> mark_point() |>
      animate(easing = "invalid"),
    "arg"
  )
})

test_that("set_scale() sets scale config", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    set_scale("y", "linear", zero = TRUE, label = "MPG")

  expect_equal(spec$scales$y$type, "linear")
  expect_true(spec$scales$y$zero)
  expect_equal(spec$scales$y$label, "MPG")
})

test_that("set_scale(expand =) pads 5% by default, takes 0 or more, and reaches the browser (#66)", {
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  expect_identical(set_scale(p, "y")$scales$y$expand, 0.05)
  expect_identical(set_scale(p, "y", expand = 0)$scales$y$expand, 0)
  expect_identical(set_scale(p, "x", expand = 0.2)$scales$x$expand, 0.2)
  expect_identical(scale_log(p, "y", expand = 0)$scales$y$expand, 0)
  for (bad in list(-0.1, NA_real_, Inf, "0.05", c(0, 0.1), NULL)) {
    expect_error(set_scale(p, "y", expand = bad), "single number, 0 or more")
  }
  sent <- function(spec) jsonlite::fromJSON(compile(spec)$json)$scales
  expect_equal(sent(set_scale(p, "y", expand = 0))$y$expand, 0)
  expect_equal(sent(set_scale(p, "y", expand = 0.2))$y$expand, 0.2)
  # A scale nobody set sends none, and the browser pads it by 0.05.
  expect_null(sent(p)$x$expand)
})

test_that("scale_color() convenience works", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point(color = cyl) |>
    scale_color("viridis")

  # Stored as d3 spells it (#52).
  expect_equal(spec$scales$color$range, "Viridis")
})

test_that("scale_log() convenience works", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    scale_log("y")

  expect_equal(spec$scales$y$type, "log")
})

test_that("theme_tokens() cascading works", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    theme_tokens(bg = "#1a1a2e")

  expect_equal(spec$theme$bg, "#1a1a2e")
  expect_equal(spec$theme$fg, "#e0e0e0")
})

test_that("theme_tokens() light background auto-contrast", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    theme_tokens(bg = "#ffffff")

  expect_equal(spec$theme$fg, "#333333")
})

test_that("theme presets load correctly", {
  for (preset in c("light", "dark", "minimal", "publication", "presentation")) {
    spec <- glyph(mtcars, x = wt, y = mpg) |>
      mark_point() |>
      theme_tokens(preset = preset)
    expect_true(is.character(spec$theme$font))
    expect_true(is.numeric(spec$theme$font_size))
  }
})

test_that("theme preset dark has correct values", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    theme_tokens(preset = "dark")

  expect_equal(spec$theme$bg, "#1a1a2e")
  expect_equal(spec$theme$fg, "#e0e0e0")
  expect_equal(spec$theme$accent, "#6ec6ff")
})

test_that("theme_tokens() rejects invalid preset", {
  expect_error(
    glyph(mtcars, x = wt, y = mpg) |> mark_point() |>
      theme_tokens(preset = "nope"),
    "arg"
  )
})

test_that("titles() sets title metadata", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    titles(title = "Test", subtitle = "Sub", caption = "Source: mtcars")

  expect_equal(spec$theme$title, "Test")
  expect_equal(spec$theme$subtitle, "Sub")
  expect_equal(spec$theme$caption, "Source: mtcars")
})

test_that("compose() creates a layout", {
  p1 <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  p2 <- glyph(mtcars, x = hp, y = mpg) |> mark_point()

  layout <- compose(p1, p2, type = "hstack", linked_selections = TRUE)
  expect_s3_class(layout, "glyph_layout")
  expect_length(layout$plots, 2)
  expect_true(layout$linked_selections)
  expect_equal(layout$type, "hstack")
})

test_that("compose() supports all layout types", {
  p1 <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  p2 <- glyph(mtcars, x = hp, y = mpg) |> mark_point()

  for (type in c("hstack", "vstack", "grid", "wrap")) {
    layout <- compose(p1, p2, type = type)
    expect_equal(layout$type, type)
  }
})

test_that("compose() rejects non-spec inputs", {
  expect_error(compose("not_a_spec", "also_not"), "glyph_spec")
})

test_that("compose() nested layouts work", {
  p1 <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  p2 <- glyph(mtcars, x = hp, y = mpg) |> mark_point()
  row1 <- compose(p1, p2, type = "hstack")
  full <- compose(row1, p1, type = "vstack")
  expect_s3_class(full, "glyph_layout")
  expect_s3_class(full$plots[[1]], "glyph_layout")
})

test_that("marginals() sets marginal config", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    marginals(x = "histogram", y = "density", size = 0.2)

  expect_equal(spec$layout$type, "marginals")
  expect_equal(spec$layout$x, "histogram")
  expect_equal(spec$layout$y, "density")
  expect_equal(spec$layout$size, 0.2)
})

test_that("inset() sets inset config", {
  main <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  mini <- glyph(mtcars, x = hp, y = mpg) |> mark_point()
  spec <- inset(main, mini, position = "top-right")

  expect_equal(spec$layout$type, "inset")
  expect_s3_class(spec$layout$inset, "glyph_spec")
  expect_equal(spec$layout$position, "top-right")
})

test_that("facet() sets faceting config", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    facet(cols = cyl, free_scales = "both")

  # Like an aesthetic mapping, the facet variable keeps its quosure
  # alongside the label text so a computed expression can be evaluated at
  # compile time (see facet(cols = factor(cyl)) further down).
  expect_equal(spec$facets$cols$expr, "cyl")
  expect_equal(spec$facets$free_scales, "both")
  expect_null(spec$facets$rows)
})

test_that("facet() with rows and cols", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    facet(rows = gear, cols = cyl)

  expect_equal(spec$facets$rows$expr, "gear")
  expect_equal(spec$facets$cols$expr, "cyl")
})

test_that("compile() produces valid JSON", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point(color = cyl) |>
    interact(tooltip = TRUE)

  compiled <- compile(spec)
  expect_s3_class(compiled, "glyph_compiled")
  expect_true(nchar(compiled$json) > 100)

  parsed <- jsonlite::fromJSON(compiled$json)
  expect_equal(parsed[["$schema"]], "glyph/v0.2")
  expect_equal(parsed$width, 600)
  expect_equal(parsed$height, 400)
})

test_that("compile() always resolves to the html engine, regardless of data size", {
  # There is no canvas/webgl renderer, so compile() no longer pretends to
  # auto-select one by data size — "auto" always resolves to "html".
  small <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  compiled_small <- compile(small)
  expect_equal(compiled_small$engine, "html")

  big_data <- mtcars[rep(seq_len(32), 3200), ]
  big <- glyph(big_data, x = wt, y = mpg) |> mark_point()
  compiled_big <- compile(big)
  expect_equal(compiled_big$engine, "html")
})

test_that("compile() accepts an explicit html engine", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  compiled <- compile(spec, engine = "html")
  expect_equal(compiled$engine, "html")
})

test_that("compile() rejects unimplemented engines instead of silently accepting them", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  expect_error(compile(spec, engine = "canvas"), "arg")
  expect_error(compile(spec, engine = "webgl"), "arg")
})

test_that("compile() resolves scale types from data", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  compiled <- compile(spec)
  expect_equal(compiled$spec$scales$x$type, "linear")
  expect_equal(compiled$spec$scales$y$type, "linear")
})

test_that("compile() for layouts works", {
  p1 <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  p2 <- glyph(mtcars, x = hp, y = mpg) |> mark_point()
  layout <- compose(p1, p2, type = "hstack")
  compiled <- compile(layout)
  expect_s3_class(compiled, "glyph_compiled")
  expect_equal(compiled$spec$type, "layout")
  expect_length(compiled$spec$panels, 2)
})

test_that("to_vegalite() produces valid Vega-Lite JSON", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  vl_json <- to_vegalite(spec)
  vl <- jsonlite::fromJSON(vl_json)
  expect_true(grepl("vega-lite", vl[["$schema"]]))
  expect_equal(vl$mark, "point")
})

test_that("export() to JSON works", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  tmp <- tempfile(fileext = ".json")
  on.exit(unlink(tmp), add = TRUE)
  result <- export(spec, tmp)
  expect_true(file.exists(tmp))
  content <- jsonlite::fromJSON(readLines(tmp, warn = FALSE))
  expect_equal(content[["$schema"]], "glyph/v0.2")
})

test_that("export() to HTML is self-contained when pandoc is available", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  tmp <- tempfile(fileext = ".html")
  on.exit(unlink(tmp), add = TRUE)
  selfcontained <- NULL
  local_mocked_bindings(has_pandoc = function() TRUE)
  local_mocked_bindings(
    saveWidget = function(widget, file, selfcontained = TRUE, ...) {
      selfcontained <<- selfcontained
      writeLines("<html></html>", file)
    },
    .package = "htmlwidgets"
  )
  expect_message(export(spec, tmp), "Exported interactive HTML")
  expect_true(selfcontained)
  expect_true(file.exists(tmp))
})

test_that("export() to HTML falls back to a _files folder without pandoc", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  dir <- tempfile("export-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  tmp <- file.path(dir, "plot.html")
  local_mocked_bindings(has_pandoc = function() FALSE)
  msgs <- character()
  withCallingHandlers(
    result <- export(spec, tmp),
    message = function(m) {
      msgs <<- c(msgs, conditionMessage(m))
      invokeRestart("muffleMessage")
    }
  )
  msg <- paste(msgs, collapse = "\n")
  expect_match(msg, "not as a single self-contained file", fixed = TRUE)
  expect_match(msg, "plot_files", fixed = TRUE)
  expect_match(msg, "pandoc", fixed = TRUE)
  expect_equal(result, tmp)
  expect_true(file.exists(tmp))
  expect_true(dir.exists(file.path(dir, "plot_files")))
  expect_true(any(grepl("plot_files/", readLines(tmp, warn = FALSE), fixed = TRUE)))
})

test_that("summary.glyph_spec works", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    interact(tooltip = TRUE) |>
    animate(transition = "fade")
  expect_no_error(summary(spec))
})

test_that("summary.glyph_layout works", {
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  layout <- compose(p, p, linked_selections = TRUE)
  expect_no_error(summary(layout))
  expect_identical(suppressMessages(summary(layout)), layout)
})

test_that("print() gives a one-line description outside an interactive session", {
  local_mocked_bindings(is_interactive = function() FALSE)
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  expect_output(print(p), "<glyph_spec: 32 x 11, 1 mark(s)>", fixed = TRUE)
  expect_output(print(compose(p, p)), "<glyph_layout: hstack, 2 panel(s)>",
                fixed = TRUE)
})

test_that("print() draws specs and layouts in an interactive session", {
  local_mocked_bindings(is_interactive = function() TRUE)
  rendered <- list()
  real_render <- render
  local_mocked_bindings(render = function(spec, ...) {
    rendered[[length(rendered) + 1]] <<- spec
    real_render(spec, ...)
  })
  # Don't open a viewer if the tests are run from an interactive session.
  old <- options(viewer = function(url, ...) invisible(NULL))
  on.exit(options(old), add = TRUE)

  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  layout <- compose(p, p)
  expect_silent(print(p))
  expect_silent(print(layout))
  expect_length(rendered, 2)
  expect_s3_class(rendered[[1]], "glyph_spec")
  expect_s3_class(rendered[[2]], "glyph_layout")
})

test_that("knit_print() embeds a glyph_spec as a widget", {
  skip_if_not_installed("knitr")
  # Outside a real knit, knitr assumes non-HTML output and would try to take
  # a screenshot of the widget. Tell it the document is HTML, as it is when
  # an HTML document is knitted.
  old <- knitr::opts_knit$get("rmarkdown.pandoc.to")
  knitr::opts_knit$set(rmarkdown.pandoc.to = "html")
  on.exit(knitr::opts_knit$set(rmarkdown.pandoc.to = old), add = TRUE)
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  out <- knitr::knit_print(p)
  expect_s3_class(out, "knit_asis")
  expect_match(out, "glyph html-widget", fixed = TRUE)
  dep_names <- vapply(attr(out, "knit_meta"), function(d) d$name, "")
  expect_true("glyph-binding" %in% dep_names)
})

test_that("knit_print() embeds a glyph_layout as a widget", {
  skip_if_not_installed("knitr")
  # See the glyph_spec test above.
  old <- knitr::opts_knit$get("rmarkdown.pandoc.to")
  knitr::opts_knit$set(rmarkdown.pandoc.to = "html")
  on.exit(knitr::opts_knit$set(rmarkdown.pandoc.to = old), add = TRUE)
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  out <- knitr::knit_print(compose(p, p, type = "vstack"))
  expect_s3_class(out, "knit_asis")
  expect_match(out, "glyph html-widget", fixed = TRUE)
  expect_match(out, "vstack", fixed = TRUE)
})

test_that("full pipeline: spec -> compile -> JSON round-trip", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point(color = cyl, size = hp) |>
    mark_line() |>
    interact(tooltip = TRUE, zoom = TRUE) |>
    animate(transition = "fade", duration = 300) |>
    set_scale("y", "linear", zero = TRUE, label = "Miles per Gallon") |>
    scale_color("Set2") |>
    theme_tokens(preset = "dark") |>
    titles(title = "Test Plot") |>
    facet(cols = cyl)

  compiled <- compile(spec)
  parsed <- jsonlite::fromJSON(compiled$json)
  expect_equal(length(parsed$marks$type), 2)
  expect_equal(parsed$theme$title, "Test Plot")
  expect_true(parsed$interact$tooltip$enabled)
  expect_true(parsed$interact$zoom$enabled)
  expect_equal(parsed$animate$transition, "fade")
})

# ---- Computed mappings ---------------------------------------------------

test_that("plain column mappings still resolve to their column name", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  compiled <- compile(spec)
  enc <- compiled$spec$marks[[1]]$encoding
  expect_equal(enc$x$field, "wt")
  expect_equal(enc$x$type, "quantitative")
})

test_that("a computed numeric mapping (log(wt)) is evaluated, not dropped", {
  spec <- glyph(mtcars, x = log(wt), y = mpg) |> mark_point()
  compiled <- compile(spec)
  enc <- compiled$spec$marks[[1]]$encoding

  expect_false(is.null(enc$x$field))
  expect_equal(enc$x$type, "quantitative")
  expect_equal(enc$x$label, "log(wt)")

  # The generated column actually holds log(wt) values, not zeros.
  mark_values <- inflated(compiled)$marks[[1]]$data$values
  expect_equal(mark_values[[1]][[enc$x$field]], log(mtcars$wt[1]))

  # Expression text becomes the default axis label.
  expect_equal(compiled$spec$scales$x$label, "log(wt)")
})

test_that("a computed categorical mapping (factor(cyl)) is evaluated", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point(color = factor(cyl))
  compiled <- compile(spec)
  enc <- compiled$spec$marks[[1]]$encoding

  expect_false(is.null(enc$color$field))
  expect_equal(enc$color$type, "nominal")
  expect_equal(enc$color$label, "factor(cyl)")
})

test_that("mark-level (not just global) computed mappings are evaluated", {
  spec <- glyph(mtcars) |> mark_point(x = log(wt), y = mpg)
  compiled <- compile(spec)
  enc <- compiled$spec$marks[[1]]$encoding
  expect_false(is.null(enc$x$field))
  expect_equal(enc$x$label, "log(wt)")
})

test_that("computed mapping columns are folded into the top-level compiled data", {
  spec <- glyph(mtcars, x = log(wt), y = mpg) |> mark_point()
  compiled <- compile(spec)
  field <- compiled$spec$marks[[1]]$encoding$x$field
  top_level_row1 <- inflated(compiled)$data$values[[1]]
  expect_true(field %in% names(top_level_row1))
})

test_that("an unresolvable mapping expression falls back to 'expression' instead of erroring", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point(size = totally_unknown_col_xyz)
  expect_no_error(compiled <- compile(spec))
  expect_equal(compiled$spec$marks[[1]]$encoding$size$type, "expression")
})

test_that("interact() tooltip templates still work unchanged", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    interact(tooltip = "{mpg} mpg")
  compiled <- compile(spec)
  expect_equal(compiled$spec$interact$tooltip$template, "{mpg} mpg")
})

# ---- NA handling ----------------------------------------------------------

test_that("rows with NA in a mapped position aesthetic are dropped with a warning", {
  df <- mtcars
  df$wt[c(2, 5)] <- NA
  spec <- glyph(df, x = wt, y = mpg) |> mark_point()

  expect_warning(compiled <- compile(spec), "Removed 2 row")
  mark_values <- inflated(compiled)$marks[[1]]$data$values
  expect_equal(length(mark_values), nrow(df) - 2)
})

test_that("the NA warning names the offending aesthetic", {
  df <- mtcars
  df$mpg[1] <- NA
  spec <- glyph(df, x = wt, y = mpg) |> mark_point()
  expect_warning(compile(spec), "y")
})

test_that("no warning and no rows dropped when there are no NAs", {
  spec <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  expect_no_warning(compiled <- compile(spec))
  expect_equal(length(inflated(compiled)$marks[[1]]$data$values), nrow(mtcars))
})

test_that("NA-dropping is per-mark, not global", {
  df <- mtcars
  df$wt[1] <- NA
  spec <- glyph(df, x = wt, y = mpg) |>
    mark_point() |>
    mark_bar(x = cyl, y = mpg)

  expect_warning(compiled <- compile(spec), "Removed 1 row")
  # The bar mark doesn't map wt at all, so none of its rows are dropped.
  bar_values <- inflated(compiled)$marks[[2]]$data$values
  expect_equal(length(bar_values), nrow(df))
})

# ---- Facets combined with computed mappings and NA handling ---------------

test_that("facet() on a plain column is unaffected", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    facet(cols = cyl)
  compiled <- compile(spec)

  expect_equal(compiled$spec$facets$cols, "cyl")
  top_row1 <- inflated(compiled)$data$values[[1]]
  expect_true("cyl" %in% names(top_row1))
})

test_that("facet() on a computed expression is evaluated into a real field", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    facet(cols = factor(cyl))
  compiled <- compile(spec)

  facet_field <- compiled$spec$facets$cols
  expect_false(is.null(facet_field))
  expect_false(identical(facet_field, "factor(cyl)"))

  # The generated column must be present on BOTH the shared top-level data
  # (used to enumerate the set of facet values) and each mark's own
  # resolved data (used to slice that mark's rows per facet cell) —
  # otherwise faceting would work for the panel grid but marks within each
  # panel would show every row again.
  top_row1 <- inflated(compiled)$data$values[[1]]
  mark_row1 <- inflated(compiled)$marks[[1]]$data$values[[1]]
  expect_true(facet_field %in% names(top_row1))
  expect_true(facet_field %in% names(mark_row1))

  # Values should match factor(cyl) applied to the first row.
  expect_equal(as.character(top_row1[[facet_field]]), as.character(factor(mtcars$cyl[1])))
})

test_that("facet() on rows and cols can both be computed expressions", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    facet(rows = factor(am), cols = factor(cyl))
  compiled <- compile(spec)

  expect_false(identical(compiled$spec$facets$rows, "factor(am)"))
  expect_false(identical(compiled$spec$facets$cols, "factor(cyl)"))
  expect_false(identical(compiled$spec$facets$rows, compiled$spec$facets$cols))

  mark_row1 <- inflated(compiled)$marks[[1]]$data$values[[1]]
  expect_true(compiled$spec$facets$rows %in% names(mark_row1))
  expect_true(compiled$spec$facets$cols %in% names(mark_row1))
})

test_that("facet() on an unresolvable expression falls back instead of erroring", {
  spec <- glyph(mtcars, x = wt, y = mpg) |>
    mark_point() |>
    facet(cols = totally_unknown_col_xyz)
  expect_no_error(compiled <- compile(spec))
  expect_equal(compiled$spec$facets$cols, "totally_unknown_col_xyz")
})

test_that("a computed mapping still resolves correctly when facet() is also used", {
  spec <- glyph(mtcars, x = log(wt), y = mpg) |>
    mark_point() |>
    facet(cols = cyl)
  compiled <- compile(spec)

  enc <- compiled$spec$marks[[1]]$encoding
  mark_row1 <- inflated(compiled)$marks[[1]]$data$values[[1]]
  expect_equal(mark_row1[[enc$x$field]], log(mtcars$wt[1]))
  # The mark's own data must also carry the facet field, so each facet
  # panel can filter this mark's (computed) rows by facet value.
  expect_true("cyl" %in% names(mark_row1))
})

test_that("NA-dropping still applies to a mark's resolved data when facet() is also used", {
  df <- mtcars
  df$wt[c(2, 5)] <- NA
  spec <- glyph(df, x = wt, y = mpg) |>
    mark_point() |>
    facet(cols = cyl)

  expect_warning(compiled <- compile(spec), "Removed 2 row")
  mark_values <- inflated(compiled)$marks[[1]]$data$values
  expect_equal(length(mark_values), nrow(df) - 2)
  # Every remaining row must still carry the facet field.
  expect_true(all(vapply(mark_values, function(r) "cyl" %in% names(r), logical(1))))
})

test_that("NA-dropping and a computed facet expression combine correctly", {
  df <- mtcars
  df$wt[1] <- NA
  spec <- glyph(df, x = wt, y = mpg) |>
    mark_point() |>
    facet(cols = factor(cyl))

  expect_warning(compiled <- compile(spec), "Removed 1 row")
  facet_field <- compiled$spec$facets$cols
  mark_values <- inflated(compiled)$marks[[1]]$data$values
  expect_equal(length(mark_values), nrow(df) - 1)
  expect_true(all(vapply(mark_values, function(r) facet_field %in% names(r), logical(1))))
})

test_that("compile() names an unknown mark type and lists the known ones (#55)", {
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point() |> mark_line()
  bad <- p
  bad$marks[[2]]$type <- "lien"
  expect_error(compile(bad), 'Mark 2 has type "lien"', fixed = TRUE)
  expect_error(compile(bad), "Known types:.*point.*polygon")
  expect_error(render(bad), 'Mark 2 has type "lien"', fixed = TRUE)
  # A mark with no type, and unknown types in an inset or a compose() panel.
  none <- p
  none$marks[[1]]$type <- NULL
  expect_error(compile(none), "Mark 1 has no type", fixed = TRUE)
  expect_error(compile(p |> inset(bad)), 'Mark 2 has type "lien"', fixed = TRUE)
  err <- expect_error(compile(compose(p, bad)), 'Mark 2 has type "lien"', fixed = TRUE)
  expect_identical(as.character(conditionCall(err)[[1]]), "compile")
  # Every mark the package makes compiles.
  expect_s3_class(compile(p), "glyph_compiled")
})

test_that("theme_tokens() keeps the titles, in either order (#69)", {
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  set <- list(title = "Motor Trend Cars", subtitle = "Weight vs fuel efficiency", caption = "Source: mtcars")
  tt <- function(x) titles(x, title = set$title, subtitle = set$subtitle, caption = set$caption)
  kept <- function(spec) compile(spec)$spec$theme[c("title", "subtitle", "caption")]
  for (preset in c("light", "dark", "minimal", "publication", "presentation")) {
    expect_identical(kept(p |> tt() |> theme_tokens(preset = preset)), set)
    expect_identical(kept(p |> theme_tokens(preset = preset) |> tt()), set)
  }
  # Through several calls, with other tokens too.
  many <- p |> tt() |> theme_tokens(preset = "dark") |> theme_tokens(font_size = 14) |>
    theme_tokens(preset = "publication", grid = TRUE)
  expect_identical(kept(many), set)
  # A preset changes no title that wasn't set.
  expect_null(compile(p |> theme_tokens(preset = "dark"))$spec$theme$title)
})

test_that("for theme tokens other than the titles, the last call wins (#69)", {
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  # A later preset replaces tokens set before it ...
  expect_false((p |> theme_tokens(border = TRUE) |> theme_tokens(preset = "dark"))$theme$border)
  # ... tokens in the same call as the preset override it ...
  same <- p |> theme_tokens(preset = "dark", border = TRUE)
  expect_true(same$theme$border)
  expect_identical(same$theme$bg, "#1a1a2e")
  # ... and later calls override both.
  later <- same |> theme_tokens(font_size = 14) |> theme_tokens(border = FALSE)
  expect_false(later$theme$border)
  expect_identical(later$theme$font_size, 14)
  expect_identical(later$theme$bg, "#1a1a2e")
})

test_that("a colour range is a palette name or colours, checked in R (#52)", {
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point(color = factor(cyl))
  range_of <- function(r) set_scale(p, "color", range = r)$scales$color$range
  # Palette names, matched without regard to case, stored as d3 spells them.
  expect_identical(range_of("set2"), "Set2")
  expect_identical(range_of("BLUES"), "Blues")
  expect_identical(scale_color(p, "rdbu")$scales$color$range, "RdBu")
  for (name in unlist(color_palettes())) expect_identical(range_of(tolower(name)), name)
  # Colours, R names or hex, become hex codes, alpha kept only when set.
  expect_identical(unclass(range_of(c("red3", "#00aa00", "navy"))), c("#CD0000", "#00AA00", "#000080"))
  expect_identical(unclass(range_of(c("red", "#00ff0080"))), c("#FF0000FF", "#00FF0080"))
  # One colour still goes to the browser as an array.
  json <- jsonlite::fromJSON(compile(scale_color(p, "steelblue"))$json, simplifyVector = FALSE)
  expect_identical(json$scales$color$range, list("#4682B4"))
  # Errors name what's wrong.
  expect_error(scale_color(p, "Sett2"), 'Unknown palette or colour "Sett2"', fixed = TRUE)
  expect_error(scale_color(p, "Sett2"), "color_palettes()", fixed = TRUE)
  expect_error(scale_color(p, c("red", "nope")), 'Unknown colour "nope"', fixed = TRUE)
  expect_error(scale_color(p, 3), "palette name or a vector of colours")
  expect_error(scale_color(p, NA_character_), "palette name or a vector of colours")
  # The palette lists.
  pal <- color_palettes()
  expect_named(pal, c("categorical", "sequential", "diverging"))
  expect_true(all(c("Tableau10", "Set2", "Blues", "Viridis", "RdBu") %in% unlist(pal)))
})

test_that("compile() sends colour categories in level order, the same for every panel (#52)", {
  domain_of <- function(spec, i = 1) unclass(compile(spec)$spec$marks[[i]]$encoding$color$domain)
  p <- glyph(mtcars, x = wt, y = mpg)
  expect_identical(domain_of(p |> mark_point(color = factor(cyl))), c("4", "6", "8"))
  expect_identical(domain_of(p |> mark_point(color = factor(cyl, levels = c(8, 4, 6)))), c("8", "4", "6"))
  # Unused levels and missing values are left out; numbers are sorted.
  df <- data.frame(x = 1:4, y = 1:4, g = factor(c("b", NA, "a", "b"), levels = c("c", "b", "a")), n = c(3, 1, NA, 2))
  expect_identical(domain_of(glyph(df, x = x, y = y) |> mark_point(color = g)), c("b", "a"))
  expect_identical(domain_of(glyph(df, x = x, y = y) |> mark_point(color = n)), c(1, 2, 3))
  expect_identical(domain_of(p |> mark_point(color = hp)), sort(unique(mtcars$hp)))
  # A facet grid sends the whole plot's categories, so panels agree.
  expect_identical(domain_of(p |> mark_point(color = factor(cyl)) |> facet(cols = am)), c("4", "6", "8"))
})

test_that("set_scale(format =, reverse =) are checked, and a format fits its axis (#53)", {
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  ok <- function(spec) expect_s3_class(compile(spec), "glyph_compiled")
  for (fmt in c(",.0f", ".1%", "$,.2f", ".2s", "~s", "+.3~f", "0>8.2f", "d")) ok(p |> set_scale("y", format = fmt))
  expect_error(compile(p |> set_scale("y", format = "abc")), "isn't a number format d3 can read")
  expect_error(compile(p |> set_scale("y", format = "%Y")), "looks like a date format")
  # Any time format on a date axis.
  econ <- data.frame(date = as.Date("2020-01-01") + 0:9, v = 1:10)
  ok(glyph(econ, x = date, y = v) |> mark_line() |> set_scale("x", format = "%b %Y"))
  ok(glyph(econ, x = date, y = v) |> mark_line() |> set_scale("x", format = "Week %U"))
  # Argument types.
  expect_error(set_scale(p, "y", format = 2), "single string")
  expect_error(set_scale(p, "y", format = c("a", "b")), "single string")
  expect_error(set_scale(p, "y", reverse = "yes"), "TRUE")
  expect_error(set_scale(p, "y", reverse = NA), "TRUE")
  # Both reach the browser, and the axis keeps its title.
  sc <- compile(p |> set_scale("y", format = ".1f", reverse = TRUE))$spec$scales$y
  expect_identical(sc$format, ".1f")
  expect_true(sc$reverse)
  expect_identical(sc$label, "mpg")
  expect_identical(compile(p |> set_scale("y", label = "Miles"))$spec$scales$y$label, "Miles")
})

test_that("theme_tokens(legend =) places or removes the colour legend (#73)", {
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point(color = factor(cyl))
  # On the right unless set, in every preset.
  expect_identical(p$theme$legend, "right")
  for (preset in c("light", "dark", "minimal", "publication", "presentation")) {
    expect_identical((p |> theme_tokens(preset = preset))$theme$legend, "right")
  }
  for (where in c("right", "bottom", "none")) {
    expect_identical(compile(p |> theme_tokens(legend = where))$spec$theme$legend, where)
  }
  # The last call wins, as for other tokens.
  expect_identical((p |> theme_tokens(legend = "none") |> theme_tokens(preset = "dark"))$theme$legend, "right")
  expect_identical((p |> theme_tokens(preset = "dark", legend = "bottom"))$theme$legend, "bottom")
  expect_error(theme_tokens(p, legend = "left"), '"right", "bottom" or "none"')
  expect_error(theme_tokens(p, legend = TRUE), '"right", "bottom" or "none"')
})

test_that("scale calls for the same aesthetic add up; only options given count (#75)", {
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point(color = factor(cyl))
  # The issue's example: a palette after a label keeps the label ...
  a <- p |> set_scale("color", label = "Cylinders") |> scale_color("Set2")
  expect_identical(a$scales$color$label, "Cylinders")
  expect_identical(a$scales$color$range, "Set2")
  # ... and in the other order too.
  b <- p |> scale_color("Set2") |> set_scale("color", label = "Cylinders")
  expect_identical(b$scales$color[c("label", "range")], a$scales$color[c("label", "range")])
  # Defaults don't overwrite: a reversed axis stays reversed after a label.
  y <- p |> set_scale("y", reverse = TRUE, format = ".1f", expand = 0, nice = FALSE) |>
    set_scale("y", label = "mpg")
  expect_true(y$scales$y$reverse)
  expect_identical(y$scales$y$format, ".1f")
  expect_identical(y$scales$y$expand, 0)
  expect_false(y$scales$y$nice)
  expect_identical(y$scales$y$label, "mpg")
  # An option given again: the last call wins, even when it's the default.
  expect_false((y |> set_scale("y", reverse = FALSE))$scales$y$reverse)
  expect_identical((y |> set_scale("y", format = ",.0f"))$scales$y$format, ",.0f")
  expect_identical((y |> set_scale("y", label = "Miles"))$scales$y$label, "Miles")
  # NULL drops an option set earlier.
  expect_null((y |> set_scale("y", format = NULL))$scales$y$format)
  # The shortcuts merge the same way, and leave out what they're not given.
  expect_identical((p |> scale_color("Dark2") |> scale_color(label = "Cyl"))$scales$color$range, "Dark2")
  lg <- p |> set_scale("y", label = "mpg", zero = TRUE) |> scale_log("y", base = 2)
  expect_identical(lg$scales$y[c("type", "base", "label", "zero")],
                   list(type = "log", base = 2, label = "mpg", zero = TRUE))
  expect_identical((lg |> scale_log("y"))$scales$y$base, 2)
  tm <- p |> set_scale("x", format = "%Y", reverse = TRUE) |> scale_time("x")
  expect_identical(tm$scales$x[c("type", "format", "reverse")], list(type = "time", format = "%Y", reverse = TRUE))
  # Aesthetics don't share settings.
  expect_false((p |> set_scale("y", reverse = TRUE) |> set_scale("x", label = "wt"))$scales$x$reverse)
  # A new scale starts from the defaults, as before.
  expect_identical(set_scale(p, "x")$scales$x,
                   list(aesthetic = "x", type = "auto", domain = NULL, range = NULL, nice = TRUE,
                        zero = FALSE, reverse = FALSE, label = NULL, format = NULL, base = NULL,
                        expand = 0.05))
  # What compile() sends keeps the merged settings.
  sent <- compile(p |> set_scale("color", label = "Cylinders") |> scale_color("Set2") |>
    set_scale("y", reverse = TRUE) |> set_scale("y", label = "mpg"))$spec$scales
  expect_identical(sent$color$label, "Cylinders")
  expect_identical(sent$color$range, "Set2")
  expect_true(sent$y$reverse)
  expect_identical(sent$y$label, "mpg")
})
