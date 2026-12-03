test_that("export_map_hq requires an sf object", {
  expect_error(export_map_hq(data.frame(geoid = "a", pharmacy = 1L)), "geometry = TRUE")
})

test_that("export_map_hq validates parameters", {
  skip_if_not_installed("ggplot2")
  x <- make_places_sf()

  expect_error(export_map_hq(x, format = "bmp"), "format.*must be")
  expect_error(export_map_hq(x, width = -1), "must be positive")
  expect_error(export_map_hq(x, height = 0), "must be positive")
  expect_error(export_map_hq(x, dpi = -100), "must be positive")
})

test_that("export_map_hq determines format from filename extension", {
  skip_if_not_installed("ggplot2")
  x <- make_places_sf()

  # Verify format detection (we can't actually save files in tests easily,
  # but we can verify the logic by checking for proper error handling)
  expect_error(export_map_hq(x, filename = "test.png", format = "bmp"), NA)
  expect_error(export_map_hq(x, filename = "test.pdf", format = "bmp"), NA)
})

test_that("export_map_hq exports single tag", {
  skip_if_not_installed("ggplot2")
  x <- make_places_sf()

  # Create a temporary file for testing
  tempfile <- tempfile(fileext = ".png")
  on.exit(unlink(tempfile))

  expect_silent(result <- export_map_hq(x, tag = "pharmacy", filename = tempfile))
  expect_identical(result, tempfile)
  expect_true(file.exists(tempfile))
})

test_that("export_map_hq handles multiple tags", {
  skip_if_not_installed("ggplot2")
  x <- make_places_sf()

  # Test with temporary directory
  tmpdir <- tempdir()
  original_wd <- getwd()
  on.exit(setwd(original_wd))
  setwd(tmpdir)

  # Clean up any previous test files
  unlink("osmplaces_*.png")

  expect_silent(result <- export_map_hq(x, format = "png", overwrite = TRUE))
  expect_length(result, 2L)
  expect_true(all(file.exists(result)))

  unlink(result)
})

test_that("map_compare_dual_scale requires exactly 2 tags", {
  x <- make_places_sf()

  expect_error(map_compare_dual_scale(x, tags = "pharmacy"), "exactly 2")
  expect_error(map_compare_dual_scale(x, tags = c("pharmacy", "bank", "grocery")), "exactly 2")
})

test_that("map_compare_dual_scale validates palettes argument", {
  x <- make_places_sf()

  expect_error(map_compare_dual_scale(x, tags = c("pharmacy", "bank"), palettes = numeric(0)), NA)
  expect_error(map_compare_dual_scale(x, tags = c("pharmacy", "bank"), palettes = c("a", "b", "c")), "length 1 or 2")
})

test_that("map_compare_dual_scale validates layout argument", {
  x <- make_places_sf()

  expect_error(map_compare_dual_scale(x, tags = c("pharmacy", "bank"), layout = "invalid"), "layout")
})

test_that("map_compare_dual_scale returns a leaflet object for interactive maps", {
  skip_if_not_installed("leaflet")
  skip_if_not_installed("htmlwidgets")
  x <- make_places_sf()

  m <- map_compare_dual_scale(x, tags = c("pharmacy", "bank"), interactive = TRUE)
  expect_s3_class(m, "leaflet")
  payload <- m$jsHooks$render[[1]]$data
  expect_equal(unclass(payload$display), c("pharmacy", "bank"))
  expect_length(payload$fill, 2L)
})

test_that("map_compare_dual_scale returns a ggplot object for static maps", {
  skip_if_not_installed("ggplot2")
  x <- make_places_sf()

  # Facet layout (doesn't require patchwork)
  p <- map_compare_dual_scale(x, tags = c("pharmacy", "bank"), interactive = FALSE, layout = "facet")
  expect_s3_class(p, "ggplot")
})

test_that("map_compare_dual_scale accepts custom names", {
  skip_if_not_installed("leaflet")
  skip_if_not_installed("htmlwidgets")
  x <- make_places_sf()

  names <- c("Drugs", "Money")
  m <- map_compare_dual_scale(x, tags = c("pharmacy", "bank"), names = names, interactive = TRUE)
  payload <- m$jsHooks$render[[1]]$data
  expect_equal(unclass(payload$display), names)
})

test_that("map_compare_dual_scale applies palettes correctly", {
  skip_if_not_installed("leaflet")
  skip_if_not_installed("htmlwidgets")
  x <- make_places_sf()

  # Single palette applied to both
  m1 <- map_compare_dual_scale(x, tags = c("pharmacy", "bank"), palettes = "Blues")
  expect_s3_class(m1, "leaflet")

  # Different palettes for each
  m2 <- map_compare_dual_scale(x, tags = c("pharmacy", "bank"), palettes = c("Blues", "Reds"))
  expect_s3_class(m2, "leaflet")
})

test_that("map_compare_dual_scale respects sync_scales parameter", {
  skip_if_not_installed("leaflet")
  skip_if_not_installed("htmlwidgets")
  x <- make_places_sf()

  m_independent <- map_compare_dual_scale(x, tags = c("pharmacy", "bank"), sync_scales = FALSE)
  m_synced <- map_compare_dual_scale(x, tags = c("pharmacy", "bank"), sync_scales = TRUE)

  expect_s3_class(m_independent, "leaflet")
  expect_s3_class(m_synced, "leaflet")

  # Both should be leaflets, but with different scale logic
  payload_synced <- m_synced$jsHooks$render[[1]]$data
  expect_true(payload_synced$sync_scales)
})

test_that("count_classes_with_range uses provided upper bounds", {
  skip_if_not_installed("leaflet")
  vals <- c(0, 1, 5, 10, 15, 20, NA)
  upper_bounds <- c(5, 10, 20)

  cl <- count_classes_with_range(vals, upper_bounds = upper_bounds)
  expect_length(cl$fill, length(vals))
  expect_equal(cl$labels[[1]], "0")
  expect_equal(cl$labels[[length(cl$labels)]], "No data")
})
