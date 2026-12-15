---
name: data-visualization
description: Create charts and data displays - choosing chart types, Chart.js/Recharts/ECharts/D3, dashboards, tables, number formatting. Use when showing numbers, stats or trends.
license: MIT
---
# Data visualization

## Pick the chart
- Trend over time -> line (area if volume matters).
- Compare categories -> bar (horizontal when labels are long; sorted).
- Part of a whole -> stacked bar, or donut with <= 5 slices (else bar).
- Distribution -> histogram / box plot. Relationship -> scatter.
- Single KPI -> big number + delta + sparkline.
- Exact lookup -> a table, not a chart.

## Rules
- One message per chart; title states it ("Revenue doubled since March").
- Start bar axes at zero. Label axes with units. Max ~6 colors; highlight what matters, grey the rest.
- Format numbers: thousands separators, units (1.2k, 3.4 MB), consistent decimals, locale-aware (`Intl.NumberFormat`). Dates with `Intl.DateTimeFormat`.
- Tooltips for details, legend only when >1 series (or label lines directly).
- Colorblind-safe palette; don't rely on red/green alone.
- Empty, loading and error states for every chart.

## Libraries
- Quick & good defaults: Chart.js, ECharts, Recharts (React), LayerChart (Svelte).
- Custom/unique: D3 (scales, shapes) + your own SVG.
- Huge datasets: canvas/WebGL based (ECharts, uPlot), downsample before plotting.

## Dashboards
Most important KPIs top-left, filters at top, consistent time range across widgets, auto-refresh interval shown, avoid 20 tiny charts.
