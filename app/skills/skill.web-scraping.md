---
name: web-scraping
description: Collect data from websites and APIs - HTTP requests, HTML parsing, Playwright for dynamic pages, pagination, rate limits, respecting terms. Use for scrapers, data collection, monitoring pages, job/news aggregation.
license: MIT
---
# Web scraping & data collection

## Order of preference
1. An official **API** or RSS/JSON feed (check the network tab: many sites load JSON you can call directly).
2. Static HTML: `httpx`/`requests` + `selectolax`/BeautifulSoup (Python), `fetch` + `cheerio` (Node).
3. JS-rendered pages: **Playwright** (headless browser) - slower, use only when needed.

## Be a good citizen (and stay legal)
- Respect `robots.txt`, the site's terms, and rate limits; identify with a real User-Agent; cache responses; scrape only what you need.
- Delay between requests (1-3 s), concurrency limits, exponential backoff on 429/5xx.
- Don't bypass logins/paywalls/captchas you aren't allowed through; don't collect personal data you have no right to.

## Robustness
- Selectors: prefer stable attributes (`data-*`, ids, semantic structure) over long CSS paths; fail loudly when a selector finds nothing (site changed).
- Pagination: follow "next" links or API cursors until done; dedupe by id/URL.
- Store raw responses (or at least source URL + fetch time) so you can re-parse without re-fetching.
- Normalize data (trim, parse dates to UTC, numbers) and validate with a schema.
- Schedule with cron/queue (see background-jobs); alert when results drop to zero.

## Playwright tips
`page.wait_for_selector` instead of sleeps, block images/fonts for speed, reuse a browser context, save auth state for your own accounts.
