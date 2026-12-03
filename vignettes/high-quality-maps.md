# High-Quality Maps and Comparisons

The osmplaces package provides two new functions for creating publication-quality maps and comparing multiple indicators visually:

## `export_map_hq()` - High-Quality Static Maps

Export choropleth maps to high-resolution image files for presentations, publications, and reports.

### Basic Usage

```r
library(osmplaces)

# Get place data with geometry
res <- get_places(
  state = "OH", county = "Cuyahoga", year = 2019,
  tags = c("grocery", "pharmacy"), geography = "tract", geometry = TRUE
)

# Export all tags as PNG at publication quality (300 dpi)
export_map_hq(res, format = "png", dpi = 300, width = 12, height = 10)
# Saves: osmplaces_grocery.png, osmplaces_pharmacy.png
```

### Export Formats

Supported formats include PNG (raster), PDF (vector), and SVG (vector):

```r
# PNG at high resolution (600 dpi for printing)
export_map_hq(res, tag = "pharmacy", format = "png", dpi = 600, 
              filename = "pharmacy_map.png")

# PDF vector format (scales without quality loss)
export_map_hq(res, tag = "grocery", filename = "grocery.pdf")

# SVG for vector editing in design software
export_map_hq(res, tag = "pharmacy", filename = "pharmacy.svg")
```

### Customization

Fine-tune appearance with custom dimensions and colour palettes:

```r
# Custom dimensions and palette
export_map_hq(res, tag = "grocery", 
              filename = "grocery_custom.png",
              width = 14, height = 10, dpi = 300,
              palette = "RdYlGn")  # Red-Yellow-Green

# Batch export all tags with specific settings
export_map_hq(res, format = "png", dpi = 300, 
              width = 10, height = 8, palette = "Blues")
```

### Parameters

| Parameter | Description |
|-----------|-------------|
| `x` | sf object from `get_places(..., geometry = TRUE)` |
| `tag` | Column(s) to export (NULL = all tags) |
| `filename` | Output file path; extension determines format |
| `format` | "png", "pdf", or "svg" |
| `width` | Image width in inches (default: 10) |
| `height` | Image height in inches (default: 8) |
| `dpi` | Resolution for PNG (default: 300, publication quality) |
| `palette` | ColorBrewer palette name (default: "YlOrRd") |
| `overwrite` | Whether to overwrite existing files (default: FALSE) |

---

## `map_compare_dual_scale()` - Bi-Scale Comparison Maps

Create side-by-side maps with separate colour scales for each indicator, allowing direct visual comparison of patterns that might be obscured by a single shared scale.

### Basic Usage

```r
# Side-by-side interactive comparison
map_compare_dual_scale(
  res, 
  tags = c("grocery", "pharmacy"),
  names = c("Grocery Stores", "Pharmacies")
)
```

### Interactive Maps with Synced Scales

By default, each indicator uses its own quantile-based scale. Toggle between indicators with radio buttons; each has its own legend:

```r
# Independent scales (default) - best for seeing relative patterns
map_compare_dual_scale(res, tags = c("grocery", "pharmacy"))

# Synchronized scales - for direct numerical comparison
map_compare_dual_scale(res, tags = c("grocery", "pharmacy"), 
                       sync_scales = TRUE)
```

### Comparing Accessibility Scores

Compare computed accessibility metrics side-by-side:

```r
# Calculate accessibility scores
access <- calc_access(res, population = pop, catchment = 1)

# Compare grocery vs. pharmacy accessibility
map_compare_dual_scale(
  access,
  tags = c("access_grocery", "access_pharmacy"),
  names = c("Grocery Accessibility", "Pharmacy Accessibility"),
  sync_scales = FALSE  # Independent scales show relative variation
)
```

### Static Maps

Export comparisons as static images for presentations:

```r
# Side-by-side static maps (requires patchwork or gridExtra)
p <- map_compare_dual_scale(
  res, 
  tags = c("grocery", "pharmacy"),
  names = c("Grocery Stores", "Pharmacies"),
  interactive = FALSE, 
  layout = "side"
)
ggplot2::ggsave("comparison.png", p, width = 14, height = 7, dpi = 300)

# Vertically stacked
map_compare_dual_scale(res, tags = c("grocery", "pharmacy"),
                       interactive = FALSE, layout = "vertical")

# Faceted (uses ggplot2 faceting)
map_compare_dual_scale(res, tags = c("grocery", "pharmacy"),
                       interactive = FALSE, layout = "facet")
```

### Custom Palettes

Use different colour schemes for each indicator:

```r
map_compare_dual_scale(
  res,
  tags = c("grocery", "pharmacy"),
  names = c("Grocery Stores", "Pharmacies"),
  palettes = c("Blues", "Reds")  # Different colors for each
)

# Or same palette for both
map_compare_dual_scale(res, tags = c("grocery", "pharmacy"),
                       palettes = "YlOrRd")
```

### Parameters

| Parameter | Description |
|-----------|-------------|
| `x` | sf object from `get_places(..., geometry = TRUE)` or `calc_access()` |
| `tags` | Character vector of exactly 2 column names to compare |
| `names` | Display names for the indicators (default: column names with underscores as spaces) |
| `palettes` | 1 or 2 ColorBrewer palette names |
| `interactive` | TRUE for leaflet, FALSE for static ggplot2 (default: TRUE) |
| `basemap` | Background tiles: "esri" (default), "osm", "none", or custom tile URL |
| `sync_scales` | Use same colour scale for both indicators (default: FALSE) |
| `layout` | For static maps: "side" (default), "vertical", or "facet" |
| `width` | Static map width in inches |
| `height` | Static map height in inches |

---

## Use Cases

### 1. Identify Food Access Gaps

Compare grocery stores to convenience stores to understand food access equity:

```r
places <- get_places(
  state = "CA", county = "Los Angeles",
  tags = c("grocery", "convenience_store"),
  geography = "block_group", geometry = TRUE
)

map_compare_dual_scale(
  places,
  tags = c("grocery", "convenience_store"),
  names = c("Grocery Stores", "Convenience Stores"),
  palettes = c("Greens", "Oranges")
)
```

### 2. Compare Health Services

Side-by-side view of pharmacy and healthcare facility distribution:

```r
access <- calc_access(
  get_places(state = "TX", county = "Harris",
             tags = c("pharmacy", "healthcare"),
             geography = "tract", geometry = TRUE),
  population = acs_pop, catchment = 2
)

map_compare_dual_scale(
  access,
  tags = c("access_pharmacy", "access_healthcare"),
  names = c("Pharmacy Access", "Healthcare Access"),
  sync_scales = FALSE
)
```

### 3. Publish High-Resolution Maps

Create publication-ready figures for papers and reports:

```r
res <- get_places(
  bbox = c(-87.7, 41.8, -87.6, 41.9),  # Chicago area
  tags = c("grocery", "pharmacy"),
  geography = "block_group", geometry = TRUE
)

# High-resolution PDF for papers
export_map_hq(res, tag = "grocery", 
              filename = "figure1_grocery.pdf",
              width = 7, height = 6)

export_map_hq(res, tag = "pharmacy",
              filename = "figure2_pharmacy.pdf",
              width = 7, height = 6)

# Web-resolution PNG
export_map_hq(res, format = "png", dpi = 150,
              width = 10, height = 8)
```

### 4. Create Presentation Slides

Export multiple indicators with consistent formatting:

```r
indicators <- c("grocery", "pharmacy", "bank", "library")

for (tag in indicators) {
  export_map_hq(
    res, 
    tag = tag,
    filename = paste0("slide_", tag, ".png"),
    width = 10, height = 8, dpi = 200,
    palette = "YlOrRd", overwrite = TRUE
  )
}
```

---

## Tips for Better Visualizations

### Colour Palettes

Choose palettes that are:
- **Colourblind-friendly**: "BuGn", "BuPu", "PuBu", "YlGnBu" (from ColorBrewer)
- **Print-friendly**: "Blues", "Greys", "Oranges", "Reds"
- **High contrast**: "RdYlGn", "RdYlBu", "BrBG"

```r
# Colourblind-friendly comparison
map_compare_dual_scale(res, tags = c("grocery", "pharmacy"),
                       palettes = c("BuGn", "PuBu"))
```

### Resolution Settings

- **Screen/web**: 72–150 dpi, PNG format
- **Presentations**: 150–200 dpi, PNG format
- **Print/publication**: 300+ dpi, PDF or PNG
- **High-quality print**: 600 dpi, PDF preferred (vector)

### Map Size Considerations

For typical use cases:
- **Single map on slide**: 10" × 8"
- **Side-by-side**: 14" × 7"
- **Paper figures**: 7" × 6" (publication column width)
- **Social media**: 10" × 10" (square)

---

## Installation Requirements

The new functions depend on:
- **Core**: `ggplot2` (already in Suggests)
- **For export_map_hq()**: `ggplot2`
- **For map_compare_dual_scale()**: `ggplot2`, `leaflet`, `htmlwidgets` (interactive) or `patchwork`/`gridExtra` (static side-by-side)

Install optional packages as needed:

```r
# For high-quality PNG export
install.packages("ragg")  # Recommended for dpi > 150

# For side-by-side static comparisons
install.packages("patchwork")  # Recommended for layout
# or
install.packages("gridExtra")  # Alternative for layout
```
