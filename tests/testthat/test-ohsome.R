test_that("v2 responses are parsed", {
  txt <- '{"result":{"timestamp":["2019-01-01T00:00:00Z","2019-01-02T00:00:00Z"],"value":[5,7]}}'
  expect_equal(parse_v2_count(txt), 5)
  expect_true(is.na(parse_v2_count('{"result":{"timestamp":[],"value":[]}}')))
})

test_that("ohsome_client requires an API key", {
  withr_key <- Sys.getenv("OHSOME_API_KEY", unset = NA)
  Sys.unsetenv("OHSOME_API_KEY")
  on.exit(if (!is.na(withr_key)) Sys.setenv(OHSOME_API_KEY = withr_key), add = TRUE)
  expect_error(ohsome_client(), "OHSOME_API_KEY")
  expect_equal(ohsome_client(api_key = "k")$api_key, "k")
})

test_that("count_places reads the first snapshot value", {
  boundaries <- list(ids = "a", geom = sf::st_sfc(square(0), crs = 4326))
  client <- ohsome_client(api_key = "k", verbose = FALSE)

  httr2::local_mocked_responses(function(req) {
    httr2::response_json(body = list(result = list(
      timestamp = list("2019-01-01T00:00:00Z", "2019-01-02T00:00:00Z"),
      value = list(9, 10)
    )))
  })

  out <- count_places(boundaries, "amenity=pharmacy", as.Date("2019-01-01"), client)
  expect_equal(out, 9)
})
