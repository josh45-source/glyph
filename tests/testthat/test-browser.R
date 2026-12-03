# Each test here covers a bug we've had in the browser. See helper-browser.R
# for how they run and when they're skipped.

shapes <- data.frame(
  id = rep(c("tri", "square", "notch"), times = c(3, 4, 6)),
  x = c(0, 2, 1, 3, 5, 5, 3, 6, 9, 9, 7.5, 6, 6),
  y = c(0, 0, 2, 0, 0, 2, 2, 0, 0, 3, 1.5, 3, 0.5)
)

test_that("plots draw at all (the 0.1.0 blank plot)", {
  skip_if_no_browser()
  point <- glyph(mtcars, x = wt, y = mpg) |> mark_point(color = factor(cyl))
  bar <- glyph(mtcars, x = factor(cyl), y = mpg) |> mark_bar()
  widgets <- list(
    point = render(point),
    line = render(glyph(data.frame(x = 1:20, y = cumsum(sin(1:20))), x = x, y = y) |> mark_line()),
    bar = render(bar),
    facet = render(point |> facet(cols = am)),
    compose = render(compose(point, bar)),
    boxplot = render(glyph(mtcars, x = factor(cyl), y = mpg) |> mark_boxplot()),
    histogram = render(glyph(mtcars, x = mpg) |> mark_histogram()),
    polygon = render(glyph(shapes, x = x, y = y) |> mark_polygon(group = id))
  )
  s <- open_page(save_widgets(widgets), width = 1000, height = 800)
  counts <- js(s, "Object.fromEntries([...document.querySelectorAll('body > div[id]')].map(d =>
    [d.id, d.querySelectorAll('g.glyph-plot circle:not(.glyph-outlier), g.glyph-plot .marks-bar rect, path.marks-line, .glyph-box, .glyph-bin, .glyph-polygon').length]))")
  expect_equal(counts$point, 32)
  expect_equal(counts$line, 1)
  expect_equal(counts$bar, 32)
  expect_equal(counts$facet, 32)
  expect_equal(counts$compose, 64)
  expect_equal(counts$boxplot, 3)
  expect_gt(counts$histogram, 3)
  expect_equal(counts$polygon, 3)
  expect_length(page_errors(s), 0)
})

test_that("slide-animated bars end at their full height", {
  skip_if_no_browser()
  df <- data.frame(g = c("a", "b", "c", "d"), v = c(3, 7, 5, 9))
  bars <- glyph(df, x = g, y = v) |> mark_bar()
  s <- open_page(save_widgets(list(
    still = render(bars),
    slide = render(bars |> animate(transition = "slide", stagger = 30))
  )))
  geometry <- function(id) unlist(js(s, sprintf(
    "[...document.querySelectorAll('#%s .marks-bar rect')].flatMap(r => [+r.getAttribute('y'), +r.getAttribute('height')])", id)))
  # Wait until the animation has finished: the bars stop changing.
  repeat { g1 <- geometry("slide"); Sys.sleep(0.3); if (identical(g1, geometry("slide"))) break }
  # The animation ends exactly where the bars are drawn without one.
  expect_equal(geometry("slide"), geometry("still"))
  heights <- geometry("slide")[c(FALSE, TRUE)]
  expect_true(all(heights > 0))
})

test_that("bars, areas and histograms start at zero (#29)", {
  skip_if_no_browser()
  df <- data.frame(g = c("a", "b", "c", "d"), v = c(3, 7, 5, 9))
  signed <- data.frame(g = c("a", "b", "c"), v = c(-3, 5, 2))
  series <- data.frame(t = 1:6, v = c(4, 6, 5, 8, 7, 9))
  s <- open_page(save_widgets(list(
    bar = render(glyph(df, x = g, y = v) |> mark_bar()),
    signed = render(glyph(signed, x = g, y = v) |> mark_bar()),
    area = render(glyph(series, x = t, y = v) |> mark_area()),
    histogram = render(glyph(mtcars, x = mpg) |> mark_histogram()),
    domain = render(glyph(df, x = g, y = v) |> mark_bar() |> set_scale("y", domain = c(2, 10))),
    point = render(glyph(df, x = v, y = v) |> mark_point()),
    line = render(glyph(series, x = t, y = v) |> mark_line())
  )), width = 800, height = 3200)
  js(s, AXIS_JS)
  # Each bar's two ends, in data units: [value end, baseline end].
  bar_ends <- function(id) {
    ends <- js(s, sprintf("(() => { const root = document.getElementById('%s'), y = axisMap('y', root);
      return [...root.querySelectorAll('.marks-bar rect')].map(r =>
        [y(+r.getAttribute('y')), y(+r.getAttribute('y') + +r.getAttribute('height'))]); })()", id))
    lapply(ends, unlist)
  }
  lowest_tick <- function(id) js(s, sprintf(
    "Math.min(...[...document.querySelectorAll('#%s .axis-y .tick text')].map(t => parseFloat(t.textContent.replace('\u2212', '-'))))", id))

  # Bars run from zero to their value, so every bar has its height.
  ends <- bar_ends("bar")
  expect_equal(vapply(ends, `[`, numeric(1), 1), df$v, tolerance = 0.05)
  expect_equal(vapply(ends, `[`, numeric(1), 2), rep(0, 4), tolerance = 0.05)

  # A negative bar hangs down from zero.
  ends <- bar_ends("signed")
  expect_equal(vapply(ends, function(e) min(e), numeric(1)), pmin(signed$v, 0), tolerance = 0.05)
  expect_equal(vapply(ends, function(e) max(e), numeric(1)), pmax(signed$v, 0), tolerance = 0.05)

  # The area is filled down to zero.
  area_bottom <- js(s, "(() => { const root = document.getElementById('area'), y = axisMap('y', root);
    const ys = root.querySelector('path.marks-area').getAttribute('d').match(/-?[\\d.]+(e-?\\d+)?/g).map(Number).filter((v, i) => i % 2 === 1);
    return y(Math.max(...ys)); })()")
  expect_equal(area_bottom, 0, tolerance = 0.05)

  # Histogram counts start at zero.
  expect_equal(lowest_tick("histogram"), 0)

  # A domain set with set_scale() wins: the axis starts at 2, and bars rise from
  # the bottom of the plot.
  expect_equal(lowest_tick("domain"), 2)
  ends <- bar_ends("domain")
  expect_equal(vapply(ends, `[`, numeric(1), 1), df$v, tolerance = 0.05)
  expect_equal(vapply(ends, `[`, numeric(1), 2), rep(2, 4), tolerance = 0.05)

  # Points and lines don't get a zero baseline.
  expect_gt(lowest_tick("point"), 0)
  expect_gt(lowest_tick("line"), 0)
  expect_length(page_errors(s), 0)
})

test_that("the x axis is visible in a wide, short container (#17)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  for (plot in list(p, p |> facet(cols = am))) {
    s <- open_page(save_page(plot), width = 1200, height = 320)
    bottoms <- js(s, "(() => {
      const labels = [...document.querySelectorAll('.axis-x .tick text')].map(t => t.getBoundingClientRect().bottom);
      return { labels: Math.max(...labels), widget: document.querySelector('.html-widget').getBoundingClientRect().bottom,
               view: innerHeight, n: labels.length };
    })()")
    expect_gt(bottoms$n, 0)
    expect_lte(bottoms$labels, bottoms$widget)
    expect_lte(bottoms$labels, bottoms$view)
  }
})

test_that("boxes are drawn at the quartiles", {
  skip_if_no_browser()
  s <- open_page(save_page(glyph(mtcars, x = factor(cyl), y = mpg) |> mark_boxplot()))
  js(s, AXIS_JS)
  drawn <- js(s, "(() => { const y = axisMap('y');
    return [...document.querySelectorAll('.glyph-box')]
      .map(b => ({ x: +b.querySelector('rect').getAttribute('x'),
                   upper: y(+b.querySelector('rect').getAttribute('y')),
                   lower: y(+b.querySelector('rect').getAttribute('y') + +b.querySelector('rect').getAttribute('height')),
                   median: y(+b.querySelector('.glyph-median').getAttribute('y1')) }))
      .sort((a, b) => a.x - b.x); })()")
  for (i in seq_along(drawn)) {
    q <- stats::quantile(mtcars$mpg[mtcars$cyl == c(4, 6, 8)[i]], c(0.25, 0.5, 0.75), names = FALSE)
    expect_equal(c(drawn[[i]]$lower, drawn[[i]]$median, drawn[[i]]$upper), q, tolerance = 0.01)
  }
})

test_that("histogram bars count every row, in the right bins", {
  skip_if_no_browser()
  s <- open_page(save_page(glyph(mtcars, x = mpg) |> mark_histogram()))
  js(s, AXIS_JS)
  bins <- js(s, "(() => { const x = axisMap('x'), y = axisMap('y');
    return [...document.querySelectorAll('.glyph-bin')].map(r => {
      const rx = +r.getAttribute('x'), w = +r.getAttribute('width'), ry = +r.getAttribute('y'), h = +r.getAttribute('height');
      return { x0: x(rx - 0.5), x1: x(rx + w + 0.5), count: y(ry) - y(ry + h) };
    }).sort((a, b) => a.x0 - b.x0); })()")
  # Sturges bins on pretty breaks, closed on the right, as hist() makes them.
  breaks <- pretty(range(mtcars$mpg), n = grDevices::nclass.Sturges(mtcars$mpg), min.n = 1)
  expected <- as.vector(table(cut(mtcars$mpg, breaks, right = TRUE, include.lowest = TRUE)))
  counts <- vapply(bins, `[[`, numeric(1), "count")
  expect_equal(round(sum(counts)), nrow(mtcars))
  expect_equal(round(counts), expected[expected > 0])
  edges <- vapply(bins, `[[`, numeric(1), "x0")
  expect_equal(edges, utils::head(breaks, -1)[expected > 0], tolerance = 0.01)
})

test_that("polygon vertices are drawn where the data puts them", {
  skip_if_no_browser()
  s <- open_page(save_page(glyph(shapes, x = x, y = y) |> mark_polygon(group = id)))
  js(s, AXIS_JS)
  drawn <- js(s, "(() => { const x = axisMap('x'), y = axisMap('y');
    return [...document.querySelectorAll('.glyph-polygon')].map(p =>
      p.getAttribute('d').replace(/[MZ]/g, '').split('L').map(pt => { const [a, b] = pt.split(',').map(Number); return [x(a), y(b)]; })); })()")
  expect_length(drawn, 3)
  for (poly in drawn) {
    pts <- do.call(rbind, lapply(poly, unlist))
    want <- shapes[shapes$id == c("tri", "square", "notch")[match(nrow(pts), c(3, 4, 6))], c("x", "y")]
    expect_equal(unname(pts), unname(as.matrix(want)), tolerance = 0.01)
  }
})

test_that("a widget keeps one tooltip through repeated resizes (#23)", {
  skip_if_no_browser()
  s <- open_page(save_page(
    glyph(mtcars, x = wt, y = mpg) |> mark_point() |> interact(tooltip = TRUE, brush = TRUE, zoom = TRUE)
  ))
  sizes <- list(c(900, 650), c(600, 500), c(1100, 700), c(450, 600), c(800, 400),
                c(1000, 750), c(700, 700), c(520, 380), c(1200, 600), c(800, 600))
  for (wh in sizes) {
    s$Emulation$setDeviceMetricsOverride(width = wh[1], height = wh[2], deviceScaleFactor = 1, mobile = FALSE)
    Sys.sleep(0.3)
  }
  expect_equal(js(s, "document.querySelectorAll('.glyph-tooltip').length"), 1)
  # It still works: hovering a point shows its values.
  xy <- centre_of(s, ".marks-point circle")
  mouse(s, "mouseMoved", xy[1], xy[2])
  wait_until(s, "[...document.querySelectorAll('.glyph-tooltip')].some(t => t.style.opacity === '1')")
  expect_match(js(s, "document.querySelector('.glyph-tooltip').textContent"), "wt: ")
  expect_length(page_errors(s), 0)
})

test_that("knitted documents embed working widgets", {
  skip_if_no_browser()
  skip_if_not(rmarkdown::pandoc_available(), "pandoc is not available")
  dir <- withr::local_tempdir()
  rmd <- file.path(dir, "doc.Rmd")
  writeLines(c(
    "---", "title: Widgets", "output: html_document", "---", "",
    "```{r}", "library(glyph)", "glyph(mtcars, x = wt, y = mpg) |> mark_point()", "```", "",
    "Some text between the plots.", "",
    "```{r}", "glyph(mtcars, x = factor(cyl), y = mpg) |> mark_boxplot()", "```"
  ), rmd)
  html <- rmarkdown::render(rmd, quiet = TRUE, envir = new.env())
  s <- open_page(html, width = 1000, height = 900)
  widgets <- js(s, "[...document.querySelectorAll('.html-widget')].map(w => {
    const svg = w.querySelector('svg');
    return { marks: w.querySelectorAll('.marks-point circle, .glyph-box').length,
             spill: svg.getBoundingClientRect().bottom - w.getBoundingClientRect().bottom };
  })")
  expect_length(widgets, 2)
  expect_equal(widgets[[1]]$marks, 32)
  expect_equal(widgets[[2]]$marks, 3)
  # Plots stay inside their box instead of running into the text (#18).
  expect_true(all(vapply(widgets, `[[`, numeric(1), "spill") <= 1))
  expect_length(page_errors(s), 0)
})

test_that("Clear selection shows only during a selection and clears it (#26)", {
  skip_if_no_browser()
  s <- open_page(save_page(
    compose(glyph(mtcars, x = wt, y = mpg) |> mark_point() |> interact(brush = TRUE, zoom = TRUE),
            glyph(mtcars, x = factor(cyl), y = mpg) |> mark_boxplot(),
            linked_selections = TRUE)
  ), width = 1000, height = 500)
  opacities <- function() js(s, "[...document.querySelectorAll('g.glyph-plot [opacity]')].map(e => e.getAttribute('opacity')).join()")
  shown <- function() js(s, "[...document.querySelectorAll('.glyph-clear-selection')].filter(b => b.style.display !== 'none').length")
  overlay <- unlist(js(s, "(() => { const b = document.querySelector('.brush .overlay').getBoundingClientRect(); return [b.left, b.top, b.width, b.height]; })()"))
  at <- function(f) overlay[1:2] + overlay[3:4] * f
  before <- opacities()
  expect_equal(shown(), 0)

  drag(s, at(0.15), at(0.6))
  wait_until(s, "!!d3.brushSelection(document.querySelector('.brush'))")
  expect_equal(shown(), 1)
  expect_false(identical(opacities(), before))
  btn <- centre_of(s, ".glyph-clear-selection")
  click_at(s, btn[1], btn[2])
  wait_until(s, "!d3.brushSelection(document.querySelector('.brush'))")
  # Every mark is back, in the linked boxplot panel too.
  expect_identical(opacities(), before)
  expect_equal(shown(), 0)

  # Escape clears it as well.
  drag(s, at(0.15), at(0.6))
  wait_until(s, "!!d3.brushSelection(document.querySelector('.brush'))")
  s$Input$dispatchKeyEvent(type = "keyDown", key = "Escape", code = "Escape", windowsVirtualKeyCode = 27)
  wait_until(s, "!d3.brushSelection(document.querySelector('.brush'))")
  expect_identical(opacities(), before)
  expect_equal(shown(), 0)
  expect_length(page_errors(s), 0)
})

test_that("Reset zoom returns the plot to its original view", {
  skip_if_no_browser()
  s <- open_page(save_page(
    glyph(mtcars, x = wt, y = mpg) |> mark_point() |> interact(tooltip = TRUE, brush = TRUE, zoom = TRUE)
  ))
  view <- function() unlist(js(s, "(() => { const m = document.querySelector('g.glyph-plot').transform.baseVal.consolidate().matrix;
    return [m.a, m.b, m.c, m.d, m.e, m.f]; })()"))
  original <- view()
  centre <- centre_of(s, ".brush .overlay")
  mouse(s, "mouseWheel", centre[1], centre[2], deltaX = 0, deltaY = -400)
  wait_until(s, sprintf("document.querySelector('g.glyph-plot').transform.baseVal.consolidate().matrix.a > %f", original[1] * 1.1))
  btn <- centre_of(s, ".glyph-zoom-reset")
  click_at(s, btn[1], btn[2])
  # The reset is animated on a small plot like this one.
  wait_until(s, sprintf("Math.abs(document.querySelector('g.glyph-plot').transform.baseVal.consolidate().matrix.a - %f) < 1e-9", original[1]))
  Sys.sleep(0.4)
  expect_equal(view(), original, tolerance = 1e-9)
  expect_length(page_errors(s), 0)
})

test_that("dates and date-times are spread along their axis, in any time zone (#39)", {
  skip_if_no_browser()
  # Monthly dates, as in ggplot2::economics, which drew every point at x = 0.
  econ <- data.frame(
    date = seq(as.Date("1967-07-01"), by = "month", length.out = 24),
    unemploy = seq(2900, by = 50, length.out = 24)
  )
  days <- data.frame(date = as.Date("2024-01-01") + 0:9, v = 1:10)
  # Hours across the start of daylight saving time in New York.
  times <- data.frame(t = as.POSIXct("2024-03-10 00:00", tz = "America/New_York") + 3600 * 0:5, v = 1:6)
  # A browser eight hours behind UTC, where a date read as local time would
  # show the day before.
  s <- open_page(save_widgets(list(
    point = render(glyph(econ, x = date, y = unemploy) |> mark_point() |> interact(tooltip = TRUE)),
    line = render(glyph(econ, x = date, y = unemploy) |> mark_line()),
    days = render(glyph(days, x = date, y = v) |> mark_point()),
    time = render(glyph(times, x = t, y = v) |> mark_point() |> interact(tooltip = TRUE)),
    ydate = render(glyph(econ, x = unemploy, y = date) |> mark_point())
  )), width = 800, height = 2300, timezone = "America/Los_Angeles")
  positions <- function(id, attr) {
    unlist(js(s, sprintf("[...document.querySelectorAll('#%s circle')].map(c => +c.getAttribute('%s'))", id, attr)))
  }

  # Each date at its own place, in date order.
  x <- positions("point", "cx")
  expect_length(unique(x), nrow(econ))
  expect_true(all(diff(x) > 0))
  expect_true(all(diff(positions("time", "cx")) > 0))
  expect_true(all(diff(positions("ydate", "cy")) < 0))
  expect_false(js(s, "document.querySelector('#line path.marks-line').getAttribute('d').includes('NaN')"))

  # Daily ticks fall on UTC midnights, each where the point for that day is
  # (d3 draws ticks half a pixel over, for a crisp line). At this scale eight
  # hours is about 17 pixels. Ticks in the padding past the first and last
  # days (#66) have no point.
  ticks <- js(s, "(() => {
    const points = [...document.querySelectorAll('#days circle')];
    return [...document.querySelectorAll('#days .axis-x .tick')].map(t => {
      const p = points.find(c => +c.__data__.date === +t.__data__);
      return { midnight: t.__data__.getUTCHours() === 0,
               gap: p ? Math.abs(+t.getAttribute('transform').match(/translate\\(([-\\d.e]+)/)[1] - +p.getAttribute('cx')) : null };
    }); })()")
  expect_gt(length(ticks), 3)
  for (t in ticks) expect_true(t$midnight)
  at_points <- Filter(function(t) !is.null(t$gap), ticks)
  expect_gt(length(at_points), 3)
  for (t in at_points) expect_lt(t$gap, 1)

  # Tooltips read as R prints the values: not a day early, not in the
  # browser's time zone.
  tooltip <- function(id, i) {
    js(s, sprintf("document.querySelectorAll('#%s circle')[%d].dispatchEvent(new MouseEvent('mouseover', { bubbles: true })); true", id, i - 1))
    wait_until(s, "[...document.querySelectorAll('.glyph-tooltip')].some(t => t.style.opacity === '1')")
    text <- js(s, "[...document.querySelectorAll('.glyph-tooltip')].find(t => t.style.opacity === '1').textContent")
    js(s, sprintf("document.querySelectorAll('#%s circle')[%d].dispatchEvent(new MouseEvent('mouseout', { bubbles: true })); true", id, i - 1))
    wait_until(s, "![...document.querySelectorAll('.glyph-tooltip')].some(t => t.style.opacity === '1')")
    text
  }
  expect_match(tooltip("point", 1), "date: 1967-07-01")
  expect_match(tooltip("time", 4), "t: 2024-03-10 04:00")
  expect_length(page_errors(s), 0)
})

test_that("lines and areas show the tooltip of the point under the pointer (#42)", {
  skip_if_no_browser()
  econ <- data.frame(date = seq(as.Date("1967-07-01"), by = "month", length.out = 12),
                     unemploy = c(2944, 2945, 2958, 3143, 3066, 3018, 2878, 3001, 2877, 2709, 2740, 2938))
  # Rows out of order along x.
  unsorted <- data.frame(x = c(5, 1, 4, 2, 3), y = c(50, 10, 40, 20, 30))
  # Two lines that cross, with the same x values.
  two <- data.frame(x = rep(1:10, 2), y = c(1:10, 10:1), g = rep(c("a", "b"), each = 10))
  s <- open_page(save_widgets(list(
    auto = render(glyph(econ, x = date, y = unemploy) |> mark_line() |> interact(tooltip = TRUE)),
    template = render(glyph(econ, x = date, y = unemploy) |> mark_line() |> interact(tooltip = "{date}: {unemploy}")),
    unsorted = render(glyph(unsorted, x = x, y = y) |> mark_line() |> interact(tooltip = TRUE)),
    two = render(glyph(two, x = x, y = y) |> mark_line(color = g) |> interact(tooltip = TRUE)),
    area = render(glyph(unsorted, x = x, y = y) |> mark_area() |> interact(tooltip = TRUE)),
    brushed = render(glyph(econ, x = date, y = unemploy) |> mark_line() |> mark_point(data = econ[1:2, ]) |>
                       interact(tooltip = TRUE, brush = TRUE))
  )), height = 2600)

  # The page position of the drawn vertex for row `i` of the `k`th line or
  # area in div `id`, moved by (dx, dy). Each path segment ends at a vertex.
  vertex <- function(id, i, k = 1, dx = 0, dy = 0) {
    unlist(js(s, sprintf(
      "(() => { const p = document.querySelectorAll('#%s .marks-line, #%s .marks-area')[%d];
                const v = p.getAttribute('d').split(/[A-Za-z]/).filter(x => x).map(seg => seg.split(',').slice(-2).map(Number))[%d];
                const m = p.getScreenCTM();
                return [m.a * v[0] + m.c * v[1] + m.e + %f, m.b * v[0] + m.d * v[1] + m.f + %f]; })()",
      id, id, k - 1, i - 1, dx, dy)))
  }
  visible <- "[...document.querySelectorAll('.glyph-tooltip')].find(t => t.style.opacity === '1')"
  hover <- function(xy) {
    mouse(s, "mouseMoved", xy[1], xy[2])
    wait_until(s, sprintf("!!%s", visible))
    text <- js(s, sprintf("%s.textContent", visible))
    mouse(s, "mouseMoved", 795, 2595)
    wait_until(s, sprintf("!%s", visible))
    text
  }

  # Near a point, not on it.
  expect_match(hover(vertex("auto", 4, dx = 4)), "date: 1967-10-01unemploy: 3143", fixed = TRUE)
  expect_match(hover(vertex("template", 9, dx = -4)), "^1968-03-01: 2877$")
  # Row 3 is x = 4, between rows 5 and 4 along the line.
  expect_match(hover(vertex("unsorted", 3, dx = 3)), "x: 4y: 40", fixed = TRUE)
  # At x = 3 line a is at 3 and line b at 8: the pointer is just below b's
  # point, so b's point, not the first row at x = 3.
  expect_match(hover(vertex("two", 3, k = 2, dy = 5)), "x: 3y: 8g: b", fixed = TRUE)
  expect_match(hover(vertex("two", 3, k = 1, dy = -5)), "x: 3y: 3g: a", fixed = TRUE)
  expect_match(hover(vertex("area", 1, dx = -3)), "x: 5y: 50", fixed = TRUE)
  # A brush covers the line; away from the points, the line still answers.
  expect_match(hover(vertex("brushed", 7, dy = 6)), "date: 1968-01-01unemploy: 2878", fixed = TRUE)
  # The dot sits on the point, in the line's colour.
  mouse(s, "mouseMoved", vertex("two", 6, k = 2)[1], vertex("two", 6, k = 2)[2])
  wait_until(s, sprintf("!!%s", visible))
  dot <- js(s, "(() => { const d = document.querySelectorAll('#two .glyph-line-dot')[0], b = d.getBoundingClientRect();
                         return [b.left + b.width / 2, b.top + b.height / 2, d.getAttribute('fill'),
                                 document.querySelectorAll('#two .marks-line')[1].getAttribute('stroke')]; })()")
  expect_equal(unlist(dot[1:2]), vertex("two", 6, k = 2), tolerance = 1)
  expect_identical(dot[[3]], dot[[4]])

  # One tooltip per widget, as for other marks.
  expect_equal(js(s, "document.querySelectorAll('.glyph-tooltip').length"), 6)
  expect_length(page_errors(s), 0)
})

test_that("tooltips show above dashboard cards, next to the pointer (#43)", {
  skip_if_no_browser()
  # Laid out as a Quarto dashboard: a body that doesn't scroll, and a card
  # whose body is its own layer (z-index 4), with overflow. The tooltip used
  # to be drawn under it.
  dir <- withr::local_tempdir()
  file <- file.path(dir, "page.html")
  # A tooltip big enough to reach the window's edge from the last point.
  df <- data.frame(x = 1:20, y = c(20:2, 0), note = "a note long enough to make the tooltip wide")
  widget <- render(glyph(df, x = x, y = y) |> mark_point() |>
                     interact(tooltip = "x: {x}\ny: {y}\n{note}\n{note}\n{note}\n{note}"))
  htmltools::save_html(htmltools::tagList(
    htmltools::tags$style(
      "html, body { margin: 0; height: 100%; overflow: hidden; }
       body { display: flex; }
       .card { flex: 1; display: flex; position: relative; overflow: auto; margin: 16px; }
       .card-body { flex: 1; display: flex; z-index: 4; overflow: hidden; }
       .card-body > * { flex: 1; }
       .card.full-screen { position: fixed; inset: 40px 16px 16px; z-index: 1070; }"),
    htmltools::div(class = "card", htmltools::div(class = "card-body", widget))
  ), file, libdir = "lib")
  s <- open_page(file, width = 700, height = 450)

  # Hovers the point with the given x, and returns where the tooltip is
  # relative to the pointer, whether it is in the window, and whether it is
  # what is drawn at its centre.
  hover <- function(x) {
    xy <- unlist(js(s, sprintf(
      "(() => { const b = [...document.querySelectorAll('.marks-point circle')].find(e => e.__data__.x === %d)
                  .getBoundingClientRect(); return [b.left + b.width / 2, b.top + b.height / 2]; })()", x)))
    mouse(s, "mouseMoved", xy[1], xy[2])
    wait_until(s, "[...document.querySelectorAll('.glyph-tooltip')].some(t => t.style.opacity === '1')")
    r <- js(s, "(() => { const t = [...document.querySelectorAll('.glyph-tooltip')].find(t => t.style.opacity === '1');
                         t.style.pointerEvents = 'auto';
                         const b = t.getBoundingClientRect();
                         const onTop = t.contains(document.elementFromPoint(b.left + b.width / 2, b.top + b.height / 2));
                         t.style.pointerEvents = 'none';
                         return { box: [b.left, b.top, b.right, b.bottom], onTop, text: t.textContent,
                                  window: [document.documentElement.clientWidth, document.documentElement.clientHeight] }; })()")
    mouse(s, "mouseMoved", 1, 1)
    wait_until(s, "![...document.querySelectorAll('.glyph-tooltip')].some(t => t.style.opacity === '1')")
    box <- unlist(r$box)
    list(text = r$text, on_top = r$onTop, from_pointer = box[1:2] - xy, right_of_pointer = box[1] > xy[1],
         in_window = all(box >= 0) && box[3] <= r$window[[1]] && box[4] <= r$window[[2]])
  }

  # Mid-plot: on top, 12px right of and above the pointer, as in a page.
  mid <- hover(10)
  expect_match(mid$text, "x: 10y: 11", fixed = TRUE)
  expect_true(mid$on_top)
  expect_equal(mid$from_pointer, c(12, -12), tolerance = 1.5)
  # In the bottom right corner it moves left of and above the pointer
  # rather than leave the window.
  corner <- hover(20)
  expect_true(corner$on_top)
  expect_true(corner$in_window)
  expect_false(corner$right_of_pointer)
  expect_lt(corner$from_pointer[2], -12)

  # A card in full-screen mode, as bslib does it (z-index 1070).
  js(s, "document.querySelector('.card').classList.add('full-screen')")
  wait_until(s, "Math.abs(document.querySelector('.html-widget svg').getBoundingClientRect().top - 40) < 30")
  Sys.sleep(0.5)
  full <- hover(10)
  expect_true(full$on_top)
  expect_equal(full$from_pointer, c(12, -12), tolerance = 1.5)
  expect_length(page_errors(s), 0)
})

test_that("facet strips sit on top and on the right, with outer axes only (#46)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  s <- open_page(save_widgets(list(
    grid = render(p |> facet(rows = cyl, cols = gear)),
    labelled = render(p |> facet(rows = cyl, cols = gear, labeller = list(
      cyl = c("4" = "Four cylinders"), gear = function(x) paste(x, "gears")))),
    wrapped = render(p |> facet(cols = carb, wrap = 4)),
    dark = render(p |> facet(cols = am) |> theme_tokens(preset = "dark", strip_size = 14, strip_weight = 400))
  )), width = 700, height = 1800)

  # Strip text and boxes, and each panel's plot area (its axis lines), in
  # page coordinates, for the plot in div `id`.
  layout <- function(id) js(s, sprintf("(() => {
    const box = e => { const b = e.getBoundingClientRect(); return [b.left, b.top, b.right, b.bottom]; };
    const root = document.querySelector('#%s');
    const strips = cls => [...root.querySelectorAll('.glyph-strip-' + cls)].map(e => ({ text: e.textContent, box: box(e),
      vertical: getComputedStyle(e).writingMode.startsWith('vertical') }));
    const panels = [...root.querySelectorAll('.glyph-facet-panel')].map(p => {
      const x = p.querySelector('.axis-x .domain').getBoundingClientRect(), y = p.querySelector('.axis-y .domain').getBoundingClientRect();
      return { plot: [x.left, y.top, x.right, y.bottom],
               xLabels: [...p.querySelectorAll('.axis-x .tick text')].some(t => t.textContent !== ''),
               yLabels: [...p.querySelectorAll('.axis-y .tick text')].some(t => t.textContent !== '') };
    });
    const w = root.querySelector('.html-widget');
    return { top: strips('top'), right: strips('right'), panels, widget: box(w),
             overflow: [w.scrollWidth - w.clientWidth, w.scrollHeight - w.clientHeight],
             titles: [...root.querySelectorAll('.glyph-facet-axis-title')].map(e => e.textContent) };
  })()", id))
  num <- function(l, k) vapply(l, function(e) e[[k]], numeric(1))
  boxes <- function(l) do.call(rbind, lapply(l, function(e) unlist(e$box)))
  plots <- function(l) do.call(rbind, lapply(l, function(e) unlist(e$plot)))

  g <- layout("grid")
  # Gear across the top, cyl down the right, rotated; the value alone.
  expect_identical(vapply(g$top, `[[`, "", "text"), c("3", "4", "5"))
  expect_identical(vapply(g$right, `[[`, "", "text"), c("4", "6", "8"))
  expect_false(any(vapply(g$top, `[[`, TRUE, "vertical")))
  expect_true(all(vapply(g$right, `[[`, TRUE, "vertical")))
  # Nine panels of the same size, in rows of three.
  pl <- plots(g$panels)
  expect_equal(nrow(pl), 9)
  expect_lt(diff(range(pl[, 3] - pl[, 1])), 1)
  expect_lt(diff(range(pl[, 4] - pl[, 2])), 1)
  # Column strips span their column's plot area just above the top row;
  # row strips span their row's plot area just right of the last column.
  top <- boxes(g$top); right <- boxes(g$right)
  expect_equal(top[, 1], pl[1:3, 1], tolerance = 1)
  expect_equal(top[, 3], pl[1:3, 3], tolerance = 1)
  expect_true(all(top[, 4] <= pl[1:3, 2] & pl[1:3, 2] - top[, 4] < 10))
  expect_equal(right[, 2], pl[c(3, 6, 9), 2], tolerance = 1)
  expect_equal(right[, 4], pl[c(3, 6, 9), 4], tolerance = 1)
  expect_true(all(right[, 1] >= pl[c(3, 6, 9), 3] & right[, 1] - pl[c(3, 6, 9), 3] < 10))
  # Panels sit close together: under 30px between plot areas (about 100px
  # before #46).
  expect_lt(pl[2, 1] - pl[1, 3], 30)
  expect_lt(pl[4, 2] - pl[1, 4], 30)
  # Tick labels on the left column and the bottom row only, and the axis
  # titles once.
  expect_identical(vapply(g$panels, `[[`, TRUE, "yLabels"), rep(c(TRUE, FALSE, FALSE), 3))
  expect_identical(vapply(g$panels, `[[`, TRUE, "xLabels"), rep(c(FALSE, TRUE), c(6, 3)))
  expect_setequal(unlist(g$titles), c("wt", "mpg"))
  # It all fits the widget.
  expect_identical(unlist(g$overflow), c(0L, 0L))
  expect_true(all(right[, 3] <= g$widget[[3]]))

  # A labeller: a lookup for cyl (6 and 8 keep their values), a function
  # for gear.
  l <- layout("labelled")
  expect_identical(vapply(l$top, `[[`, "", "text"), c("3 gears", "4 gears", "5 gears"))
  expect_identical(vapply(l$right, `[[`, "", "text"), c("Four cylinders", "6", "8"))

  # cols alone, wrapped: a strip on top of each panel, x labels on the
  # lowest panel of each column (here, 3 and 4 have no panel below them).
  w <- layout("wrapped")
  expect_identical(vapply(w$top, `[[`, "", "text"), c("1", "2", "3", "4", "6", "8"))
  expect_length(w$right, 0)
  expect_identical(vapply(w$panels, `[[`, TRUE, "xLabels"), c(FALSE, FALSE, TRUE, TRUE, TRUE, TRUE))
  expect_identical(vapply(w$panels, `[[`, TRUE, "yLabels"), c(TRUE, FALSE, FALSE, FALSE, TRUE, FALSE))
  wp <- plots(w$panels); wt <- boxes(w$top)
  expect_true(all(wt[, 4] <= wp[, 2] & wp[, 2] - wt[, 4] < 10))

  # Strip tokens: the dark preset's colours, with the size and weight set.
  style <- js(s, "(() => { const c = getComputedStyle(document.querySelector('#dark .glyph-strip'));
                           return [c.fontSize, c.fontWeight, c.color, c.backgroundColor]; })()")
  expect_identical(unlist(style), c("14px", "400", "rgb(224, 224, 224)", "rgb(42, 42, 74)"))
  expect_length(page_errors(s), 0)
})

test_that("free scales in a grid are shared along each row or column, as in facet_grid() (#64)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  grid <- function(free) render(p |> facet(rows = cyl, cols = gear, free_scales = free))
  # Dates on x: column u runs Jan-Nov 2020, column v Apr 2020-May 2021.
  dated <- data.frame(
    date = as.Date("2020-01-01") + c(0:9, 100:109, 300:309, 500:509),
    g = rep(c("a", "b"), each = 20),
    h = rep(c("u", "v", "u", "v"), each = 10),
    y = c(1:10, 101:110, 21:30, 1001:1010)
  )
  s <- open_page(save_widgets(list(
    none = grid("none"), y = grid("y"), x = grid("x"), both = grid("both"),
    set = render(p |> set_scale("y", domain = c(0, 50)) |> facet(rows = cyl, cols = gear, free_scales = "both")),
    dates = render(glyph(dated, x = date, y = y) |> mark_line() |> facet(rows = g, cols = h, free_scales = "x")),
    stacked = render(p |> facet(rows = cyl, free_scales = "both")),
    wrapped = render(p |> facet(cols = cyl, free_scales = "both"))
  )), width = 700, height = 3500)

  # One row per panel, in reading order: its x and y domains (dates in ms)
  # and whether it labels its x and y ticks.
  panels <- function(id) {
    d <- js(s, sprintf("[...document.querySelectorAll('#%s .glyph-facet-panel')].map(p => {
      const sc = p.__glyphScales;
      const labelled = a => [...p.querySelectorAll('.axis-' + a + ' .tick text')].some(t => t.textContent !== '');
      return [...sc.x.domain().map(Number), ...sc.y.domain().map(Number), labelled('x'), labelled('y')];
    })", id))
    m <- do.call(rbind, lapply(d, unlist))
    colnames(m) <- c("x0", "x1", "y0", "y1", "xl", "yl")
    m
  }
  ax <- function(axis) paste0(axis, 0:1)
  # Panels in the same group share one domain on `axis`, and each group has
  # its own.
  expect_per <- function(m, axis, by) {
    expect_identical(nrow(unique(cbind(by, m[, ax(axis)]))), length(unique(by)))
    expect_identical(nrow(unique(m[, ax(axis), drop = FALSE])), length(unique(by)))
  }
  # The domain of the panels keyed `k` spans values[[k]].
  expect_spans <- function(m, axis, key, values) {
    for (k in names(values)) {
      d <- m[match(k, key), ax(axis)]
      expect_true(d[[1]] <= min(values[[k]]) && d[[2]] >= max(values[[k]]), label = paste(axis, "domain of", k))
    }
  }
  # The issue's grid: rows cyl 4, 6, 8; columns gear 3, 4, 5. cyl 8 has no
  # gear 4, so panel 8 is empty.
  row <- rep(1:3, each = 3)
  col <- rep(1:3, 3)
  cyl <- c(4, 6, 8)[row]
  gear <- c(3, 4, 5)[col]
  by_cyl <- split(mtcars$mpg, mtcars$cyl)
  by_gear <- split(mtcars$wt, mtcars$gear)
  left <- col == 1
  bottom <- row == 3

  none <- panels("none")
  expect_per(none, "x", rep(1, 9))
  expect_per(none, "y", rep(1, 9))

  # "y": one y domain per row, spanning that row's data and narrower than
  # the shared one; x shared. y tick labels on the left column only.
  y <- panels("y")
  expect_per(y, "y", row)
  expect_spans(y, "y", cyl, by_cyl)
  expect_true(all(y[, "y1"] - y[, "y0"] < none[1, "y1"] - none[1, "y0"]))
  expect_equal(y[, ax("x")], none[, ax("x")])
  expect_identical(as.logical(y[, "yl"]), left)
  expect_identical(as.logical(y[, "xl"]), bottom)
  # The empty panel takes its row's domain, not 0-1.
  expect_equal(y[8, ax("y")], y[7, ax("y")])

  # "x": one x domain per column; y shared. x tick labels on the bottom row
  # only.
  x <- panels("x")
  expect_per(x, "x", col)
  expect_spans(x, "x", gear, by_gear)
  expect_equal(x[, ax("y")], none[, ax("y")])
  expect_identical(as.logical(x[, "xl"]), bottom)
  expect_identical(as.logical(x[, "yl"]), left)
  expect_equal(x[8, ax("x")], x[2, ax("x")])

  # "both": the two together.
  both <- panels("both")
  expect_equal(both[, ax("y")], y[, ax("y")])
  expect_equal(both[, ax("x")], x[, ax("x")])
  expect_identical(as.logical(both[, "yl"]), left)
  expect_identical(as.logical(both[, "xl"]), bottom)

  # A domain set with set_scale() holds on every row; x is still per column.
  set <- panels("set")
  expect_true(all(set[, "y0"] == 0 & set[, "y1"] == 50))
  expect_equal(set[, ax("x")], x[, ax("x")])

  # Dates: one x domain per column, spanning that column's dates.
  dates <- panels("dates")
  expect_per(dates, "x", rep(1:2, 2))
  expect_per(dates, "y", rep(1, 4))
  expect_spans(dates, "x", rep(c("u", "v"), 2), split(as.numeric(dated$date) * 864e5, dated$h))
  expect_identical(as.logical(dates[, "xl"]), c(FALSE, FALSE, TRUE, TRUE))

  # One faceting variable: every panel has its own domains and labels both
  # axes, as before.
  for (id in c("stacked", "wrapped")) {
    m <- panels(id)
    expect_per(m, "x", 1:3)
    expect_per(m, "y", 1:3)
    expect_spans(m, "y", c(4, 6, 8), by_cyl)
    expect_spans(m, "x", c(4, 6, 8), split(mtcars$wt, mtcars$cyl))
    expect_true(all(m[, c("xl", "yl")] == 1))
  }
  expect_length(page_errors(s), 0)
})

test_that("axes leave room around the data, so no point sits on an axis line (#66)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  econ <- data.frame(
    date = seq(as.Date("1967-07-01"), by = "month", length.out = 120),
    unemploy = 2900 + 30 * (1:120) + 400 * sin(1:120 / 6)
  )
  bars <- data.frame(g = c("a", "b", "c"), v = c(3, 7, 10))
  s <- open_page(save_widgets(list(
    scatter = render(p),
    off = render(p |> set_scale("x", expand = 0) |> set_scale("y", expand = 0)),
    wide = render(p |> set_scale("y", expand = 0.2)),
    domain = render(p |> set_scale("y", domain = c(10, 35))),
    none = render(p |> facet(rows = cyl, cols = gear)),
    y = render(p |> facet(rows = cyl, cols = gear, free_scales = "y")),
    x = render(p |> facet(rows = cyl, cols = gear, free_scales = "x")),
    both = render(p |> facet(rows = cyl, cols = gear, free_scales = "both")),
    wrapped = render(p |> facet(cols = cyl, free_scales = "both")),
    bars = render(glyph(bars, x = g, y = v) |> mark_bar()),
    down = render(glyph(transform(bars, v = -v), x = g, y = v) |> mark_bar()),
    histogram = render(glyph(mtcars, x = mpg) |> mark_histogram()),
    dates = render(glyph(econ, x = date, y = unemploy) |> mark_line()),
    log = render(glyph(mtcars, x = hp, y = disp) |> mark_point() |> set_scale("y", type = "log")),
    single = render(glyph(data.frame(x = 1:5, y = 3), x = x, y = y) |> mark_point()),
    shared = render(compose(p, glyph(mtcars, x = wt, y = qsec) |> mark_point(), shared_scales = "x"))
  )), width = 700, height = 6900)

  # For each plot in div `id` (each facet or compose() panel): its x and y
  # domains (dates in ms), and how close the nearest point's centre comes to
  # the plot's edges (its axis lines), as a fraction of the plot's size.
  plots <- function(id) {
    d <- js(s, sprintf("[...document.querySelectorAll('#%s .glyph-plot')].map(g => {
      const sc = g.__glyphScales, w = Math.abs(sc.x.range()[1] - sc.x.range()[0]), h = Math.abs(sc.y.range()[0] - sc.y.range()[1]);
      const gaps = [...g.querySelectorAll('circle')].map(c => {
        const cx = +c.getAttribute('cx'), cy = +c.getAttribute('cy');
        return Math.min(cx / w, 1 - cx / w, cy / h, 1 - cy / h);
      });
      const dom = a => sc[a].bandwidth ? [NaN, NaN] : sc[a].domain().map(Number);
      return [...dom('x'), ...dom('y'), gaps.length ? Math.min(...gaps) : NaN];
    })", id))
    m <- do.call(rbind, lapply(d, function(r) vapply(r, function(v) if (is.null(v)) NA_real_ else v, 0)))
    colnames(m) <- c("x0", "x1", "y0", "y1", "gap")
    m
  }
  # The domain [d0, d1] reaches at least `expand` of the values' range past
  # each end of them.
  expect_padded <- function(d0, d1, values, expand = 0.05) {
    r <- range(values)
    pad <- expand * diff(r)
    expect_lte(d0, r[1] - pad + 1e-9)
    expect_gte(d1, r[2] + pad - 1e-9)
  }

  # A scatter plot: 5% of the data's range past each end, so the outermost
  # points are at least 4% of the plot (5% / 110%) inside its edges.
  sc <- plots("scatter")
  expect_padded(sc[, "x0"], sc[, "x1"], mtcars$wt)
  expect_padded(sc[, "y0"], sc[, "y1"], mtcars$mpg)
  expect_gt(sc[, "gap"], 0.04)
  # expand = 0 turns it off: points sit on the axis lines again.
  expect_lt(plots("off")[, "gap"], 0.01)
  # A larger expand pads more.
  wide <- plots("wide")
  expect_padded(wide[, "y0"], wide[, "y1"], mtcars$mpg, 0.2)
  # A domain set with set_scale() is used exactly as given.
  expect_equal(unname(plots("domain")[, c("y0", "y1")]), c(10, 35))

  # Facets, with each free_scales option: no point on an axis line in any
  # panel (panel 8, cyl 8 and gear 4, is empty), and each panel's domains
  # pad the data of the panels they are shared with.
  row <- rep(c(4, 6, 8), each = 3)
  col <- rep(c(3, 4, 5), 3)
  for (id in c("none", "y", "x", "both")) {
    m <- plots(id)
    expect_true(all(m[-8, "gap"] > 0.04), label = paste(id, "gaps"))
    for (i in 1:9) {
      ys <- if (id %in% c("y", "both")) mtcars$mpg[mtcars$cyl == row[i]] else mtcars$mpg
      xs <- if (id %in% c("x", "both")) mtcars$wt[mtcars$gear == col[i]] else mtcars$wt
      expect_padded(m[i, "y0"], m[i, "y1"], ys)
      expect_padded(m[i, "x0"], m[i, "x1"], xs)
    }
    # Shared axes still line up.
    if (id %in% c("none", "x")) expect_equal(nrow(unique(m[, c("y0", "y1")])), 1)
    if (id %in% c("none", "y")) expect_equal(nrow(unique(m[, c("x0", "x1")])), 1)
  }
  m <- plots("wrapped")
  expect_true(all(m[, "gap"] > 0.04))
  for (i in 1:3) expect_padded(m[i, "y0"], m[i, "y1"], mtcars$mpg[mtcars$cyl == c(4, 6, 8)[i]])

  # Bars and histograms start flush at zero, with padding only above (or,
  # for bars below zero, only below).
  b <- plots("bars")
  expect_identical(unname(b[, "y0"]), 0)
  expect_gte(b[, "y1"], 10.5)
  d <- plots("down")
  expect_identical(unname(d[, "y1"]), 0)
  expect_lte(d[, "y0"], -10.5)
  expect_identical(unname(plots("histogram")[, "y0"]), 0)
  flush <- js(s, "(() => { const g = document.querySelector('#bars .glyph-plot'), h = Math.abs(g.__glyphScales.y.range()[0] - g.__glyphScales.y.range()[1]);
    return [...g.querySelectorAll('.marks-bar rect')].map(r => +r.getAttribute('y') + +r.getAttribute('height') - h); })()")
  expect_equal(unlist(flush), rep(0, 3), tolerance = 1e-6)

  # Dates: 5% of the time span past the first and last dates.
  dt <- plots("dates")
  expect_padded(dt[, "x0"], dt[, "x1"], as.numeric(econ$date) * 864e5)

  # A log scale is padded in log space.
  lg <- plots("log")
  expect_padded(log(lg[, "y0"]), log(lg[, "y1"]), log(mtcars$disp))
  expect_gt(lg[, "gap"], 0.04)

  # A single value sits inside its axis, not on it.
  sg <- plots("single")
  expect_lt(sg[, "y0"], 3)
  expect_gt(sg[, "y1"], 3)
  expect_gt(sg[, "gap"], 0.04)

  # compose() panels sharing x are padded once and still line up.
  sh <- plots("shared")
  expect_equal(sh[1, c("x0", "x1")], sh[2, c("x0", "x1")])
  expect_padded(sh[1, "x0"], sh[1, "x1"], mtcars$wt)
  expect_length(page_errors(s), 0)
})

# Boxes, in page coordinates, of what is drawn around each plot area in div
# `id` (each facet or compose() panel; not an inset's): the svg, the plot area
# (from its axis lines), the tick labels, the axis titles and the border.
plot_boxes <- function(s, id, inset = FALSE) {
  js(s, sprintf("(() => {
    const box = e => { const b = e.getBoundingClientRect(); return [b.left, b.top, b.right, b.bottom]; };
    const all = sel => [...g.querySelectorAll(sel)].filter(e => e.textContent !== '').map(box);
    let g;
    return [...document.querySelectorAll('#%s .glyph-plot')].filter(p => !!p.closest('.glyph-inset') === %s).map(p => {
      g = p;
      const x = p.querySelector('.axis-x .domain'), y = p.querySelector('.axis-y .domain'), b = p.querySelector('.glyph-border');
      const one = sel => { const e = p.querySelector(sel); return e ? box(e) : null; };
      return { svg: box(p.ownerSVGElement), area: [box(x)[0], box(y)[1], box(x)[2], box(y)[3]],
               ylabels: all('.axis-y .tick text'), xlabels: all('.axis-x .tick text'),
               ytitle: one('.axis-title-y'), xtitle: one('.axis-title-x'),
               border: b ? { box: box(b), stroke: b.getAttribute('stroke') } : null };
    });
  })()", id, tolower(inset)))
}
boxes_matrix <- function(l) do.call(rbind, lapply(l, unlist))

test_that("the y title sits clear of the widest y tick label, and nothing is cut off (#50)", {
  skip_if_no_browser()
  # The issue's example: labels such as "12,500".
  econ <- data.frame(
    date = seq(as.Date("1967-07-01"), by = "month", length.out = 200),
    unemploy = seq(2900, 15000, length.out = 200)
  )
  e <- glyph(econ, x = date, y = unemploy) |> mark_point()
  s <- open_page(save_widgets(list(
    plain = render(e),
    presentation = render(e |> theme_tokens(preset = "presentation")),
    dark = render(e |> theme_tokens(preset = "dark")),
    composed = render(compose(e, glyph(mtcars, x = wt, y = mpg) |> mark_point())),
    marginals = render(e |> marginals(x = "histogram")),
    inset = render(e |> inset(e))
  )), width = 700, height = 2700)

  check <- function(p, what) {
    yl <- boxes_matrix(p$ylabels)
    xl <- boxes_matrix(p$xlabels)
    svg <- unlist(p$svg)
    # Tick labels inside the svg, left of the plot area.
    expect_gte(min(yl[, 1]), svg[1] - 0.5, label = paste(what, "y labels' left"))
    expect_lte(max(yl[, 3]), p$area[[1]], label = paste(what, "y labels' right"))
    # The y title inside the svg and clear of the labels; the x title below
    # the x labels.
    yt <- unlist(p$ytitle)
    expect_gte(yt[1], svg[1] - 0.5, label = paste(what, "y title's left"))
    expect_lte(yt[3], min(yl[, 1]), label = paste(what, "y title's right"))
    xt <- unlist(p$xtitle)
    expect_gte(xt[2], max(xl[, 4]), label = paste(what, "x title's top"))
    expect_lte(xt[4], svg[4] + 0.5, label = paste(what, "x title's bottom"))
  }
  for (id in c("plain", "presentation", "dark", "composed", "marginals", "inset")) {
    for (p in plot_boxes(s, id)) check(p, id)
  }
  check(plot_boxes(s, "inset", inset = TRUE)[[1]], "the inset")
  # The plot area makes room: its left edge moves right of the old fixed 40px.
  expect_gt(plot_boxes(s, "plain")[[1]]$area[[1]] - plot_boxes(s, "plain")[[1]]$svg[[1]], 40)
  expect_length(page_errors(s), 0)
})

test_that("a subtitle is drawn under the title and a caption at the bottom right (#51)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  tt <- function(x) titles(x, title = "Motor Trend Cars", subtitle = "Weight vs fuel efficiency", caption = "Source: mtcars")
  s <- open_page(save_widgets(list(
    single = render(p |> tt()),
    dark = render(p |> theme_tokens(preset = "dark") |> tt()),
    presentation = render(p |> theme_tokens(preset = "presentation") |> tt()),
    marginals = render(p |> marginals(x = "histogram") |> tt()),
    composed = render(compose(p |> tt(), p)),
    grid = render(p |> facet(rows = cyl, cols = gear) |> tt()),
    plain = render(p)
  )), width = 700, height = 3200)

  # The title, subtitle and caption in div `id`: their boxes and font sizes.
  texts <- function(id) js(s, sprintf("(() => {
    const root = document.getElementById('%s');
    const get = sel => { const e = root.querySelector(sel); if (!e) return null; const b = e.getBoundingClientRect();
      return { box: [b.left, b.top, b.right, b.bottom], size: parseFloat(getComputedStyle(e).fontSize), text: e.textContent }; };
    return { title: get('.glyph-title, .glyph-facet-title'), subtitle: get('.glyph-subtitle, .glyph-facet-subtitle'),
             caption: get('.glyph-caption, .glyph-facet-caption'),
             widget: (b => [b.left, b.top, b.right, b.bottom])(root.querySelector('.html-widget').getBoundingClientRect()) };
  })()", id))

  check <- function(id, top_area, bottom_area, below) {
    t <- texts(id)
    expect_identical(t$title$text, "Motor Trend Cars")
    expect_identical(t$subtitle$text, "Weight vs fuel efficiency")
    expect_identical(t$caption$text, "Source: mtcars")
    # Smaller than the title.
    expect_lt(t$subtitle$size, t$title$size)
    expect_lt(t$caption$size, t$title$size)
    # Title, subtitle, then the plot area, without overlapping.
    expect_lte(t$title$box[[4]], t$subtitle$box[[2]] + 0.5, label = paste(id, "title above subtitle"))
    expect_lte(t$subtitle$box[[4]], top_area, label = paste(id, "subtitle above the plot"))
    # The caption below everything else, inside the widget, with its right
    # edge at the plot area's.
    expect_gte(t$caption$box[[2]], below - 0.5, label = paste(id, "caption below the axis"))
    expect_lte(t$caption$box[[4]], t$widget[[4]] + 0.5, label = paste(id, "caption inside"))
    expect_equal(t$caption$box[[3]], bottom_area[3], tolerance = 2, label = paste(id, "caption's right"))
  }
  lowest <- function(p) max(c(boxes_matrix(p$xlabels)[, 4], unlist(p$xtitle)[4]))
  for (id in c("single", "dark", "presentation", "marginals", "composed")) {
    p <- plot_boxes(s, id)[[1]]
    # With marginals, the strip above the plot sits under the subtitle too.
    top <- js(s, sprintf("(() => { const m = document.querySelector('#%s .marginal-x');
      return m ? m.getBoundingClientRect().top : null; })()", id)) %||% p$area[[2]]
    check(id, top, unlist(p$area), lowest(p))
  }
  # A facet grid: above the column strips, below the x axis title.
  g <- plot_boxes(s, "grid")
  strips_top <- js(s, "Math.min(...[...document.querySelectorAll('#grid .glyph-strip-top')].map(e => e.getBoundingClientRect().top))")
  x_title <- js(s, "document.querySelector('#grid .glyph-facet-axis-title-x').getBoundingClientRect().bottom")
  check("grid", strips_top, unlist(g[[9]]$area), x_title)
  # The plot area makes room: it's shorter than without titles.
  height <- function(p) p$area[[4]] - p$area[[2]]
  expect_lt(height(plot_boxes(s, "single")[[1]]), height(plot_boxes(s, "plain")[[1]]) - 20)
  expect_null(texts("plain")$subtitle)
  expect_null(texts("plain")$caption)
  expect_length(page_errors(s), 0)
})

test_that("theme_tokens(border = TRUE) draws a border around the plot area (#54)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  s <- open_page(save_widgets(list(
    on = render(p |> theme_tokens(border = TRUE)),
    off = render(p |> theme_tokens(border = FALSE)),
    default = render(p),
    publication = render(p |> theme_tokens(preset = "publication")),
    dark = render(p |> theme_tokens(preset = "dark", border = TRUE)),
    facets = render(p |> facet(rows = cyl, cols = gear) |> theme_tokens(border = TRUE)),
    composed = render(compose(p |> theme_tokens(border = TRUE), p)),
    inset = render(p |> inset(p |> theme_tokens(border = TRUE)))
  )), width = 700, height = 3600)

  # A border on every panel, around its plot area, in the theme's text
  # colour.
  expect_border <- function(panels, colour) {
    for (p in panels) {
      expect_false(is.null(p$border))
      expect_equal(unlist(p$border$box), unlist(p$area), tolerance = 1.5)
      expect_identical(p$border$stroke, colour)
    }
  }
  expect_border(plot_boxes(s, "on"), "#333333")
  expect_border(plot_boxes(s, "publication"), "#333333")
  expect_border(plot_boxes(s, "dark"), "#e0e0e0")
  facets <- plot_boxes(s, "facets")
  expect_length(facets, 9)
  expect_border(facets, "#333333")
  composed <- plot_boxes(s, "composed")
  expect_border(composed[1], "#333333")
  expect_null(composed[[2]]$border)
  expect_border(plot_boxes(s, "inset", inset = TRUE), "#333333")
  expect_null(plot_boxes(s, "inset")[[1]]$border)
  # None unless set.
  expect_null(plot_boxes(s, "off")[[1]]$border)
  expect_null(plot_boxes(s, "default")[[1]]$border)
  expect_length(page_errors(s), 0)
})

test_that("a spec with an unknown mark type shows an error, not an empty plot (#55)", {
  skip_if_no_browser()
  # compile() rejects it, so make a valid spec and break it afterwards, as a
  # hand-edited spec would be.
  bad <- compile(glyph(mtcars, x = wt, y = mpg) |> mark_point() |> mark_line())
  bad$spec$marks[[2]]$type <- "lien"
  s <- open_page(save_widgets(list(
    bad = render(bad),
    good = render(glyph(mtcars, x = wt, y = mpg) |> mark_point())
  )), ready = "!!document.querySelector('#bad pre') && !!document.querySelector('#good svg')")
  message <- js(s, "document.querySelector('#bad pre').textContent")
  expect_match(message, "glyph render error")
  expect_match(message, 'unknown mark type "lien"', fixed = TRUE)
  expect_match(message, "polygon")
  # No half-drawn plot under the message; the other widget is unaffected.
  expect_false(js(s, "!!document.querySelector('#bad svg')"))
  expect_gt(js(s, "document.querySelectorAll('#good circle').length"), 0)
})

test_that("a fade transition fades in every mark (#56)", {
  skip_if_no_browser()
  series <- data.frame(t = 1:6, v = c(4, 6, 5, 8, 7, 9), lo = c(3, 5, 4, 7, 6, 8),
                       hi = c(5, 7, 6, 9, 8, 10), t2 = 2:7, v2 = c(5, 4, 7, 6, 9, 8))
  plots <- list(
    scatter = glyph(mtcars, x = wt, y = mpg) |> mark_point() |> mark_rule(y_intercept = 20) |>
      mark_text(label = cyl, smart_repel = FALSE),
    polygons = glyph(shapes, x = x, y = y) |> mark_polygon(group = id),
    stats = glyph(mtcars, x = factor(cyl), y = mpg) |> mark_violin() |> mark_boxplot(),
    series = glyph(series, x = t, y = v) |> mark_ribbon(y_min = lo, y_max = hi) |> mark_area() |>
      mark_line() |> mark_link(x2 = t2, y2 = v2),
    bars = glyph(data.frame(g = c("a", "b", "c"), v = c(3, 7, 5)), x = g, y = v) |> mark_bar(),
    histogram = glyph(mtcars, x = mpg) |> mark_histogram()
  )
  # Each plot twice: a fade that takes a minute, still at its start when the
  # page is read, and a quick one, finished by then.
  widgets <- c(
    stats::setNames(lapply(plots, function(p) render(p |> animate(transition = "fade", duration = 60000))),
                    paste0(names(plots), "_start")),
    stats::setNames(lapply(plots, function(p) render(p |> animate(transition = "fade", duration = 200))),
                    paste0(names(plots), "_end"))
  )
  s <- open_page(save_widgets(widgets), width = 700, height = 5200)
  Sys.sleep(0.5)

  # Every shape each mark draws, by mark: its opacity as shown (the product
  # of its own and its ancestors' computed opacity, up to the plot) and as
  # its opacity attributes alone set it.
  shown <- function(id) js(s, sprintf("(() => {
    const out = {};
    const chain = (e, f) => { let v = 1; for (let n = e; n && !n.classList?.contains('glyph-plot'); n = n.parentNode) v *= f(n); return v; };
    document.querySelectorAll('#%s .glyph-plot [class^=\"marks-\"], #%s .glyph-plot [class*=\" marks-\"]').forEach(m => {
      const type = [...m.classList].find(c => c.startsWith('marks-'));
      const shapes = m.matches('path, rect, circle, line, text, polygon') ? [m] : [...m.querySelectorAll('path, rect, circle, line, text, polygon')];
      shapes.forEach(e => (out[type] = out[type] || []).push({
        shown: chain(e, n => +getComputedStyle(n).opacity),
        set: chain(e, n => n.getAttribute && n.getAttribute('opacity') !== null ? +n.getAttribute('opacity') : 1)
      }));
    });
    return out;
  })()", id, id))

  expected <- list(
    scatter = c("marks-point", "marks-rule", "marks-text"),
    polygons = "marks-polygon",
    stats = c("marks-violin", "marks-boxplot"),
    series = c("marks-ribbon", "marks-area", "marks-line", "marks-link"),
    bars = "marks-bar",
    histogram = "marks-histogram"
  )
  for (nm in names(plots)) {
    start <- shown(paste0(nm, "_start"))
    end <- shown(paste0(nm, "_end"))
    expect_setequal(names(start), expected[[nm]])
    expect_setequal(names(end), expected[[nm]])
    for (type in expected[[nm]]) {
      # Transparent at the start (boxplot whiskers and medians, rule and link
      # lines, text, ribbons, violins and polygons included) ...
      expect_true(all(vapply(start[[type]], function(e) e$shown < 0.05, TRUE)),
                  label = paste(nm, type, "starts transparent"))
      # ... and at their own opacity at the end.
      expect_true(all(vapply(end[[type]], function(e) abs(e$shown - e$set) < 1e-6, TRUE)),
                  label = paste(nm, type, "ends at its opacity"))
    }
  }
  expect_length(page_errors(s), 0)
})

test_that("scale_color() sets the colours of marks and the legend (#52)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg)
  s <- open_page(save_widgets(list(
    set2 = render(p |> mark_point(color = factor(cyl)) |> scale_color("Set2") |>
      selection("legend", type = "legend")),
    colours = render(p |> mark_point(color = factor(cyl)) |> scale_color(c("red3", "#00aa00", "navy"))),
    levels = render(p |> mark_point(color = factor(cyl, levels = c(8, 6, 4))) |> set_scale("color", range = "Dark2")),
    blues = render(p |> mark_point(color = factor(gear)) |> scale_color("blues")),
    numeric = render(p |> mark_point(color = hp) |> scale_color("Viridis")),
    facets = render(p |> mark_point(color = factor(cyl)) |> scale_color("Dark2") |> facet(cols = am)),
    composed = render(compose(p |> mark_point(color = factor(cyl)) |> scale_color("Set2"),
                              p |> mark_point(color = factor(cyl)) |> scale_color(c("black", "orange", "purple")))),
    default = render(p |> mark_point(color = factor(cyl)))
  )), width = 700, height = 3600)

  # The fill of each point in div `id` (per panel), by the row's value of
  # `field`, and the legend's swatches, as hex.
  fills <- function(id, field) js(s, sprintf("(() => {
    const hex = c => d3.color(c).formatHex();
    return [...document.querySelectorAll('#%s .glyph-plot')].map(g => {
      const out = {};
      g.querySelectorAll('.marks-point circle').forEach(c => { out[c.__data__['%s']] = hex(c.getAttribute('fill')); });
      return out;
    });
  })()", id, field))
  legend <- function(id) unlist(js(s, sprintf(
    "[...document.querySelectorAll('#%s .legend-item rect')].map(r => d3.color(r.getAttribute('fill')).formatHex())", id)))
  scheme <- function(name) unlist(js(s, sprintf("d3.scheme%s", name)))
  by_level <- function(f, levels) unname(unlist(f[as.character(levels)]))

  # A palette name: colours in factor level order, on the points and the
  # legend.
  set2 <- scheme("Set2")[1:3]
  expect_identical(by_level(fills("set2", "cyl")[[1]], c(4, 6, 8)), set2)
  expect_identical(legend("set2"), set2)
  # A vector of colours, R names included.
  expect_identical(by_level(fills("colours", "cyl")[[1]], c(4, 6, 8)), c("#cd0000", "#00aa00", "#000080"))
  # Level order, not data order or sorted values.
  expect_identical(by_level(fills("levels", "cyl")[[1]], c(8, 6, 4)), scheme("Dark2")[1:3])
  # A sequential palette, named in any case: ColorBrewer's three Blues.
  expect_identical(by_level(fills("blues", "gear")[[1]], c(3, 4, 5)), unlist(js(s, "d3.schemeBlues[3]")))
  # A numeric mapping is discrete: each value its own colour, in order, from
  # the darkest viridis to the lightest.
  num <- fills("numeric", "hp")[[1]]
  hp <- sort(unique(mtcars$hp))
  expect_identical(length(unique(unlist(num))), length(hp))
  expect_identical(num[[as.character(min(hp))]], "#440154")
  expect_identical(num[[as.character(max(hp))]], "#fde725")
  # The same colour for a category in every facet panel, though the panels
  # hold different categories first.
  f <- fills("facets", "cyl")
  for (k in c("4", "6", "8")) expect_identical(f[[1]][[k]], f[[2]][[k]])
  expect_identical(by_level(f[[1]], c(4, 6, 8)), scheme("Dark2")[1:3])
  # compose(): each panel its own palette. Colour names are R's: "purple"
  # is #A020F0, not CSS's #800080.
  cp <- fills("composed", "cyl")
  expect_identical(by_level(cp[[1]], c(4, 6, 8)), set2)
  expect_identical(by_level(cp[[2]], c(4, 6, 8)), c("#000000", "#ffa500", "#a020f0"))
  # Tableau10 unless set.
  expect_identical(by_level(fills("default", "cyl")[[1]], c(4, 6, 8)), scheme("Tableau10")[1:3])

  # A legend click still filters by category: hiding 4 selects the other rows.
  js(s, "window.__last = null; document.querySelector('#set2 .html-widget').addEventListener('glyph-selection', e => window.__last = e.detail); true")
  click_on(s, "set2", ".legend-item rect", "d === '4'")
  wait_until(s, "window.__last !== null")
  expect_identical(as.integer(unlist(js(s, "window.__last"))), which(mtcars$cyl != 4))
  expect_identical(js(s, "[...document.querySelectorAll('#set2 .marks-point circle')].filter(c => +c.getAttribute('opacity') < 0.1).length"),
                   sum(mtcars$cyl == 4))
  expect_length(page_errors(s), 0)
})

test_that("set_scale(format =) formats ticks and reverse = TRUE flips the axis (#53)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg) |> mark_point()
  econ <- data.frame(
    date = seq(as.Date("1967-07-01"), by = "month", length.out = 240),
    unemploy = seq(2900, 15000, length.out = 240)
  )
  bars <- data.frame(g = c("a", "b", "c"), v = c(3, 7, 10))
  s <- open_page(save_widgets(list(
    money = render(glyph(mtcars, x = hp * 100, y = disp * 10) |> mark_point() |>
      set_scale("x", format = "$,.0f") |> set_scale("y", format = ",.0f")),
    percent = render(glyph(data.frame(x = 1:10, y = (1:10) / 40), x = x, y = y) |> mark_line() |>
      set_scale("y", format = ".1%")),
    years = render(glyph(econ, x = date, y = unemploy) |> mark_point() |> set_scale("x", format = "%Y") |>
      interact(tooltip = TRUE)),
    months = render(glyph(econ[1:20, ], x = date, y = unemploy) |> mark_point() |> set_scale("x", format = "%b %Y")),
    facets = render(p |> set_scale("y", format = ".1f") |> facet(cols = am)),
    plain = render(p),
    flipped = render(p |> set_scale("y", reverse = TRUE) |> set_scale("x", reverse = TRUE)),
    bars = render(glyph(bars, x = g, y = v) |> mark_bar() |> set_scale("y", reverse = TRUE)),
    histogram = render(glyph(mtcars, x = mpg) |> mark_histogram() |> set_scale("y", reverse = TRUE) |>
      set_scale("x", reverse = TRUE)),
    boxes = render(glyph(mtcars, x = factor(cyl), y = mpg) |> mark_boxplot() |> set_scale("y", reverse = TRUE)),
    grid = render(p |> set_scale("y", reverse = TRUE) |> facet(rows = cyl, cols = gear, free_scales = "y")),
    zoom = render(p |> set_scale("y", reverse = TRUE) |> interact(zoom = TRUE))
  )), width = 700, height = 5300)

  ticks <- function(id, axis) unlist(js(s, sprintf(
    "[...document.querySelectorAll('#%s .axis-%s .tick text')].map(t => t.textContent).filter(t => t !== '')", id, axis)))
  # d3-format on numeric axes ...
  expect_true(all(grepl("^\\$[0-9]{1,3}(,[0-9]{3})*$", ticks("money", "x"))))
  expect_true(any(grepl(",", ticks("money", "x"))))
  expect_true(all(grepl("^[0-9]{1,3}(,[0-9]{3})*$", ticks("money", "y"))))
  expect_true(all(grepl("^[0-9]+\\.[0-9]%$", ticks("percent", "y"))))
  expect_true(all(grepl("^[0-9]+\\.[0-9]$", ticks("facets", "y"))))
  # ... and time formats on date axes.
  expect_true(all(grepl("^(19|20)[0-9]{2}$", ticks("years", "x"))))
  expect_true(all(grepl("^[A-Z][a-z]{2} (19|20)[0-9]{2}$", ticks("months", "x"))))
  # Tooltips keep R's format.
  js(s, "document.querySelector('#years circle').dispatchEvent(new MouseEvent('mouseover', { bubbles: true })); true")
  wait_until(s, "[...document.querySelectorAll('.glyph-tooltip')].some(t => t.style.opacity === '1')")
  expect_match(js(s, "[...document.querySelectorAll('.glyph-tooltip')].find(t => t.style.opacity === '1').textContent"),
               "date: 1967-07-01")
  # The axis title stays when only a format is set.
  expect_identical(js(s, "document.querySelector('#money .axis-title-x').textContent"), "hp * 100")

  # Point positions and domains in div `id`: [value, px] per point.
  points <- function(id, field, axis) {
    m <- js(s, sprintf("[...document.querySelectorAll('#%s .marks-point circle')].map(c =>
      [c.__data__['%s'], +c.getAttribute('c%s')])", id, field, axis))
    do.call(rbind, lapply(m, unlist))
  }
  domain <- function(id, axis) unlist(js(s, sprintf(
    "document.querySelector('#%s .glyph-plot').__glyphScales.%s.domain()", id, axis)))
  # reverse = TRUE: larger mpg lower down, larger wt further left, on the
  # same padded domains as without it.
  y <- points("flipped", "mpg", "y")
  expect_equal(cor(y[, 1], y[, 2]), 1, tolerance = 1e-6)
  expect_lt(cor(y[, 1], points("plain", "mpg", "y")[, 2]), -0.999)
  x <- points("flipped", "wt", "x")
  expect_equal(cor(x[, 1], x[, 2]), -1, tolerance = 1e-6)
  expect_equal(domain("flipped", "y"), domain("plain", "y"))
  expect_equal(domain("flipped", "x"), domain("plain", "x"))
  # Bars hang from zero at the top; bins and boxes keep their sizes.
  rects <- function(id, sel) js(s, sprintf("[...document.querySelectorAll('#%s %s')].map(r =>
    [+r.getAttribute('y'), +r.getAttribute('height'), +r.getAttribute('width')])", id, sel))
  b <- do.call(rbind, lapply(rects("bars", ".marks-bar rect"), unlist))
  expect_equal(b[, 1], rep(0, 3))
  expect_equal(order(b[, 2]), order(bars$v))
  h <- do.call(rbind, lapply(rects("histogram", ".marks-histogram rect"), unlist))
  expect_true(all(h[, 1] == 0 & h[, 2] >= 0 & h[, 3] > 0))
  expect_equal(sum(h[, 2] > 0), nrow(h))
  bx <- do.call(rbind, lapply(rects("boxes", ".glyph-box-rect"), unlist))
  expect_true(all(bx[, 2] > 0))
  # In a facet grid every panel's y runs from the top down.
  expect_true(all(vapply(js(s, "[...document.querySelectorAll('#grid .glyph-plot')].map(g => g.__glyphScales.y.range())"),
                         function(r) r[[1]] < r[[2]], TRUE)))

  # Zoom and reset on a reversed axis.
  view <- function() unlist(js(s, "(() => { const m = document.querySelector('#zoom g.glyph-plot').transform.baseVal.consolidate().matrix;
    return [m.a, m.e, m.f]; })()"))
  original <- view()
  centre <- centre_of(s, "#zoom .glyph-plot .axis-x .domain")
  mouse(s, "mouseWheel", centre[1], centre[2] - 100, deltaX = 0, deltaY = -400)
  wait_until(s, sprintf("document.querySelector('#zoom g.glyph-plot').transform.baseVal.consolidate().matrix.a > %f", original[1] * 1.1))
  btn <- centre_of(s, "#zoom .glyph-zoom-reset")
  click_at(s, btn[1], btn[2])
  wait_until(s, sprintf("Math.abs(document.querySelector('#zoom g.glyph-plot').transform.baseVal.consolidate().matrix.a - %f) < 1e-9", original[1]))
  Sys.sleep(0.4)
  expect_equal(view(), original, tolerance = 1e-9)
  expect_length(page_errors(s), 0)
})

test_that("a colour mapping draws a legend that never overlaps the plot (#73)", {
  skip_if_no_browser()
  p <- glyph(mtcars, x = wt, y = mpg)
  cp <- p |> mark_point(color = factor(cyl))
  tt <- function(x) titles(x, title = "Motor Trend Cars", subtitle = "Weight vs fuel efficiency", caption = "Source: mtcars")
  long <- data.frame(x = 1:6, y = c(3, 5, 2, 6, 4, 7),
    g = c("A very long category name that goes on and on", "Short", "Medium length label", "B",
          "Another fairly long label here", "C"))
  many <- data.frame(x = 1:40, y = sin(1:40), g = factor(sprintf("group %02d", 1:40)))
  s <- open_page(save_widgets(list(
    right = render(cp |> tt()),
    labelled = render(p |> mark_point(color = factor(cyl, levels = c(8, 4, 6))) |> scale_color("Set2", label = "Cylinders")),
    bottom = render(cp |> theme_tokens(legend = "bottom") |> tt()),
    none = render(cp |> theme_tokens(legend = "none")),
    nocolour = render(p |> mark_point()),
    long = render(glyph(long, x = x, y = y) |> mark_point(color = g)),
    many = render(glyph(many, x = x, y = y) |> mark_point(color = g)),
    manybottom = render(glyph(many, x = x, y = y) |> mark_point(color = g) |> theme_tokens(legend = "bottom")),
    grid = render(cp |> facet(rows = am, cols = gear) |> tt()),
    gridbottom = render(cp |> facet(cols = gear) |> theme_tokens(legend = "bottom")),
    gridfilter = render(cp |> facet(cols = am) |> selection("legend", type = "legend")),
    composed = render(compose(cp, p |> mark_point(color = factor(gear)) |> scale_color("Dark2"))),
    inset = render(p |> mark_point() |> inset(p |> mark_point(color = factor(gear)))),
    marginals = render(cp |> marginals(x = "histogram", y = "density") |> tt()),
    dark = render(cp |> theme_tokens(preset = "dark"))
  )), width = 700, height = 6700)
  watch_selections(s)

  # Each legend in div `id`: its title, entries, swatch colours, box, whether
  # entries take clicks, and which of the other things drawn in the widget
  # it overlaps (the plot areas, titles, caption, axis titles and ticks,
  # strips and marginal strips).
  legends <- function(id) js(s, sprintf("(() => {
    const root = document.getElementById('%s');
    const box = e => { const b = e.getBoundingClientRect(); return [b.left, b.top, b.right, b.bottom]; };
    const overlap = (a, b) => a[0] < b[2] - 0.5 && b[0] < a[2] - 0.5 && a[1] < b[3] - 0.5 && b[1] < a[3] - 0.5;
    const areas = [...root.querySelectorAll('.glyph-plot')].filter(g => !g.closest('.glyph-inset')).map(g => {
      const x = g.querySelector('.axis-x .domain'), y = g.querySelector('.axis-y .domain');
      return [box(x)[0], box(y)[1], box(x)[2], box(y)[3]]; });
    const others = [...root.querySelectorAll('.glyph-title, .glyph-subtitle, .glyph-caption, .glyph-facet-title, ' +
      '.glyph-facet-subtitle, .glyph-facet-caption, .axis-title, .glyph-facet-axis-title, .glyph-strip, .marginal-x, ' +
      '.marginal-y, .axis-x .tick text, .axis-y .tick text')].map(e => ({ cls: e.getAttribute('class'), box: box(e) }));
    const widget = box(root.querySelector('.html-widget'));
    return [...root.querySelectorAll('.glyph-legend')].map(l => {
      const b = box(l);
      const items = [...l.querySelectorAll('.legend-item')];
      return {
        position: l.getAttribute('data-position'),
        title: (l.querySelector('.legend-title') || {}).textContent ?? null,
        labels: items.map(i => i.querySelector('text').textContent),
        full: items.map(i => { const t = i.querySelector('title'); return t ? t.textContent : i.querySelector('text').textContent; }),
        fills: items.map(i => d3.color(i.querySelector('rect').getAttribute('fill')).formatHex()),
        textFill: items.length ? items[0].querySelector('text').getAttribute('fill') : null,
        box: b, cursor: items.length ? getComputedStyle(items[0]).cursor : null,
        inside: b[0] >= widget[0] - 0.5 && b[2] <= widget[2] + 0.5 && b[1] >= widget[1] - 0.5 && b[3] <= widget[3] + 0.5,
        overlapsPlot: areas.some(a => overlap(a, b)),
        overlaps: others.filter(o => overlap(o.box, b)).map(o => o.cls),
        area: areas[0]
      };
    });
  })()", id))
  clear_of_everything <- function(l, what) {
    expect_true(l$inside, label = paste(what, "inside the widget"))
    expect_false(l$overlapsPlot, label = paste(what, "clear of the plot area"))
    expect_identical(unlist(l$overlaps), NULL, label = paste(what, "clear of titles, axes and strips"))
  }

  # On the right by default, titled with the mapping, in level order, with
  # the palette's colours; a plain legend takes no clicks.
  r <- legends("right")
  expect_length(r, 1)
  r <- r[[1]]
  expect_identical(r$position, "right")
  expect_identical(r$title, "factor(cyl)")
  expect_identical(unlist(r$labels), c("4", "6", "8"))
  expect_identical(unlist(r$fills), unlist(js(s, "d3.schemeTableau10.slice(0, 3)")))
  expect_gt(r$box[[1]], r$area[[3]])
  expect_identical(r$cursor, "auto")
  clear_of_everything(r, "right")
  before <- js(s, "[...document.querySelectorAll('#right circle')].map(c => c.getAttribute('opacity'))")
  click_on(s, "right", ".legend-item rect", "d === '4'")
  expect_identical(js(s, "[...document.querySelectorAll('#right circle')].map(c => c.getAttribute('opacity'))"), before)
  expect_length(reported(s, "right"), 0)
  # A label set with scale_color(), and the factor's own level order.
  l <- legends("labelled")[[1]]
  expect_identical(l$title, "Cylinders")
  expect_identical(unlist(l$labels), c("8", "4", "6"))
  expect_identical(unlist(l$fills), unlist(js(s, "d3.schemeSet2.slice(0, 3)")))
  # At the bottom: under the x axis title, above the caption.
  b <- legends("bottom")[[1]]
  expect_identical(b$position, "bottom")
  expect_gt(b$box[[2]], b$area[[4]])
  clear_of_everything(b, "bottom")
  # None when turned off, or when no colour is mapped.
  expect_length(legends("none"), 0)
  expect_length(legends("nocolour"), 0)
  # Long labels are cut short, in full on hover; many categories wrap into
  # columns or rows. None of it overlaps.
  lg <- legends("long")[[1]]
  expect_true(any(grepl("…$", unlist(lg$labels))))
  expect_true("A very long category name that goes on and on" %in% unlist(lg$full))
  clear_of_everything(lg, "long labels")
  for (id in c("many", "manybottom")) {
    m <- legends(id)[[1]]
    expect_length(m$labels, 40)
    clear_of_everything(m, id)
  }
  # A facet grid: one legend for all the panels.
  for (id in c("grid", "gridbottom", "gridfilter")) {
    g <- legends(id)
    expect_length(g, 1)
    clear_of_everything(g[[1]], id)
  }
  # Its entries filter every panel when clickable, and the grid reports the
  # rows once.
  expect_identical(legends("gridfilter")[[1]]$cursor, "pointer")
  click_on(s, "gridfilter", ".legend-item rect", "d === '4'")
  wait_until(s, "window.__selections.gridfilter.length > 0")
  Sys.sleep(0.2)
  expect_length(reported(s, "gridfilter"), 1)
  expect_identical(current(s, "gridfilter"), which(mtcars$cyl != 4))
  expect_identical(js(s, "[...document.querySelectorAll('#gridfilter circle')].filter(c => +c.getAttribute('opacity') < 0.1).length"),
                   sum(mtcars$cyl == 4))
  # compose(): a legend per panel, each with its own palette.
  cps <- legends("composed")
  expect_length(cps, 2)
  expect_identical(vapply(cps, `[[`, "", "title"), c("factor(cyl)", "factor(gear)"))
  for (l in cps) clear_of_everything(l, "composed")
  # An inset has none; marginals keep clear of it.
  expect_length(legends("inset"), 0)
  clear_of_everything(legends("marginals")[[1]], "marginals")
  # The dark theme's text colour.
  expect_identical(legends("dark")[[1]]$textFill, "#e0e0e0")
  expect_length(page_errors(s), 0)
})

test_that("facet panels follow factor levels, and numbers and dates sort as themselves (#80)", {
  skip_if_no_browser()
  df <- data.frame(
    x = 1:8, y = 1:8,
    size = factor(c("small", "medium", "large", "small", "large", "medium", "small", "large"),
                  levels = c("small", "medium", "large", "huge")),
    n = c(2, 10, 1, 2, 10, NA, 1, 2),
    d = as.Date("2024-01-01") + c(10, 0, 5, 10, 0, 5, 20, 0)
  )
  p <- glyph(df, x = x, y = y) |> mark_point()
  s <- open_page(save_widgets(list(
    grid = render(p |> facet(rows = size, cols = n)),
    rows = render(p |> facet(rows = size)),
    cols = render(p |> facet(cols = n)),
    wrapped = render(p |> facet(cols = d, wrap = 2)),
    labelled = render(p |> facet(cols = size, labeller = c(small = "S", large = "L"))),
    computed = render(glyph(mtcars, x = wt, y = mpg) |> mark_point() |>
      facet(cols = factor(cyl, levels = c(8, 4, 6))))
  )), width = 700, height = 2700)
  strips <- function(id, side) unlist(js(s, sprintf(
    "[...document.querySelectorAll('#%s .glyph-strip-%s')].map(e => e.textContent)", id, side)))

  # A grid: rows in level order (no panel for the unused level), columns in
  # numeric order with the missing value last.
  expect_identical(strips("grid", "right"), c("small", "medium", "large"))
  expect_identical(strips("grid", "top"), c("1", "2", "10", "NA"))
  # One variable, stacked or wrapped, in the same order.
  expect_identical(strips("rows", "right"), c("small", "medium", "large"))
  expect_identical(strips("cols", "top"), c("1", "2", "10", "NA"))
  # Dates by time, as R prints them, in reading order across wrapped rows.
  expect_identical(strips("wrapped", "top"), format(sort(unique(df$d))))
  # The labeller still applies, in level order.
  expect_identical(strips("labelled", "top"), c("S", "medium", "L"))
  # A computed factor's levels.
  expect_identical(strips("computed", "top"), c("8", "4", "6"))
  # Each panel draws its own rows: the "10" column has 2 points.
  expect_identical(js(s, "[...document.querySelectorAll('#cols .glyph-facet-panel')].map(p => p.querySelectorAll('circle').length)"),
                   list(2L, 3L, 2L, 1L))
  expect_length(page_errors(s), 0)
})
