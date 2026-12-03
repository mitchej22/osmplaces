# Getting Started with High-Quality Maps and Comparisons

This guide walks you through the two new functions added to osmplaces for creating publication-ready maps and comparing multiple indicators visually.

## What's New?

### 1. `export_map_hq()` - High-Quality Static Map Export

Export your place count maps to professional-grade image files perfect for publications, presentations, and reports.

```r
# Basic usage
export_map_hq(places, format = "png", dpi = 300)
# Creates: osmplaces_grocery.png, osmplaces_pharmacy.png, etc.

# Publication-quality PDF
export_map_hq(places, tag = "pharmacy", filename = "my_map.pdf")

# High-resolution print (600 dpi)
export_map_hq(places, tag = "grocery", format = "png", dpi = 600, width = 10, height = 10)
```

**When to use:**
- Creating figures for academic papers
- Making slides for presentations
- Generating web-ready graphics
- Producing print-ready maps at any resolution

### 2. `map_compare_dual_scale()` - Side-by-Side Indicator Comparison

Compare two indicators on separate colour scales to identify areas of unequal access or different spatial patterns.

```r
# Interactive comparison (best for exploration)
map_compare_dual_scale(places, tags = c("grocery", "pharmacy"))

# Static side-by-side maps (best for presentations)
map_compare_dual_scale(places, tags = c("grocery", "pharmacy"), 
                       interactive = FALSE, layout = "side")

# Synchronized scales for direct numerical comparison
map_compare_dual_scale(places, tags = c("grocery", "pharmacy"), 
                       sync_scales = TRUE)
```

**When to use:**
- Comparing complementary place types (e.g., grocery vs. convenience stores)
- Identifying health disparities (pharmacy access vs. healthcare access)
- Presenting trade-offs in public health interventions
- Analyzing spatial patterns of multiple indicators simultaneously

---

## Common Tasks

### Task 1: Create a Figure for Your Paper

```r
library(osmplaces)

# Get data
places <- get_places(
  state = "MA", county = "Suffolk",
  year = 2019,
  tags = c("pharmacy", "healthcare"),
  geography = "tract",
  geometry = TRUE
)

# Export as publication PDF (7" × 6" is standard column width)
export_map_hq(places, tag = "pharmacy",
              filename = "figure1_pharmacies.pdf",
              width = 7, height = 6)

export_map_hq(places, tag = "healthcare",
              filename = "figure2_healthcare.pdf",
              width = 7, height = 6)
```

### Task 2: Make Presentation Slides

```r
# Export multiple maps for slides at screen resolution
indicators <- c("grocery", "pharmacy", "bank", "library")

for (tag in indicators) {
  export_map_hq(places, tag = tag,
                filename = paste0("slide_", tag, ".png"),
                width = 10, height = 8, dpi = 200)  # 200 dpi for slides
}

# Interactive comparison for live demonstration
map_compare_dual_scale(places, tags = c("grocery", "pharmacy"),
                       basemap = "none")  # No tiles for reliability
```

### Task 3: Analyze Accessibility Disparities

```r
# Calculate accessibility
access <- calc_access(
  places,
  population = acs_population,
  catchment = 1  # 1-mile radius
)

# Compare with synchronized scales to see which areas are more underserved
map_compare_dual_scale(
  access,
  tags = c("access_grocery", "access_pharmacy"),
  names = c("Grocery Accessibility", "Pharmacy Accessibility"),
  sync_scales = TRUE
)
```

### Task 4: Create Web-Ready Graphics

```r
# Export multiple indicators as web-resolution PNG
export_map_hq(places, format = "png", dpi = 150,
              width = 12, height = 10,
              palette = "YlOrRd")

# Interactive comparison for website or dashboard
map_compare_dual_scale(places, tags = c("grocery", "pharmacy"),
                       basemap = "osm")  # OpenStreetMap tiles
```

### Task 5: Batch Process Multiple Areas

```r
# Process all counties in a state
counties <- c("Cuyahoga", "Franklin", "Hamilton", "Summit")

for (county in counties) {
  places <- get_places(state = "OH", county = county, year = 2019,
                       tags = c("grocery", "pharmacy"),
                       geography = "tract", geometry = TRUE)
  
  # Export all indicators
  export_map_hq(places, format = "png", dpi = 300,
                width = 10, height = 8,
                overwrite = TRUE)
}
```

---

## Function Quick Reference

### `export_map_hq()`

| Parameter | Purpose | Example |
|-----------|---------|---------|
| `x` | Your sf object from get_places() | `places` |
| `tag` | Which columns to export | `"pharmacy"` or `c("pharmacy", "bank")` |
| `filename` | Where to save | `"map.pdf"` |
| `format` | File type | `"png"`, `"pdf"`, or `"svg"` |
| `width`, `height` | Dimensions in inches | `width = 7, height = 6` |
| `dpi` | Resolution (PNG only) | `300` (publication) or `600` (print) |
| `palette` | Colour scheme | `"YlOrRd"`, `"Blues"`, `"Greens"`, etc. |
| `overwrite` | Skip confirmation | `TRUE` or `FALSE` |

**Common DPI settings:**
- 72–100 dpi: Screen viewing, emails
- 150–200 dpi: Web, presentations
- 300 dpi: Publication standard, good printing
- 600 dpi: High-quality professional printing

**Common palettes:**
- Sequential: `"YlOrRd"`, `"Blues"`, `"Greens"`, `"Purples"`
- Diverging: `"RdYlGn"`, `"RdYlBu"`, `"BrBG"`
- Colourblind-friendly: `"BuGn"`, `"PuBu"`, `"YlGnBu"`

### `map_compare_dual_scale()`

| Parameter | Purpose | Example |
|-----------|---------|---------|
| `x` | Your sf object | `places` or `access` |
| `tags` | Exactly 2 columns to compare | `c("grocery", "pharmacy")` |
| `names` | Display names for the indicators | `c("Grocery Stores", "Pharmacies")` |
| `palettes` | Colours for each indicator | `"YlOrRd"` or `c("Blues", "Reds")` |
| `interactive` | Leaflet (TRUE) or ggplot2 (FALSE) | `TRUE` or `FALSE` |
| `basemap` | Background tiles | `"esri"`, `"osm"`, or `"none"` |
| `sync_scales` | Use same scale for both | `TRUE` or `FALSE` |
| `layout` | Arrangement (static only) | `"side"`, `"vertical"`, or `"facet"` |

---

## Tips for Better Visualizations

### Choosing Palettes

- **For printing**: Choose grayscale-compatible palettes like `"Blues"` or `"Greys"`
- **For web**: Use vibrant palettes like `"YlOrRd"` with sufficient contrast
- **For colourblind viewers**: Use `"BuGn"`, `"PuBu"`, or `"YlGnBu"`
- **For publications**: Check journal guidelines; most prefer `"YlOrRd"` or `"RdYlBu"`

### Dimension Recommendations

- **Single map on slide**: 10" × 8"
- **Side-by-side comparison**: 14" × 7"
- **Paper figure**: 7" × 6" (standard column width)
- **Social media**: 10" × 10" (square format)
- **Poster**: 20" × 16" or larger

### Exporting for Different Media

```r
# Web (screen-based)
export_map_hq(places, format = "png", dpi = 150, width = 10, height = 8)

# PowerPoint slide
export_map_hq(places, format = "png", dpi = 200, width = 10, height = 8)

# Academic paper
export_map_hq(places, filename = "figure.pdf", width = 7, height = 6)

# Color poster for conferences
export_map_hq(places, format = "png", dpi = 300, width = 20, height = 16,
              palette = "RdYlGn")

# Professional printing
export_map_hq(places, format = "pdf", width = 10, height = 10)
# Or high-res PNG
export_map_hq(places, format = "png", dpi = 600, width = 10, height = 8)
```

---

## Troubleshooting

### "Package 'ggplot2' is required"
You need ggplot2 installed:
```r
install.packages("ggplot2")
```

### Export creates empty files
Make sure you have write permissions in the directory and ggplot2 is installed.

### High-resolution PNG export is very slow
Install ragg for faster rendering:
```r
install.packages("ragg")
```

### Side-by-side static maps not working
Install patchwork (recommended) or gridExtra:
```r
install.packages("patchwork")
# or
install.packages("gridExtra")
```

### "Only leaflet and htmlwidgets are required for interactive maps"
Install these packages:
```r
install.packages(c("leaflet", "htmlwidgets"))
```

---

## Real-World Examples

### Example 1: Food Access Analysis

```r
library(osmplaces)

# Get grocery and convenience stores
food <- get_places(
  state = "CA", county = "Los Angeles",
  tags = c("grocery", "convenience_store"),
  geography = "block_group",
  geometry = TRUE
)

# Export for paper
export_map_hq(food, tag = "grocery", filename = "figure1.pdf")
export_map_hq(food, tag = "convenience_store", filename = "figure2.pdf")

# Interactive comparison to identify food deserts
map_compare_dual_scale(
  food,
  tags = c("grocery", "convenience_store"),
  names = c("Full-Service Groceries", "Convenience Stores"),
  palettes = c("Greens", "Oranges")
)
```

### Example 2: Health Service Disparities

```r
# Get pharmacy and healthcare facilities
health <- get_places(
  state = "TX", county = "Harris",
  tags = c("pharmacy", "healthcare"),
  geography = "tract",
  geometry = TRUE
)

# Calculate accessibility with population data
access <- calc_access(
  health,
  population = acs_population,
  catchment = 2  # 2 miles
)

# High-resolution maps for publication
export_map_hq(access, tag = "access_pharmacy",
              filename = "appendix_pharmacy_access.pdf",
              width = 7, height = 6, dpi = 300)

# Interactive exploration for presentation
map_compare_dual_scale(
  access,
  tags = c("access_pharmacy", "access_healthcare"),
  names = c("Pharmacy Access", "Healthcare Access"),
  sync_scales = TRUE
)
```

### Example 3: Presentation Workflow

```r
# Create maps for a research presentation
places <- get_places(
  bbox = c(-87.7, 41.8, -87.6, 41.9),  # Chicago area
  tags = c("grocery", "pharmacy", "bank", "park"),
  geography = "block_group",
  geometry = TRUE
)

# Export for slides
for (tag in c("grocery", "pharmacy", "bank", "park")) {
  export_map_hq(
    places, tag = tag,
    filename = paste0(tag, "_slide.png"),
    width = 10, height = 8, dpi = 150
  )
}

# Create interactive comparison for live demo
interactive_map <- map_compare_dual_scale(
  places,
  tags = c("grocery", "pharmacy"),
  names = c("Grocery Stores", "Pharmacies"),
  basemap = "none"  # Avoid tile loading issues
)

# Save as HTML for presentation
htmlwidgets::saveWidget(interactive_map, "comparison.html")
```

---

## Next Steps

1. **Install optional packages** for best results:
   ```r
   install.packages(c("ragg", "patchwork"))
   ```

2. **Try the quick examples** above with your own data

3. **Read NEW_FEATURES.md** for detailed documentation and advanced options

4. **Explore the vignette**:
   ```r
   browseVignettes("osmplaces")
   ```

5. **Check out troubleshooting** section if you run into issues

---

## Support & Resources

- **Function documentation**: `?export_map_hq`, `?map_compare_dual_scale`
- **Detailed guide**: See [NEW_FEATURES.md](NEW_FEATURES.md)
- **Code examples**: See [vignettes/high-quality-maps.md](vignettes/high-quality-maps.md)
- **Package**: <https://github.com/mitchej22/osmplaces>

Happy mapping! 🗺️
