# Dark Mode

## Purpose
Provide a dark theme that is comfortable, legible and correct for financial data — not an inversion of the light theme.

## Principles
- Dark mode is a **separate palette with the same semantics**, not a filter.
- Contrast requirements do not relax in the dark; several common mistakes make them worse.
- Financial status colours must remain recognizable and distinguishable in both themes.

## Rules

1. **Never invert.** `filter: invert()` destroys images, charts and brand colours, and produces unreadable financial data.
2. **Not pure black.** Use `#0B0D10`–`#16181D` for the base surface. Pure black causes smearing on OLED during scroll and harsh contrast with white text.
3. **Not pure white text.** Use `rgba(255,255,255,0.90)` or `#E6E8EB` for primary text; pure white on near-black causes halation.
4. **Elevation is expressed with lighter surfaces**, not shadows — shadows are invisible on dark backgrounds.
   ```
   surface        #16181D
   surfaceRaised  #1D2026
   surfaceOverlay #23262E
   ```
5. **Desaturate and lighten accent and status colours.** A colour tuned for white backgrounds is usually too saturated and too dark on a dark surface.
   ```
   success  light #067647   dark #4ADE80
   error    light #D92D20   dark #F87171
   warning  light #B54708   dark #FBBF24
   info     light #175CD3   dark #60A5FA
   ```
6. **Re-verify all contrast in the dark theme.** Muted text is the most common failure — a grey that passes on white often fails on dark.
7. **Borders need more contrast in dark mode**, not less; a 1px `#2A2E36` border is often invisible.
8. **Charts get a dark-specific palette**, with gridlines dimmed and series colours re-tuned. -> `charts.md`
9. **Images and logos need dark variants** or a background treatment; a white-background PNG logo is glaring.
10. **Follow the system theme by default**, with a manual override (Light / Dark / System) that persists.
11. **No theme flash** on load — apply the theme before first paint (inline script or a native pre-render).
12. **Skeletons, shadows, overlays and scrims all need dark values.** -> `skeletons.md`

## Implementation
```css
:root {
  --bg: #FFFFFF;  --surface: #FFFFFF;  --surface-raised: #FFFFFF;
  --text: #101828; --text-muted: #667085; --border: #E4E7EC;
  --success: #067647; --error: #D92D20; --warning: #B54708; --info: #175CD3;
  --sk-base: #EDEFF2; --sk-highlight: #F6F7F9;
}
:root:not([data-theme="light"]) { }           /* placeholder to keep specificity predictable */
@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) {
    --bg: #0F1115; --surface: #16181D; --surface-raised: #1D2026;
    --text: #E6E8EB; --text-muted: #9BA1AA; --border: #2A2E36;
    --success: #4ADE80; --error: #F87171; --warning: #FBBF24; --info: #60A5FA;
    --sk-base: #1D2026; --sk-highlight: #262A32;
  }
}
:root[data-theme="dark"] {
  --bg: #0F1115; --surface: #16181D; --surface-raised: #1D2026;
  --text: #E6E8EB; --text-muted: #9BA1AA; --border: #2A2E36;
  --success: #4ADE80; --error: #F87171; --warning: #FBBF24; --info: #60A5FA;
  --sk-base: #1D2026; --sk-highlight: #262A32;
}
```
Every colour is defined on bare `:root` first, then overridden — a colour whose only definition lives inside a media query breaks under an explicit theme choice.

React Native: a theme object per mode via context; `useColorScheme()` for the system value; never hardcode colours in `StyleSheet.create`.

## Financial-specific dark-mode checks
- Amounts and status badges legible at a glance in both themes.
- Credit/debit colours still distinguishable, and still not the only signal. -> `color-system.md`
- Charts readable; gridlines subtle but present.
- Receipts and statements (often white-background documents) handled deliberately — usually keep them light with a light container.
- Card art and bank logos not glaring.
- Screenshots in help content match the active theme, or are theme-neutral.

## Common mistakes
- Inverting the light theme.
- Pure black background with pure white text.
- Muted text failing contrast in dark mode.
- Borders invisible, so tables and inputs lose structure.
- Success green identical to light mode, appearing dull and dark.
- Shadow-based elevation that is invisible.
- Theme flash on page load.
- White logo container glowing on a dark screen.
- Skeletons using light-mode greys, appearing as bright bars.
- Only the system theme supported, with no manual override.

## Review checklist
- [ ] Purpose-built dark palette, not an inversion
- [ ] Near-black surfaces, near-white text
- [ ] Elevation via lighter surfaces
- [ ] Status and accent colours re-tuned and still distinguishable
- [ ] Contrast verified across all text and borders in dark mode
- [ ] Charts, images, logos, skeletons and overlays all theme-aware
- [ ] System default with a persisted manual override
- [ ] No theme flash on load
