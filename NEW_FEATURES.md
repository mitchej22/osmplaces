# New Features: High-Quality Maps and Comparisons

This document describes two new functions added to osmplaces for creating publication-quality maps and comparing multiple indicators visually.

## Overview

### `export_map_hq()`

Saves static choropleth maps to disk at high resolution in multiple formats (PNG, PDF, SVG). Perfect for:
- Publication-ready figures for academic papers
- High-quality presentation slides
- Web and print outputs at different resolutions
- Batch exporting multiple indicators with consistent styling

**Key Features:**
- Multiple export formats: PNG (raster), PDF (vector), SVG (vector)
- Customizable resolution (DPI) for different use cases
- Configurable dimensions and colour palettes
- Batch export all tags or select individual indicators
- File overwrite protection with interactive prompts

### `map_compare_dual_scale()`

Creates side-by-side choropleth maps with separate colour scales for each indicator. Ideal for:
- Comparing complementary measures (e.g., grocery vs. convenience stores)
- Identifying areas of unequal access to different services
- Presenting trade-offs between indicators
- Interactive exploration of multi-indicator patterns

**Key Features:**
- Side-by-side, vertical, or faceted layouts
- Independent or synchronized colour scales
- Interactive (leaflet) or static (ggplot2) output
- Custom display names and colour palettes
- Works with both raw place counts and accessibility scores

---

## Quick Start

### Export High-Quality Maps

```r
library(osmplaces)

# Get data with geometry
places <- get_places(
  state = "OH", county = "Cuyahoga", year = 2019,
  tags = c("grocery", "pharmacy"), 
  geography = "tract", 
  geometry = TRUE
)

# Export as publication-quality PNG (300 dpi)
export_map_hq(places, format = "png", dpi = 300, width = 10, height = 8)

# Export specific tag as PDF
export_map_hq(places, tag = "pharmacy", filename = "pharmacy.pdf", width = 7, height = 6)

# Batch export all tags as SVG
export_map_hq(places, format = "svg")
```

### Create Comparison Maps

```r
# Interactive side-by-side comparison
map_compare_dual_scale(
  places,
  tags = c("grocery", "pharmacy"),
  names = c("Grocery Stores", "Pharmacies")
)

# Static map with synchronized scales
map_compare_dual_scale(
  places,
  tags = c("grocery", "pharmacy"),
  interactive = FALSE,
  sync_scales = TRUE,
  layout = "side"
)

# Compare accessibility scores
access <- calc_access(places, population = pop, catchment = 1)
map_compare_dual_scale(
  access,
  tags = c("access_grocery", "access_pharmacy"),
  names = c("Grocery Access", "Pharmacy Access")
)
```

---

## Function Reference

### `export_map_hq()`

```r
export_map_hq(
  x,
  tag = NULL,
  filename = NULL,
  format = "png",
  width = 10,
  height = 8,
  dpi = 300,
  palette = "YlOrRd",
  overwrite = FALSE
)
```

**Arguments:**

| Argument | Type | Default | Description |
|----------|------|---------|-------------|
| `x` | sf | — | sf object from `get_places(..., geometry = TRUE)` |
| `tag` | character | NULL | Column(s) to export; NULL exports all |
| `filename` | character | NULL | Output file path; extension determines format |
| `format` | character | "png" | "png", "pdf", or "svg" |
| `width` | numeric | 10 | Image width in inches |
| `height` | numeric | 8 | Image height in inches |
| `dpi` | numeric | 300 | Resolution for PNG (publication quality) |
| `palette` | character | "YlOrRd" | ColorBrewer palette name |
| `overwrite` | logical | FALSE | Overwrite existing files without prompting |

**Returns:** Invisibly, a character vector of saved filenames.

**Examples:**

```r
# Publication-quality single figure
export_map_hq(places, tag = "grocery", 
              filename = "figure_grocery.pdf", 
              width = 7, height = 6)

# Web-resolution PNG
export_map_hq(places, format = "png", dpi = 150, width = 10, height = 8)

# High-resolution print PNG (600 dpi)
export_map_hq(places, tag = "pharmacy", 
              filename = "pharmacy_hires.png",
              dpi = 600, width = 10, height = 10)

# Batch export with custom palette
export_map_hq(places, format = "png", palette = "Blues", 
              dpi = 300, overwrite = TRUE)
```

---

### `map_compare_dual_scale()`

```r
map_compare_dual_scale(
  x,
  tags,
  names = NULL,
  palettes = "YlOrRd",
  interactive = TRUE,
  basemap = "esri",
  sync_scales = FALSE,
  layout = "side",
  width = 14,
  height = 7
)
```

**Arguments:**

| Argument | Type | Default | Description |
|----------|------|---------|-------------|
| `x` | sf | — | sf object from `get_places()` or `calc_access()` |
| `tags` | character | — | Exactly 2 column names to compare |
| `names` | character | NULL | Display names (default: column names with underscores as spaces) |
| `palettes` | character | "YlOrRd" | 1 or 2 ColorBrewer palette names |
| `interactive` | logical | TRUE | TRUE for leaflet, FALSE for ggplot2 |
| `basemap` | character | "esri" | "esri", "osm", "none", or custom tile URL |
| `sync_scales` | logical | FALSE | Use same scale for both indicators |
| `layout` | character | "side" | "side", "vertical", or "facet" |
| `width` | numeric | 14 | Static map width in inches |
| `height` | numeric | 7 | Static map height in inches |

**Returns:** A `leaflet` htmlwidget or a `ggplot` object.

**Examples:**

```r
# Interactive comparison with independent scales
map_compare_dual_scale(places, tags = c("grocery", "pharmacy"))

# Custom names and palettes
map_compare_dual_scale(
  places,
  tags = c("grocery", "pharmacy"),
  names = c("Supermarkets", "Drug Stores"),
  palettes = c("Greens", "Reds")
)

# Synchronized scales for direct numerical comparison
map_compare_dual_scale(places, tags = c("grocery", "pharmacy"),
                       sync_scales = TRUE)

# Static side-by-side maps
p <- map_compare_dual_scale(places, tags = c("grocery", "pharmacy"),
                            interactive = FALSE, layout = "side")
ggplot2::ggsave("comparison.png", p, width = 14, height = 7, dpi = 300)

# Vertically stacked static maps
map_compare_dual_scale(places, tags = c("grocery", "pharmacy"),
                       interactive = FALSE, layout = "vertical")

# Compare accessibility metrics
access <- calc_access(places, population = pop, catchment = 1)
map_compare_dual_scale(access, 
                       tags = c("access_grocery", "access_pharmacy"),
                       names = c("Grocery Accessibility", "Pharmacy Accessibility"))
```

---

## Common Workflows

### Workflow 1: Publication Figure with Multiple Indicators

```r
library(osmplaces)

# Fetch data
places <- get_places(
  state = "MA", county = "Suffolk", year = 2019,
  tags = c("pharmacy", "healthcare", "bank"),
  geography = "tract", geometry = TRUE
)

# Export each as publication-quality PDF
for (tag in c("pharmacy", "healthcare", "bank")) {
  export_map_hq(places, tag = tag,
                filename = paste0("figure_", tag, ".pdf"),
                width = 7, height = 6, dpi = 300)
}

# Export comparison as PNG for web
map_compare_dual_scale(places, tags = c("pharmacy", "healthcare"),
                       interactive = FALSE, layout = "side") %>%
  ggplot2::ggsave("comparison_web.png", width = 14, height = 7, dpi = 150)
```

### Workflow 2: Presentation Slides

```r
# Export multiple maps for slides at screen resolution
indicators <- c("grocery", "pharmacy", "bank", "library")

lapply(indicators, function(tag) {
  export_map_hq(places, tag = tag,
                filename = paste0("slide_", tag, ".png"),
                width = 10, height = 8, dpi = 200)
})

# Interactive comparison for live exploration during presentation
map_compare_dual_scale(places, tags = c("grocery", "pharmacy"),
                       basemap = "none")  # No tiles for reliability
```

### Workflow 3: Research Presentation with Accessibility Analysis

```r
# Calculate accessibility
access <- calc_access(places, population = acs_pop, catchment = 1.5)

# High-resolution maps for paper
export_map_hq(access, tag = "access_pharmacy",
              filename = "appendix_pharmacy_access.pdf",
              width = 7, height = 6)

# Interactive comparison for talk
map_compare_dual_scale(access,
                       tags = c("access_pharmacy", "access_healthcare"),
                       names = c("Pharmacy Accessibility", "Healthcare Accessibility"),
                       sync_scales = TRUE)
```

### Workflow 4: Batch Processing Multiple Areas

```r
# Process multiple counties
counties <- c("Cuyahoga", "Franklin", "Hamilton")

for (county in counties) {
  places <- get_places(state = "OH", county = county, year = 2019,
                       tags = c("grocery", "pharmacy"),
                       geography = "tract", geometry = TRUE)
  
  # Export all indicators
  export_map_hq(places, format = "png", dpi = 300,
                filename = paste0(county, "_", "$TAG", ".png"),
                overwrite = TRUE)
}
```

---

## Technical Details

### Colour Scales and Quantile Classification

Both functions use **quantile-based classification** for colour assignment:
- **Zeros** are always light grey (#eeeeee)
- **Missing values** are dark grey (#bdbdbd)
- **Non-zero values** are classified into 5 quantile classes (or fewer if fewer unique values)

For `map_compare_dual_scale()`:
- **Independent scales** (default): Each indicator uses quantiles of its own distribution
- **Synchronized scales**: Both indicators use quantiles of the combined range

This approach is robust to outliers and shows relative spatial variation effectively.

### Export Formats

#### PNG (Raster)
- **Pros:** Universal support, familiar to everyone, editable in most software
- **Cons:** Scales poorly to very large sizes, file size depends on resolution
- **Best for:** Web, presentations, general use
- **Resolution:** 72–150 dpi (web), 200 dpi (presentations), 300+ dpi (print)

#### PDF (Vector)
- **Pros:** Scales infinitely, text remains sharp, smaller file size for maps
- **Cons:** Requires PDF viewer for editing (unless converted)
- **Best for:** Academic papers, archival, printing
- **Resolution:** N/A (vector-based)

#### SVG (Vector)
- **Pros:** Fully editable in design software (Illustrator, Inkscape, etc.)
- **Cons:** Browser support varies, rendering can be slow for complex geometries
- **Best for:** Design workflows, further customization
- **Resolution:** N/A (vector-based)

### Interactive Maps

The interactive `leaflet` maps include:
- **Radio button selection** to switch between indicators
- **Radio buttons show total counts** (or nothing for accessibility scores)
- **Click popups** list all non-zero values for a geography
- **Hover tooltips** show the selected indicator's value
- **Custom legend** updates dynamically when switching indicators

### Static Maps

Static `ggplot2` maps use:
- **Faceting** (default: `layout = "facet"`) for single or multiple indicators
- **Side-by-side layout** (`layout = "side"`) with separate plots (requires `patchwork`)
- **Vertical stacking** (`layout = "vertical"`) with separate plots

---

## Troubleshooting

### Export Returns Empty Files
**Problem:** PNG/PDF file exists but is empty or corrupted
**Solution:** Ensure `ggplot2` is installed: `install.packages("ggplot2")`

### High-Resolution PNG Export is Slow
**Problem:** Exporting with `dpi = 600` takes a long time
**Solution:** Install the `ragg` package for faster raster rendering: `install.packages("ragg")`

### Side-by-Side Maps Fail
**Problem:** `layout = "side"` returns error or only one map
**Solution:** Install `patchwork` or `gridExtra`: `install.packages("patchwork")`

### Synchronized Scales Don't Match Visually
**Problem:** One map appears lighter/darker even with `sync_scales = TRUE`
**Solution:** This can happen if one indicator has extreme outliers. Consider removing outliers before mapping, or use independent scales (`sync_scales = FALSE`)

### Comparison Map Not Showing Both Indicators Interactively
**Problem:** Only one indicator visible when toggling radio buttons
**Solution:** Verify both tags exist in `x` using `place_count_columns(x)`

---

## Dependencies

**Required for `export_map_hq()`:**
- `ggplot2` (already in Suggests)

**Required for `map_compare_dual_scale()` interactive:**
- `leaflet`
- `htmlwidgets`

**Required for `map_compare_dual_scale()` static with `layout = "side"`:**
- `patchwork` (recommended) or `gridExtra` (fallback)

**Optional for performance:**
- `ragg` - Recommended for high-DPI PNG export (faster than default)

Install dependencies as needed:
```r
install.packages("ggplot2")
install.packages("leaflet")
install.packages("htmlwidgets")
install.packages("patchwork")  # or "gridExtra"
install.packages("ragg")       # optional, for performance
```

---

## Contributing

Found a bug or have a feature request? Please open an issue on GitHub.

Suggestions for improvement:
- Support for custom colour ramps beyond ColorBrewer
- Animated transitions in interactive maps
- Multi-indicator static faceting with independent scales per facet
- Animated slider for temporal comparisons
