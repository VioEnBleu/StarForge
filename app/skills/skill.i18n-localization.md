---
name: i18n-localization
description: Add translations and localization - i18n libraries, message keys, plurals, dates/numbers/currencies, RTL, French/English apps, Roblox/Minecraft localization. Use when an app or game needs several languages.
license: MIT
---
# Internationalization (i18n)

## Setup
- All user-visible strings in message files (`en.json`, `fr.json`) from the start; code uses keys: `t("shop.buy_button")`.
- Libraries: i18next/react-i18next, Paraglide (Svelte/JS, type-safe), FormatJS; Python: Babel/gettext; Minecraft: `lang/en_us.json` + translation keys (`Component.translatable`); Roblox: LocalizationTable + `LocalizationService`/auto-translation, or a string table module.

## Messages
- Whole sentences with placeholders, never concatenated fragments: `"{player} found {count} coins"`.
- Plurals with ICU/library plural rules (`{count, plural, one {# coin} other {# coins}}`) - French treats 0 as singular, English doesn't.
- Gender/context variations as separate keys when needed.
- Keys by feature (`settings.audio.volume`), English as source and fallback.

## Formatting
`Intl.NumberFormat`, `Intl.DateTimeFormat`, `Intl.RelativeTimeFormat` (or equivalents) with the user's locale: `1 234,56 €` in French vs `€1,234.56` in English. Store dates in UTC, display in the user's time zone.

## UI
- Text expands (French/German ~20-35% longer): flexible layouts, no fixed-width buttons.
- RTL languages: logical CSS properties (`margin-inline-start`), `dir="rtl"`.
- Language switcher with language names in their own language ("Français").

## Workflow
Extract missing keys automatically (lint for hardcoded strings), keep files sorted, review translations in context.
