# ohsome backends ---------------------------------------------------------
#
# count_places() takes
#   boundaries: list(ids = <character geoids>, geom = <sfc in EPSG:4326>)
#   filter:     an ohsome filter string
#   date:       a Date (snapshot)
#   client:     from ohsome_client()
# and returns a numeric vector of counts aligned with `boundaries$ids`
# (NA where the API returned nothing).

ohsome_client <- function(api_key = NULL,
                          chunk_size = 250L,
                          max_active = 5L,
                          timeout = 620,
                          verbose = TRUE) {
  base_url <- sub("/+$", "", getOption("osmplaces.ohsome_url", 
                                        "https://api.heigit.org/ohsome-api/v2"))

  api_key <- api_key %||% Sys.getenv("OHSOME_API_KEY", unset = "")
  if (!nzchar(api_key)) {
    stop("OHSOME_API_KEY is not set. Set your API key with:\n",
         "  osmplaces_api_key(\"your_key\", install = TRUE)\n\n",
         "Get a free API key at: https://account.heigit.org/signup",
         call. = FALSE)
  }

  list(base_url = base_url, api_key = api_key, chunk_size = chunk_size,
       max_active = max_active, timeout = timeout, verbose = verbose)
}

count_places <- function(boundaries, filter, date, client) {
  wkt <- sf::st_as_text(boundaries$geom)
  reqs <- lapply(wkt, ohsome_v2_request, filter = filter, date = date, client = client)

  # Send the first request alone so a bad key or filter fails fast.
  resps <- list(httr2::req_perform(reqs[[1L]]))
  if (length(reqs) > 1L) resps <- c(resps, perform_many(reqs[-1L], client))

  vapply(resps, function(r) parse_v2_count(httr2::resp_body_string(r)), numeric(1))
}

# Shared HTTP plumbing ----------------------------------------------------

ohsome_user_agent <- function() "osmplaces (R package)"

ohsome_error_body <- function(resp) {
  body <- tryCatch(httr2::resp_body_json(resp), error = function(e) NULL)
  if (!is.list(body)) return(NULL)
  msg <- body$message %||% body$detail %||% body$error
  if (is.null(msg)) return(NULL)
  if (is.list(msg)) msg <- as.character(jsonlite::toJSON(msg, auto_unbox = TRUE))
  as.character(msg)
}

ohsome_finalize <- function(req, client) {
  req <- httr2::req_user_agent(req, ohsome_user_agent())
  req <- httr2::req_timeout(req, client$timeout)
  req <- httr2::req_retry(
    req,
    max_tries = 3L,
    is_transient = function(resp) httr2::resp_status(resp) %in% c(429L, 502L, 503L, 504L)
  )
  httr2::req_error(req, body = ohsome_error_body)
}

# v2: one polygon per request --------------------------------------------

# A snapshot is requested as a one-day time series and the first value is used.
# Adjust here if v2 accepts a plain timestamp for the count endpoint.
v2_time_spec <- function(date) {
  list(start = format(date), end = format(date + 1), interval = "P1D")
}

ohsome_v2_request <- function(wkt, filter, date, client) {
  req <- httr2::request(client$base_url)
  req <- httr2::req_url_path_append(req, "stats/features/count.json")
  req <- httr2::req_headers(req, Authorization = client$api_key)
  req <- httr2::req_body_json(
    req,
    list(aoi = wkt, filter = filter, time = v2_time_spec(date)),
    auto_unbox = TRUE
  )
  ohsome_finalize(req, client)
}

parse_v2_count <- function(txt) {
  parsed <- jsonlite::fromJSON(txt, simplifyVector = FALSE)
  v <- unlist(parsed$result$value)
  if (length(v)) as.numeric(v[[1L]]) else NA_real_
}

# Run requests concurrently; anything that failed is retried one at a time so
# the usual retry/backoff and error messages apply.
perform_many <- function(reqs, client) {
  resps <- httr2::req_perform_parallel(
    reqs, on_error = "continue", progress = client$verbose,
    max_active = client$max_active
  )
  failed <- which(!vapply(resps, inherits, logical(1), what = "httr2_response"))
  for (i in failed) resps[[i]] <- httr2::req_perform(reqs[[i]])
  resps
}


# API Key Helper Function -------------------------------------------------

#' Set or Get the OHSOME API Key
#'
#' This function provides a convenient way to store your OHSOME API key
#' for use with osmplaces functions. You can store the key persistently
#' in your .Renviron file or for the current session only.
#'
#' @param key Your OHSOME API key. Get a free key at
#'   https://account.heigit.org/signup
#' @param install If `TRUE`, the key is written to your `.Renviron` file
#'   and will persist across sessions. If `FALSE` (default), the key is
#'   set for the current session only.
#'
#' @details
#' This function is modeled after `tidycensus::census_api_key()` and
#' `googlesheets4::gs4_auth()` for a familiar API key management experience.
#'
#' **For persistent setup (recommended):**
#' ```r
#' osmplaces_api_key("your_key_here", install = TRUE)
#' ```
#'
#' Then restart R and all osmplaces functions will use your stored key.
#'
#' **For session-only setup:**
#' ```r
#' osmplaces_api_key("your_key_here")
#' ```
#'
#' @return Invisibly returns the API key (or empty string if unset).
#'   Prints a confirmation message.
#'
#' @examples
#' \dontrun{
#' # Persistent setup (one-time)
#' osmplaces_api_key("your_api_key_from_heigit", install = TRUE)
#'
#' # Then use osmplaces functions normally:
#' get_places(state = "OH", year = 2019)
#' }
#' @export
osmplaces_api_key <- function(key, install = FALSE) {
  if (install) {
    home <- Sys.getenv("HOME")
    renv <- file.path(home, ".Renviron")

    if (file.exists(renv)) {
      renv_lines <- readLines(renv)
    } else {
      renv_lines <- character(0)
    }

    # Remove existing OHSOME_API_KEY line if present
    renv_lines <- renv_lines[!grepl("^OHSOME_API_KEY=", renv_lines)]

    # Add the new key
    new_line <- paste0("OHSOME_API_KEY=", key)
    renv_lines <- c(renv_lines, new_line)

    writeLines(renv_lines, renv)
    message("OHSOME API key added to ~/.Renviron")
    message("Restart R for the key to take effect across sessions.")
  } else {
    Sys.setenv(OHSOME_API_KEY = key)
    message("OHSOME API key set for this session only.")
    message("Use `install = TRUE` to save the key permanently.")
  }

  invisible(key)
}
