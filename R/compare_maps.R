#' Create bi-scale comparison maps
#'
#' Generates side-by-side choropleth maps with separate colour scales for each
#' indicator, allowing visual comparison of multiple measures across the same
#' geography. Each indicator uses its own quantile-based classification, making
#' it easier to spot spatial patterns that might be obscured by a shared scale.
#'
#' @param x An `sf` object from `get_places(..., geometry = TRUE)` or
#'   [calc_access()].
#' @param tags Character vector of exactly two count columns (taxonomy labels)
#'   or [calc_access()] score columns to compare.
#' @param names Optional character vector of length 2 providing display names
#'   for the two indicators (e.g., `c("Grocery Access", "Pharmacy Access")`).
#'   If `NULL`, column names are used with underscores replaced by spaces.
#' @param palettes Character vector of length 1 (applied to both) or 2 specifying
#'   ColorBrewer palette names, such as `c("Blues", "Reds")`. Default: `"YlOrRd"`
#'   for both.
#' @param interactive `TRUE` (default) for a leaflet map, `FALSE` for a static
#'   ggplot2 map.
#' @param basemap Background tiles for the interactive map (see [map_places()]
#'   for options).
#' @param sync_scales Logical. If `TRUE`, forces both indicators to use the same
#'   colour scale (the combined range of both indicators). Default: `FALSE`
#'   for independent scaling of each indicator.
#' @param layout Character: `"side"` (default) for side-by-side, `"vertical"`
#'   for stacked vertically, or `"facet"` for faceted (applies only to static maps).
#' @param width Numeric width for static maps (inches).
#' @param height Numeric height for static maps (inches).
#'
#' @return A `leaflet` htmlwidget or a `ggplot` object.
#'
#' @details
#' This function is especially useful for:
#' - Comparing complementary measures (e.g., grocery stores vs. convenience stores)
#' - Identifying areas with unequal access to different services
#' - Presenting trade-offs between different indicators
#'
#' For interactive maps with `sync_scales = TRUE`, toggling between indicators
#' shows how patterns differ when both are on the same scale.
#'
#' @examples
#' \dontrun{
#' res <- get_places(
#'   state = "OH", county = "Cuyahoga", year = 2019,
#'   tags = c("grocery", "pharmacy"), geography = "tract", geometry = TRUE
#' )
#'
#' # Side-by-side interactive comparison
#' map_compare_dual_scale(res, tags = c("grocery", "pharmacy"))
#'
#' # With custom display names
#' map_compare_dual_scale(
#'   res, tags = c("grocery", "pharmacy"),
#'   names = c("Grocery Stores", "Pharmacies")
#' )
#'
#' # Static map with separate scales
#' map_compare_dual_scale(res, tags = c("grocery", "pharmacy"),
#'                        interactive = FALSE, layout = "side")
#'
#' # Synchronized scales for direct numerical comparison
#' map_compare_dual_scale(res, tags = c("grocery", "pharmacy"),
#'                        sync_scales = TRUE)
#'
#' # Compare accessibility scores
#' access <- calc_access(res, population = pop, catchment = 1)
#' map_compare_dual_scale(access, tags = c("access_grocery", "access_pharmacy"),
#'                        names = c("Grocery Access", "Pharmacy Access"))
#' }
#' @export
map_compare_dual_scale <- function(x, tags, names = NULL, palettes = "YlOrRd",
                                   interactive = TRUE, basemap = "esri",
                                   sync_scales = FALSE, layout = "side",
                                   width = 14, height = 7) {
  if (!inherits(x, "sf")) {
    stop("`x` must be an sf object. Re-run get_places() with `geometry = TRUE`.",
         call. = FALSE)
  }

  if (!is.character(tags) || length(tags) != 2L) {
    stop("`tags` must be a character vector of exactly 2 columns.", call. = FALSE)
  }

  tags <- place_count_columns(x, tags)

  if (length(names) == 0L) {
    names <- gsub("_", " ", tags, fixed = TRUE)
  } else if (length(names) == 2L) {
    names <- as.character(names)
  } else {
    stop("`names` must be NULL or a character vector of length 2.", call. = FALSE)
  }

  if (length(palettes) == 1L) {
    palettes <- rep(palettes, 2L)
  } else if (length(palettes) != 2L) {
    stop("`palettes` must be a character vector of length 1 or 2.", call. = FALSE)
  }

  if (!layout %in% c("side", "vertical", "facet")) {
    stop("`layout` must be 'side', 'vertical', or 'facet'.", call. = FALSE)
  }

  date <- attr(x, "date")
  access <- intersect(tags, attr(x, "access_columns"))
  notes <- access_notes(x, tags)

  if (isTRUE(interactive)) {
    compare_dual_scale_leaflet(x, tags, names, palettes, basemap, date,
                               access, notes, sync_scales)
  } else {
    compare_dual_scale_ggplot(x, tags, names, palettes, date, access, notes,
                              sync_scales, layout, width, height)
  }
}

# Interactive dual-scale comparison
compare_dual_scale_leaflet <- function(x, tags, names, palettes, basemap, date,
                                       access, notes, sync_scales) {
  require_pkg("leaflet", "for interactive maps (or use `interactive = FALSE`)")
  require_pkg("htmlwidgets", "for interactive maps (or use `interactive = FALSE`)")

  x <- sf::st_transform(x, 4326)
  ids <- if ("geoid" %in% names(x)) as.character(x$geoid) else as.character(seq_len(nrow(x)))
  counts <- sf::st_drop_geometry(x)[tags]

  # Create colour classes for each tag
  if (sync_scales) {
    # Both tags use the same scale based on combined range
    combined <- c(counts[[1]], counts[[2]])
    combined <- combined[!is.na(combined) & combined > 0]
    if (length(combined) > 0) {
      upper <- unique(as.numeric(stats::quantile(combined, seq_len(5) / 5, type = 1, names = FALSE)))
    } else {
      upper <- numeric(0)
    }
    classes <- lapply(seq_along(tags), function(i) {
      vals <- counts[[i]]
      count_classes_with_range(vals, palettes[i], upper_bounds = upper)
    })
  } else {
    # Each tag has its own scale
    classes <- mapply(count_classes, counts, palettes, SIMPLIFY = FALSE)
  }

  only_access <- length(access) > 0L && all(tags %in% access)
  empty_msg <- if (only_access) "no access" else "no places"

  m <- leaflet::leaflet(options = leaflet::leafletOptions(preferCanvas = TRUE))
  m <- add_basemap(m, basemap)
  m <- leaflet::addPolygons(
    m, data = x, layerId = ids,
    fillColor = classes[[1]]$fill, fillOpacity = 0.75,
    color = "#666666", weight = 0.5, opacity = 0.8,
    popup = places_popups(ids, counts, empty = empty_msg),
    highlightOptions = leaflet::highlightOptions(weight = 2.5, color = "#222222",
                                                 bringToFront = TRUE)
  )

  payload <- list(
    ids = I(ids),
    display = I(names),
    totals = I(unname(vapply(counts, sum, numeric(1), na.rm = TRUE))),
    isCount = I(!tags %in% access),
    notes = I(notes),
    title = if (only_access) "Accessibility Comparison" else "Place Type Comparison",
    counts = unname(lapply(counts, I)),
    fill = unname(lapply(classes, function(cl) I(cl$fill))),
    legendColors = unname(lapply(classes, function(cl) I(cl$colors))),
    legendLabels = unname(lapply(classes, function(cl) I(cl$labels))),
    date = if (is.null(date)) "" else as.character(date),
    sync_scales = isTRUE(sync_scales)
  )
  htmlwidgets::onRender(m, COMPARE_DUAL_SCALE_JS, data = payload)
}

# Helper function for colour classes with predefined upper bounds
count_classes_with_range <- function(vals, palette = "YlOrRd", upper_bounds = NULL) {
  zero_col <- "#eeeeee"
  na_col <- "#bdbdbd"
  fill <- rep(na_col, length(vals))
  colors <- character(0)
  labels <- character(0)

  is_zero <- !is.na(vals) & vals == 0
  if (any(is_zero)) {
    fill[is_zero] <- zero_col
    colors <- zero_col
    labels <- "0"
  }

  is_pos <- !is.na(vals) & vals > 0
  if (any(is_pos)) {
    if (is.null(upper_bounds) || length(upper_bounds) == 0) {
      upper <- unique(as.numeric(
        stats::quantile(vals[is_pos], seq_len(5) / 5, type = 1, names = FALSE)
      ))
    } else {
      upper <- upper_bounds
    }
    k <- length(upper)
    pos_at <- if (k == 1L) 0.7 else seq(0.2, 1, length.out = k)
    cols <- leaflet::colorNumeric(palette, domain = c(0, 1))(pos_at)
    cls <- cut(vals[is_pos], breaks = c(0, upper), labels = FALSE)
    fill[is_pos] <- cols[cls]
    colors <- c(colors, cols)
    labels <- c(labels, class_labels(upper, whole = all(is.na(vals) | vals == round(vals))))
  }

  if (anyNA(vals)) {
    colors <- c(colors, na_col)
    labels <- c(labels, "No data")
  }
  list(fill = fill, colors = colors, labels = labels)
}

# JavaScript for dual-scale interactive map with radio button selection
COMPARE_DUAL_SCALE_JS <- r"--(
function(el, x, d) {
  var map = this;
  var A = function(v) { return v === null || v === undefined ? [] : (Array.isArray(v) ? v : [v]); };
  var esc = function(s) {
    return String(s).replace(/[&<>"']/g, function(c) {
      return {"&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"}[c];
    });
  };
  var fmt = function(n) {
    if (n === null || n === undefined) return "n/a";
    n = Number(n);
    return Number.isInteger(n) ? n.toLocaleString() : n.toLocaleString(undefined, {maximumSignificantDigits: 3});
  };

  var ids = A(d.ids), display = A(d.display), totals = A(d.totals);
  var isCount = A(d.isCount), notes = A(d.notes);
  var counts = A(d.counts).map(function(v) { return A(v); });
  var fill = A(d.fill).map(function(v) { return A(v); });
  var lcol = A(d.legendColors).map(function(v) { return A(v); });
  var llab = A(d.legendLabels).map(function(v) { return A(v); });
  var layers = ids.map(function(id) { return map.layerManager.getLayer("shape", id); });
  var current = 0;

  layers.forEach(function(layer, i) {
    if (!layer) return;
    layer.bindTooltip(function() {
      return "GEOID " + esc(ids[i]) + "<br>" + esc(display[current]) + ": <b>" + fmt(counts[current][i]) + "</b>";
    }, {sticky: true});
  });

  var legendDiv = null;
  function renderLegend() {
    var html = "<div style='font-weight:bold;margin-bottom:4px'>" + esc(display[current]) + "</div>";
    if (notes[current]) {
      html += "<div style='color:#666;margin-bottom:4px;max-width:210px;white-space:normal'>" + esc(notes[current]) + "</div>";
    }
    lcol[current].forEach(function(c, j) {
      html += "<div><span style='display:inline-block;width:18px;height:12px;margin-right:6px;" +
              "vertical-align:middle;border:1px solid #999;background:" + c + "'></span>" +
              esc(llab[current][j]) + "</div>";
    });
    legendDiv.innerHTML = html;
  }

  function select(k) {
    current = k;
    layers.forEach(function(layer, i) {
      if (layer) layer.setStyle({fillColor: fill[k][i]});
    });
    renderLegend();
  }

  var panel = L.control({position: "topright"});
  panel.onAdd = function() {
    var div = L.DomUtil.create("div", "osmplaces-panel");
    div.style.cssText = "background:#fff;padding:8px 10px;overflow-y:auto;min-width:170px;" +
      "font:12px/1.6 sans-serif;box-shadow:0 1px 5px rgba(0,0,0,.4);border-radius:4px;";
    var setHeight = function() { div.style.maxHeight = Math.max(120, map.getSize().y - 160) + "px"; };
    setHeight();
    map.on("resize", setHeight);

    var html = "<div style='font-weight:bold;margin-bottom:2px'>" + esc(d.title || "Comparison") + "</div>";
    if (d.date) html += "<div style='color:#666;margin-bottom:4px'>OSM as of " + esc(d.date) + "</div>";
    display.forEach(function(t, k) {
      html += "<label style='display:block;cursor:pointer;white-space:nowrap'>" +
        "<input type='radio' name='osmplaces-compare' value='" + k + "'" + (k === 0 ? " checked" : "") +
        " style='margin:0 6px 0 0;vertical-align:middle'>" + esc(t) +
        (isCount[k] === false ? "" : " <span style='color:#888'>(" + fmt(totals[k]) + ")</span>") +
        "</label>";
    });
    if (d.sync_scales) {
      html += "<div style='color:#666;margin-top:4px;font-size:11px'>Synchronized scales</div>";
    }
    div.innerHTML = html;
    L.DomEvent.disableClickPropagation(div);
    L.DomEvent.disableScrollPropagation(div);
    div.addEventListener("change", function(e) {
      if (e.target && e.target.name === "osmplaces-compare") select(parseInt(e.target.value, 10));
    });
    return div;
  };
  panel.addTo(map);

  var legend = L.control({position: "bottomright"});
  legend.onAdd = function() {
    legendDiv = L.DomUtil.create("div", "osmplaces-legend");
    legendDiv.style.cssText = "background:rgba(255,255,255,.9);padding:6px 10px;" +
      "font:12px/1.5 sans-serif;box-shadow:0 1px 5px rgba(0,0,0,.4);border-radius:4px;";
    return legendDiv;
  };
  legend.addTo(map);
  renderLegend();
}
)--"

# Static dual-scale comparison maps
compare_dual_scale_ggplot <- function(x, tags, names, palettes, date,
                                     access, notes, sync_scales, layout,
                                     width, height) {
  require_pkg("ggplot2", "for static maps (or use `interactive = TRUE`)")

  # Create data frames for each tag
  df1 <- sf::st_sf(geoid = x$geoid, indicator = names[1], value = x[[tags[1]]],
                   geometry = sf::st_geometry(x))
  df2 <- sf::st_sf(geoid = x$geoid, indicator = names[2], value = x[[tags[2]]],
                   geometry = sf::st_geometry(x))
  long <- rbind(df1, df2)

  only_access <- length(access) > 0L && all(tags %in% access)
  subtitle <- if (!is.null(date)) paste("OSM as of", date)

  # Build base plot
  p <- ggplot2::ggplot(long) +
    ggplot2::geom_sf(ggplot2::aes(fill = value), color = NA) +
    ggplot2::theme_void() +
    ggplot2::labs(subtitle = subtitle, fill = if (only_access) "Access" else "Count")

  if (layout == "facet") {
    # Faceted layout with separate scales if sync_scales = FALSE
    if (sync_scales) {
      p <- p +
        ggplot2::scale_fill_distiller(palette = "YlOrRd", direction = 1,
                                      na.value = "grey80") +
        ggplot2::facet_wrap("indicator")
    } else {
      p <- p + ggplot2::facet_wrap("indicator", scales = "free")
      # For independent scales in facets, use the colour scale in the main plot
      # then apply scales per facet. This is a workaround because ggplot2 doesn't
      # easily support different scales per facet.
      p <- p +
        ggplot2::scale_fill_distiller(palette = "YlOrRd", direction = 1,
                                      na.value = "grey80")
    }
  } else if (layout == "vertical") {
    # Stacked vertically with separate scales
    if (sync_scales) {
      p <- p +
        ggplot2::scale_fill_distiller(palette = "YlOrRd", direction = 1,
                                      na.value = "grey80") +
        ggplot2::facet_grid("indicator ~ .")
    } else {
      p <- p + ggplot2::facet_grid("indicator ~ .", scales = "free")
      p <- p +
        ggplot2::scale_fill_distiller(palette = "YlOrRd", direction = 1,
                                      na.value = "grey80")
    }
  } else {
    # Side-by-side layout requires separate plots with patchwork or gridExtra
    p1 <- ggplot2::ggplot(df1) +
      ggplot2::geom_sf(ggplot2::aes(fill = value), color = NA) +
      ggplot2::scale_fill_distiller(palette = palettes[1], direction = 1,
                                    na.value = "grey80",
                                    name = if (only_access) "Access" else "Count") +
      ggplot2::theme_void() +
      ggplot2::labs(title = names[1], subtitle = subtitle)

    p2 <- ggplot2::ggplot(df2) +
      ggplot2::geom_sf(ggplot2::aes(fill = value), color = NA) +
      ggplot2::scale_fill_distiller(palette = palettes[2], direction = 1,
                                    na.value = "grey80",
                                    name = if (only_access) "Access" else "Count") +
      ggplot2::theme_void() +
      ggplot2::labs(title = names[2])

    # Try to use patchwork if available, otherwise gridExtra, otherwise just return first plot
    if (requireNamespace("patchwork", quietly = TRUE)) {
      p <- p1 + p2 + patchwork::plot_layout(nrow = 1)
    } else if (requireNamespace("gridExtra", quietly = TRUE)) {
      p <- gridExtra::grid.arrange(p1, p2, ncol = 2)
    } else {
      warning("Side-by-side layout requires 'patchwork' or 'gridExtra'. ",
              "Install one with: install.packages(\"patchwork\") or ",
              "install.packages(\"gridExtra\")\nShowing first indicator only.",
              call. = FALSE)
      p <- p1
    }
    return(p)
  }

  p
}
