---
name: dashboard-ui
description: Design admin panels and dashboards - navigation, data tables, filters, stats cards, settings pages, CRUD screens. Use for control panels, hosting panels, admin tools, analytics apps.
license: MIT
---
# Dashboards & admin UIs

## Layout
- Sidebar navigation (collapsible) with icons + labels, grouped by domain; top bar with search, user menu, environment/status indicator.
- Page header: title, short description, primary action on the right ("New server").
- Content width: full for tables, ~800 px max for forms/settings.

## Data tables
- Columns: most important first, right-align numbers, consistent date formats, status as colored badges with text.
- Sort, filter, search, pagination (or virtual scroll) - keep them in the URL query so views are shareable.
- Row actions in a "..." menu; bulk actions appear when rows are selected.
- Empty state with a CTA, loading skeleton rows, error state with retry.

## Stats
Cards with label, big value, delta vs previous period (arrow + color + %), optional sparkline. 3-4 per row max.

## CRUD
- Create/edit in a drawer or dedicated page (not tiny modals for big forms).
- Optimistic updates for quick toggles; toasts for results; undo for deletes (or confirm with the name).
- Show who/when (created/updated) on detail pages.

## Real-time panels (servers, containers, consoles)
- Live status dots with text, auto-refresh indicator, log/console views in monospace with auto-scroll + "pause on scroll up", copy button, ANSI colors.
- Dangerous actions (stop, delete, wipe) in red, separated, with confirmation.

## Settings
Group into sections with clear headings, save per section (or autosave with indicator), explain each setting in one line.
