---
name: seo-meta
description: Set up SEO and social sharing - meta tags, Open Graph, structured data, sitemaps, robots, semantic HTML for portfolios, landing pages and blogs. Use when a public site needs to be found or shared nicely.
license: MIT
---
# SEO & meta

## Per page
```html
<title>Specific page title - Brand</title>            <!-- <= 60 chars -->
<meta name="description" content="What this page offers, 120-160 chars.">
<link rel="canonical" href="https://site.com/page">
<meta property="og:title" content="..."> <meta property="og:description" content="...">
<meta property="og:image" content="https://site.com/og/page.png">  <!-- 1200x630 -->
<meta property="og:type" content="website"> <meta name="twitter:card" content="summary_large_image">
```
- Unique title/description per page. `lang` on `<html>`. `<meta name="viewport" content="width=device-width, initial-scale=1">`.

## Content & structure
- One `h1` describing the page, logical headings, descriptive link text (not "click here"), alt text on images.
- Server-render or pre-render public content (SPA-only pages index poorly).
- Clean URLs (`/projects/minecraft-titles-mod`), no duplicate pages (canonical), 301 redirects for moved pages.

## Site level
- `sitemap.xml` (auto-generate), `robots.txt` pointing to it, HTTPS, fast pages (see web-performance), mobile-friendly.
- Structured data (JSON-LD): `Person`/`Organization` for portfolios, `SoftwareApplication` for apps, `Article` for posts, `BreadcrumbList`.
- Favicons: SVG + 32px PNG + apple-touch-icon 180px + web manifest.

## Discord / social embeds
Discord reads Open Graph: `og:title`, `og:description`, `og:image`, and `theme-color` meta for the embed color.

## Check
Google Search Console, Rich Results Test, opengraph.xyz preview, Lighthouse SEO.
