#' Export high-quality static maps
#'
#' Saves static choropleth maps to disk at high resolution, suitable for
#' publication and presentations. Supports multiple export formats (PNG, PDF,
#' SVG) and customizable dimensions and resolution.
#'
#' @param x An `sf` object from `get_places(..., geometry = TRUE)`.
#' @param tag Character vector of count columns (taxonomy labels) or
#'   [calc_access()] score columns to export. If `NULL` (default), exports
#'   all tags.
#' @param filename Character string specifying the output file path. The file
#'   extension determines the format: `.png`, `.pdf`, or `.svg`. If `NULL`,
#'   files are saved as `osmplaces_<tag>.<ext>` in the current directory.
#' @param format Output format: `"png"` (default), `"pdf"`, or `"svg"`.
#'   Ignored if `filename` has an extension.
#' @param width Width of the output image in inches (default: 10).
#' @param height Height of the output image in inches (default: 8).
#' @param dpi Dots per inch for raster formats (PNG). Default: 300 (publication quality).
#'   Higher values (e.g., 600) are suitable for high-resolution printing.
#' @param palette A ColorBrewer palette name, such as `"YlOrRd"` or `"Blues"`.
#' @param overwrite Logical. If `FALSE` (default), prompts before overwriting
#'   existing files.
#'
#' @return Invisibly returns a list with the filename(s) written.
#'
#' @details
#' Internally uses `ggplot2::ggsave()` to handle export. For PNG export with
#' `dpi > 150`, the `ragg` package is recommended for better performance:
#' `install.packages("ragg")`.
#'
#' @examples
#' \dontrun{
#' res <- get_places(
#'   state = "OH", county = "Cuyahoga", year = 2019,
#'   tags = c("grocery", "pharmacy"), geography = "tract", geometry = TRUE
#' )
#'
#' # Export all tags as PNG at publication quality
#' export_map_hq(res, format = "png", dpi = 300, width = 12, height = 10)
#'
#' # Export specific tag as PDF
#' export_map_hq(res, tag = "pharmacy", filename = "pharmacy_access.pdf")
#'
#' # Export as SVG for vector editing
#' export_map_hq(res, tag = "grocery", filename = "grocery_map.svg")
#' }
#' @export
export_map_hq <- function(x, tag = NULL, filename = NULL, format = "png",
                          width = 10, height = 8, dpi = 300, palette = "YlOrRd",
                          overwrite = FALSE) {
  require_pkg("ggplot2", "for export (or use `map_places()` with `interactive = FALSE`)")

  if (!inherits(x, "sf")) {
    stop("`x` must be an sf object. Re-run get_places() with `geometry = TRUE`.",
         call. = FALSE)
  }

  tags <- place_count_columns(x, tag)
  date <- attr(x, "date")
  access <- intersect(tags, attr(x, "access_columns"))
  notes <- access_notes(x, tags)

  # Determine output format
  if (!is.null(filename)) {
    ext <- tolower(sub(".*\\.", "", filename))
    if (ext %in% c("png", "pdf", "svg")) {
      format <- ext
    }
  }

  if (!format %in% c("png", "pdf", "svg")) {
    stop("`format` must be 'png', 'pdf', or 'svg'.", call. = FALSE)
  }

  if (width <= 0 || height <= 0) {
    stop("`width` and `height` must be positive.", call. = FALSE)
  }

  if (dpi <= 0) {
    stop("`dpi` must be positive.", call. = FALSE)
  }

  saved_files <- character(0)

  for (tg in tags) {
    # Create plot for this tag
    plot <- map_places_ggplot(x, tg, palette, date, access, notes)

    # Determine filename
    if (is.null(filename)) {
      output_file <- paste0("osmplaces_", tg, ".", format)
    } else if (length(tags) == 1L) {
      output_file <- filename
    } else {
      # Multiple tags: insert tag name before extension
      ext <- paste0(".", format)
      base <- sub(paste0(ext, "$"), "", filename)
      output_file <- paste0(base, "_", tg, ext)
    }

    # Check for existing file
    if (file.exists(output_file) && !overwrite) {
      proceed <- utils::menu(c("Yes", "No"),
        title = paste("Overwrite existing file:", output_file, "?"))
      if (proceed != 1L) next
    }

    # Save the plot
    if (format == "png") {
      ggplot2::ggsave(output_file, plot, width = width, height = height,
                      dpi = dpi, units = "in")
    } else if (format == "pdf") {
      ggplot2::ggsave(output_file, plot, width = width, height = height,
                      units = "in", device = "pdf")
    } else if (format == "svg") {
      ggplot2::ggsave(output_file, plot, width = width, height = height,
                      units = "in", device = "svg")
    }

    saved_files <- c(saved_files, output_file)
    message("Saved: ", output_file)
  }

  invisible(saved_files)
}
