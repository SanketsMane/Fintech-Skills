# Design Tokens — starting set

> Use only if the project has no design system. If one exists, read it and match it.
> Reference: `../references/design-system.md`, `../references/color-system.md`

## CSS custom properties

```css
:root {
  /* ---- surfaces ---- */
  --bg: #FFFFFF;
  --surface: #FFFFFF;
  --surface-raised: #FFFFFF;
  --surface-sunken: #F2F4F7;
  --border: #E4E7EC;
  --border-strong: #D0D5DD;

  /* ---- content ---- */
  --text: #101828;
  --text-muted: #667085;
  --text-disabled: #98A2B3;
  --text-inverse: #FFFFFF;

  /* ---- action ---- */
  --action-primary: #1B57D6;
  --action-primary-hover: #164AB8;
  --action-primary-text: #FFFFFF;
  --action-destructive: #D92D20;

  /* ---- financial status: tint bg / strong fg ---- */
  --success-bg: #ECFDF3;  --success: #067647;
  --warning-bg: #FFFAEB;  --warning: #B54708;
  --error-bg:   #FEF3F2;  --error:   #D92D20;
  --info-bg:    #EFF8FF;  --info:    #175CD3;
  --pending:    #B54708;
  --processing: #175CD3;
  --credit:     #067647;
  --debit:      #101828;   /* neutral, NOT red - red means problem */

  /* ---- skeleton ---- */
  --sk-base: #EDEFF2;
  --sk-highlight: #F6F7F9;

  /* ---- spacing (4px base) ---- */
  --space-1: 4px;  --space-2: 8px;  --space-3: 12px; --space-4: 16px;
  --space-5: 20px; --space-6: 24px; --space-8: 32px; --space-10: 40px; --space-12: 48px;

  /* ---- radius ---- */
  --radius-sm: 4px; --radius-md: 6px; --radius-lg: 8px; --radius-xl: 12px; --radius-full: 9999px;

  /* ---- type ---- */
  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
  --font-mono: ui-monospace, SFMono-Regular, "SF Mono", Menlo, Consolas, monospace;
  --fs-xs: 12px; --fs-sm: 13px; --fs-base: 15px; --fs-md: 17px;
  --fs-lg: 20px; --fs-xl: 24px; --fs-2xl: 32px; --fs-3xl: 40px;
  --fw-regular: 400; --fw-medium: 500; --fw-semibold: 600; --fw-bold: 700;
  --lh-tight: 1.2; --lh-base: 1.45; --lh-relaxed: 1.6;

  /* ---- elevation (use sparingly) ---- */
  --elev-0: none;
  --elev-1: 0 1px 2px rgb(16 24 40 / 0.06);
  --elev-2: 0 4px 12px rgb(16 24 40 / 0.10);
  --elev-3: 0 12px 32px rgb(16 24 40 / 0.16);

  /* ---- motion ---- */
  --duration-fast: 120ms; --duration-base: 180ms; --duration-slow: 260ms;
  --easing-standard: cubic-bezier(0.2, 0, 0, 1);
  --easing-decelerate: cubic-bezier(0, 0, 0, 1);
}

@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) {
    --bg: #0F1115; --surface: #16181D; --surface-raised: #1D2026; --surface-sunken: #121419;
    --border: #2A2E36; --border-strong: #3A404A;
    --text: #E6E8EB; --text-muted: #9BA1AA; --text-disabled: #6B7280;
    --action-primary: #6E9BFF; --action-primary-hover: #8AAEFF; --action-primary-text: #0F1115;
    --action-destructive: #F87171;
    --success-bg: #0B2A1B; --success: #4ADE80;
    --warning-bg: #2A1E06; --warning: #FBBF24;
    --error-bg:   #2A1210; --error:   #F87171;
    --info-bg:    #0C1E33; --info:    #60A5FA;
    --pending: #FBBF24; --processing: #60A5FA;
    --credit: #4ADE80; --debit: #E6E8EB;
    --sk-base: #1D2026; --sk-highlight: #262A32;
  }
}
:root[data-theme="dark"] { /* repeat the dark block so an explicit choice wins */ }
```

## TypeScript / React Native

```ts
export const tokens = {
  color: { /* mirror the CSS variables; resolve per theme */ },
  space: { 1: 4, 2: 8, 3: 12, 4: 16, 5: 20, 6: 24, 8: 32, 10: 40, 12: 48 },
  radius: { sm: 4, md: 6, lg: 8, xl: 12, full: 9999 },
  font: {
    size: { xs: 12, sm: 13, base: 15, md: 17, lg: 20, xl: 24, xxl: 32 },
    weight: { regular: '400', medium: '500', semibold: '600', bold: '700' },
  },
  duration: { fast: 120, base: 180, slow: 260 },
} as const;
```

## Money display styles
```css
.amount {
  font-variant-numeric: tabular-nums;
  font-feature-settings: "tnum" 1;
  letter-spacing: 0;
}
.amount--credit { color: var(--credit); }
.amount--debit  { color: var(--debit); }
.reference { font-family: var(--font-mono); font-size: var(--fs-sm); }
```

## Rules for use
- Never write a literal colour, spacing or size in a component.
- Never add a token without a semantic name.
- Verify contrast in both themes before committing a colour change.
- Financial status colours are fixed product-wide; do not vary them per screen.
