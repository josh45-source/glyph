# The row numbers a widget reports as its selection: what Shiny receives as
# input$<id>_selected (see R/shiny.R and selectionValue() in glyph.js). These
# tests read the widget's "glyph-selection" events, which carry the same
# value, so they cover many cases without starting a Shiny app;
# test-browser-shiny.R runs a real one. Expected rows are computed here, in R,
# from the data.

# Records what each widget reports, under the id of the div it was saved in
# (see save_widgets() in helper-browser.R).
watch_selections <- function(s) {
  js(s, "window.__selections = {};
    document.querySelectorAll('body > div[id]').forEach(div => {
      const seen = window.__selections[div.id] = [];
      div.querySelector('.html-widget').addEventListener('glyph-selection', e => seen.push(e.detail));
    }); true")
}

# Every value the widget in div `id` has reported, as the server would get it.
reported <- function(s, id) {
  lapply(js(s, sprintf("window.__selections['%s']", id)), selection_from_json)
}

# The value the server would hold now: the last one reported.
current <- function(s, id) {
  values <- reported(s, id)
  if (length(values) == 0) return(NULL)
  values[[length(values)]]
}

# Rows 2 and 3 have a missing position, so the marks drop them.
gaps <- data.frame(
  a = c(1.3, NA, 2.5, 3.1, 4.7, 2.2, 3.8),
  b = c(2.1, 3.3, NA, 4.4, 1.6, 3.0, 2.6),
  grp = c("p", "q", "p", "q", "r", "r", "p")
)
kept <- which(!is.na(gaps$a) & !is.na(gaps$b))

test_that("a brush reports rows of the data, after NA dropping and with computed mappings", {
  skip_if_no_browser()
  s <- open_page(save_widgets(list(
    plain = render(suppressWarnings(compile(
      glyph(gaps, x = a, y = b) |> mark_point() |> interact(brush = TRUE)))),
    computed = render(suppressWarnings(compile(
      glyph(gaps, x = log(a), y = b * 2) |> mark_point() |> interact(brush = TRUE)))),
    # The second mark draws rows of another data frame, which aren't rows
    # of the plot's data.
    other = render(suppressWarnings(compile(
      glyph(gaps, x = a, y = b) |> mark_point() |>
        mark_point(data = data.frame(a = c(2, 4), b = c(2, 4)), x = a, y = b) |>
        interact(brush = TRUE))))
  )), width = 800, height = 1500)
  watch_selections(s)

  for (id in c("plain", "computed", "other")) {
    brush_over(s, id)
    expect_identical(current(s, id), kept)
    brush_around(s, id, ".marks-point circle", "d.a < 2.4")
    expect_identical(current(s, id), which(gaps$a < 2.4 & !is.na(gaps$b)))
  }
  # A brush over empty space selects no rows, which is not the same as no
  # selection.
  brush_over(s, "plain", from = c(0.9, 0.02), to = c(0.98, 0.1))
  expect_identical(current(s, "plain"), integer())
  expect_length(page_errors(s), 0)
})

test_that("a selected box, bin or sina point selects the rows it draws", {
  skip_if_no_browser()
  groups <- data.frame(
    g = rep(c("a", "b", "c"), times = c(5, 6, 4)),
    v = c(1, NA, 2, 3, 4, 2, NA, 3, 5, 6, 4, 7, NA, 8, 9)
  )
  s <- open_page(save_widgets(list(
    box = render(suppressWarnings(compile(
      glyph(groups, x = g, y = v) |> mark_boxplot() |> interact(brush = TRUE)))),
    sina = render(suppressWarnings(compile(
      glyph(groups, x = g, y = v) |> mark_sina() |> interact(brush = TRUE)))),
    hist = render(suppressWarnings(compile(
      glyph(groups, x = v) |> mark_histogram(bins = 4) |> interact(click = "select"))))
  )), width = 800, height = 1400)
  watch_selections(s)

  # A tap on a box, with brushing on, is passed through to the box as a click.
  brush_around(s, "box", ".glyph-box-rect", "d.g === 'b'")
  expect_identical(current(s, "box"), which(groups$g == "b" & !is.na(groups$v)))
  brush_over(s, "box")
  expect_identical(current(s, "box"), which(!is.na(groups$v)))

  brush_over(s, "sina")
  expect_identical(current(s, "sina"), which(!is.na(groups$v)))
  brush_around(s, "sina", ".marks-sina circle", "d.g === 'c'")
  expect_identical(current(s, "sina"), which(groups$g == "c" & !is.na(groups$v)))

  # The first bin holds every value up to its upper edge.
  upper <- unlist(js(s, "document.querySelector('#hist .glyph-bin').__data__['.x1']"))
  click_on(s, "hist", ".glyph-bin", "true")
  expect_identical(current(s, "hist"), which(groups$v <= upper))
  expect_length(page_errors(s), 0)
})

test_that("click and legend selections report rows, and clearing reports NULL", {
  skip_if_no_browser()
  s <- open_page(save_widgets(list(
    click = render(suppressWarnings(compile(
      glyph(gaps, x = a, y = b) |> mark_point(color = grp) |> interact(click = "select") |>
        selection("legend", type = "legend")))),
    brush = render(suppressWarnings(compile(
      glyph(gaps, x = a, y = b) |> mark_point() |> interact(brush = TRUE))))
  )), width = 800, height = 1000)
  watch_selections(s)

  click_on(s, "click", ".marks-point circle", "d.a === 3.1")
  expect_identical(current(s, "click"), 4L)
  # Clicking the selected point again clears the selection.
  click_on(s, "click", ".marks-point circle", "d.a === 3.1")
  expect_null(current(s, "click"))

  # Hiding group "q" leaves the rows of "p" and "r" selected.
  click_on(s, "click", ".legend-item rect", "d === 'q'")
  expect_identical(current(s, "click"), intersect(kept, which(gaps$grp != "q")))
  click_on(s, "click", ".legend-item rect", "d === 'q'")
  expect_null(current(s, "click"))

  # One value per brush, sent when it ends, not while it is dragged.
  n <- length(reported(s, "brush"))
  brush_over(s, "brush")
  expect_length(reported(s, "brush"), n + 1)
  expect_identical(current(s, "brush"), kept)

  # The Clear selection button, Escape and a click on an empty spot all clear it.
  btn <- centre_of(s, "#brush .glyph-clear-selection")
  click_at(s, btn[1], btn[2])
  expect_null(current(s, "brush"))
  brush_over(s, "brush")
  s$Input$dispatchKeyEvent(type = "keyDown", key = "Escape", code = "Escape", windowsVirtualKeyCode = 27)
  wait_until(s, "window.__selections.brush.at(-1) === null")
  brush_over(s, "brush", to = c(0.5, 1))
  expect_identical(current(s, "brush"), intersect(kept, which(gaps$a < 3)))
  # The top right corner of the plot, outside the brush and away from every
  # point.
  corner <- unlist(js(s, "(() => { const b = document.querySelector('#brush .brush .overlay').getBoundingClientRect();
    return [b.right - 3, b.top + 3]; })()"))
  click_at(s, corner[1], corner[2])
  expect_null(current(s, "brush"))

  # A resize redraws the plot but keeps the brush and its selection, and
  # reports nothing new (#57).
  brush_over(s, "brush")
  expect_identical(current(s, "brush"), kept)
  sent <- length(reported(s, "brush"))
  js(s, "document.querySelector('#brush .html-widget').style.width = '500px'; window.dispatchEvent(new Event('resize')); true")
  wait_until(s, "document.querySelector('#brush svg').getBoundingClientRect().width < 510")
  Sys.sleep(0.3)
  expect_length(reported(s, "brush"), sent)
  expect_true(js(s, "!!d3.brushSelection(document.querySelector('#brush .brush'))"))
  expect_length(page_errors(s), 0)
})

test_that("a facet grid reports one vector and a layout one entry per panel", {
  skip_if_no_browser()
  scatter <- glyph(gaps, x = a, y = b) |> mark_point() |> interact(brush = TRUE)
  boxes <- glyph(mtcars, x = factor(cyl), y = mpg) |> mark_boxplot() |> interact(click = "select")
  s <- open_page(save_widgets(list(
    facets = render(suppressWarnings(compile(scatter |> facet(cols = grp)))),
    named = render(suppressWarnings(compile(compose(scatter = scatter, boxes = boxes)))),
    nested = render(suppressWarnings(compile(compose(scatter, compose(boxes, scatter))))),
    linked = render(suppressWarnings(compile(compose(scatter, scatter, linked_selections = TRUE))))
  )), width = 1000, height = 1900)
  watch_selections(s)

  # Panels are in sorted order: p, q, r.
  brush_over(s, "facets", n = 1)
  expect_identical(current(s, "facets"), intersect(kept, which(gaps$grp == "p")))
  brush_over(s, "facets", n = 3)
  expect_identical(current(s, "facets"), intersect(kept, which(gaps$grp %in% c("p", "r"))))

  click_on(s, "named", ".glyph-box-rect", "d['.g_boxplot_1_x'] === '6'")
  expect_identical(current(s, "named"), list(scatter = NULL, boxes = which(mtcars$cyl == 6)))
  brush_over(s, "named")
  expect_identical(current(s, "named"), list(scatter = kept, boxes = which(mtcars$cyl == 6)))
  # A click outside a brushed plot clears its brush, here by selecting
  # another box.
  click_on(s, "named", ".glyph-box-rect", "d['.g_boxplot_1_x'] === '4'")
  expect_identical(current(s, "named"), list(scatter = NULL, boxes = which(mtcars$cyl == 4)))
  click_on(s, "named", ".glyph-box-rect", "d['.g_boxplot_1_x'] === '4'")
  expect_null(current(s, "named"))

  # The second brushable plot is the scatter inside the inner layout.
  brush_over(s, "nested", n = 2)
  expect_identical(current(s, "nested"), list(NULL, list(NULL, kept)))

  # A linked panel highlights the selection but reports only its own.
  brush_over(s, "linked", n = 1, to = c(0.5, 1))
  expect_identical(current(s, "linked"), list(intersect(kept, which(gaps$a < 3)), NULL))
  expect_true(js(s, "[...document.querySelectorAll('#linked .glyph-plot')][1].querySelectorAll('circle[opacity=\"0.15\"]').length > 0"))
  expect_length(page_errors(s), 0)
})

test_that("a brush on a date axis reports the rows of those dates (#39)", {
  skip_if_no_browser()
  econ <- data.frame(
    date = seq(as.Date("1967-07-01"), by = "month", length.out = 24),
    unemploy = seq(2900, by = 50, length.out = 24)
  )
  s <- open_page(save_widgets(list(
    dates = render(glyph(econ, x = date, y = unemploy) |> mark_point() |> interact(brush = TRUE))
  )), timezone = "America/Los_Angeles")
  watch_selections(s)
  brush_around(s, "dates", ".marks-point circle", "d.date < new Date(Date.UTC(1968, 6, 1))")
  expect_identical(current(s, "dates"), which(econ$date < as.Date("1968-07-01")))
  expect_length(page_errors(s), 0)
})

test_that("a brush on a reversed axis reports the rows under it (#53)", {
  skip_if_no_browser()
  s <- open_page(save_widgets(list(
    flipped = render(glyph(mtcars, x = wt, y = mpg) |> mark_point() |> interact(brush = TRUE) |>
      set_scale("y", reverse = TRUE)),
    grid = render(glyph(mtcars, x = wt, y = mpg) |> mark_point() |> interact(brush = TRUE) |>
      set_scale("y", reverse = TRUE) |> facet(rows = cyl, cols = gear, free_scales = "y"))
  )), width = 800, height = 1000)
  watch_selections(s)
  # The top half of a reversed y axis holds its smaller values.
  dom <- function(id, n = 1) unlist(js(s, sprintf(
    "document.querySelectorAll('#%s .glyph-plot')[%d].__glyphScales.y.domain()", id, n - 1)))
  brush_over(s, "flipped", to = c(1, 0.5))
  expect_identical(current(s, "flipped"), which(mtcars$mpg <= mean(dom("flipped"))))
  # In a facet panel (4 cylinders, 4 gears), on its row's domain.
  brush_over(s, "grid", to = c(1, 0.5), n = 2)
  expect_identical(current(s, "grid"),
                   which(mtcars$cyl == 4 & mtcars$gear == 4 & mtcars$mpg <= mean(dom("grid", 2))))
  expect_length(page_errors(s), 0)
})

test_that("a resize keeps brushes, clicked marks and legend filtering, and reports nothing (#57)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  s <- open_page(save_widgets(list(
    single = render(p |> interact(brush = TRUE)),
    reversed = render(p |> interact(brush = TRUE) |> set_scale("y", reverse = TRUE)),
    grid = render(p |> interact(brush = TRUE) |> facet(rows = cyl, cols = gear, free_scales = "y")),
    linked = render(compose(p |> interact(brush = TRUE), glyph(mtcars, x = hp, y = qsec) |> mark_point() |>
      interact(brush = TRUE), linked_selections = TRUE)),
    click = render(p |> interact(click = "select")),
    legend = render(glyph(mtcars, x = wt, y = mpg) |> mark_point(color = factor(cyl)) |>
      selection("legend", type = "legend"))
  )), width = 800, height = 2800)
  watch_selections(s)

  # Each plot's brushes (per panel): the data range each covers (null when
  # none), and every point's opacity, as drawn.
  state <- function(id) js(s, sprintf("[...document.querySelectorAll('#%s .glyph-plot')].map(g => {
    const b = g.querySelector('.brush'), sel = b && d3.brushSelection(b), sc = g.__glyphScales;
    return { range: sel ? [sc.x.invert(sel[0][0]), sc.x.invert(sel[1][0]), sc.y.invert(sel[0][1]), sc.y.invert(sel[1][1])].map(Number) : null,
             opacity: [...g.querySelectorAll('.marks-point circle')].map(c => c.getAttribute('opacity')) };
  })", id))
  resize <- function(id, width) {
    js(s, sprintf("(() => { const w = document.querySelector('#%s .html-widget'); w.style.width = '%dpx';
      window.dispatchEvent(new Event('resize')); return true; })()", id, width))
    wait_until(s, sprintf("[...document.querySelectorAll('#%s .glyph-plot')].every(g =>
      g.ownerSVGElement.getBoundingClientRect().width < %d)", id, width + 10))
    Sys.sleep(0.3)
  }
  # Selects in div `id` with `select()`, then resizes it: the brushes cover
  # the same data, the same points are highlighted, and nothing more is
  # reported.
  check <- function(id, select) {
    select()
    before <- state(id)
    sent <- reported(s, id)
    expect_false(is.null(current(s, id)), label = paste(id, "selected"))
    resize(id, 450)
    after <- state(id)
    expect_identical(reported(s, id), sent, label = paste(id, "reports nothing new"))
    for (k in seq_along(before)) {
      if (is.null(before[[k]]$range)) {
        expect_null(after[[k]]$range, label = paste(id, "panel", k, "has no brush"))
      } else {
        expect_equal(unlist(after[[k]]$range), unlist(before[[k]]$range), tolerance = 1e-6,
                     label = paste(id, "panel", k, "brush range"))
      }
      expect_identical(after[[k]]$opacity, before[[k]]$opacity, label = paste(id, "panel", k, "highlight"))
    }
    expect_true(any(vapply(after, function(p) !is.null(p$range) || length(unique(unlist(p$opacity))) > 1, TRUE)))
  }

  # Brushes start just inside the plot, so the drag doesn't begin outside it.
  inside <- c(0.02, 0.02)
  check("single", function() brush_over(s, "single", from = inside, to = c(0.5, 1)))
  # A second resize keeps it too, and the selection can still be cleared.
  # (Before any click elsewhere on the page, which would clear the brush.)
  rows <- current(s, "single")
  resize("single", 380)
  expect_identical(current(s, "single"), rows)
  expect_true(js(s, "!!d3.brushSelection(document.querySelector('#single .brush'))"))
  btn <- centre_of(s, "#single .glyph-clear-selection")
  click_at(s, btn[1], btn[2])
  expect_null(current(s, "single"))
  check("reversed", function() brush_over(s, "reversed", from = inside, to = c(1, 0.5)))
  # Panel 2 of the grid: 4 cylinders, 4 gears.
  check("grid", function() brush_over(s, "grid", from = inside, to = c(1, 0.6), n = 2))
  # The linked panel still highlights the first panel's rows after the resize.
  check("linked", function() brush_over(s, "linked", from = inside, to = c(0.5, 1), n = 1))
  expect_true(js(s, "[...document.querySelectorAll('#linked .glyph-plot')][1].querySelectorAll('circle[opacity=\"0.15\"]').length > 0"))
  check("click", function() click_on(s, "click", ".marks-point circle", "d.mpg === 21.4"))
  check("legend", function() click_on(s, "legend", ".legend-item rect", "d === '6'"))
  expect_identical(js(s, "[...document.querySelectorAll('#legend .legend-item')].map(e => e.style.opacity)"),
                   list("1", "0.35", "1"))
  expect_length(page_errors(s), 0)
})
