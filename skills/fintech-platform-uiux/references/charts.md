# Charts

## Purpose
Show financial trends that change a decision — and nothing else.

## Principles
- A chart earns its place by answering a question someone actually asks. If nobody acts on it, remove it.
- The number matters more than the shape. State it in text as well.
- Precision is not optional just because it is a visualization: axes, units and currency must be exact.

## Rules

1. **One question per chart**, stated as the title: "Collections over the last 14 days", not "Analytics".
2. **State the headline figure in text** above or beside the chart. Many users read only that.
3. **Always label the currency and the unit.** An axis reading "120" in a money chart is meaningless.
4. **Y-axis starts at zero for bar charts.** Truncated axes exaggerate change and are misleading in a financial context.
5. **Distinguish pending from settled** in any value chart — either as a separate series or excluded with a note.
6. **Use a categorical palette distinct from status colours**, colourblind-safe and consistently ordered. Never use the success/error colours for arbitrary series. -> `color-system.md`
7. **Never rely on colour alone** for series identification: direct labels, patterns, or a legend adjacent to the data.
8. **Show the time range and granularity** explicitly, with the timezone where cutoffs matter.
9. **Tooltips on hover/tap show exact values** with currency and date — the chart shape is the summary, the tooltip is the truth.
10. **Empty, loading and insufficient-data states** are designed. "Not enough data yet — come back after a few transactions" beats a flat line at zero.
11. **Accessible alternative**: provide the underlying numbers as a table or a text summary for screen readers.
12. **Mobile simplification**: fewer points, fewer series, larger touch targets — not a shrunken desktop chart.

## Chart choice

| Question | Chart |
| --- | --- |
| How did volume change over time? | Line (continuous) or bar (discrete periods) |
| How do periods compare? | Bar |
| What is the composition? | Stacked bar; pie only for ≤4 parts and only when parts-of-whole is the actual question |
| What is the distribution? | Histogram |
| Where does the money flow? | Sankey (rarely; only for genuine flow analysis) |
| Is this metric healthy right now? | A number with a comparison — not a chart |
| Success rate over time | Line with a reference band for the target |

Avoid: 3D anything, donut charts with a meaningless centre number, dual y-axes (almost always misleading), area charts stacked so deeply the top series is unreadable, and gauges.

## Financial specifics
- Money axes formatted with the currency and abbreviated sensibly (`₹1.2L`, `$1.2M`) — abbreviation is acceptable on an **axis**, never on an actionable amount. -> `financial-data.md`
- Negative values (refunds, chargebacks) shown below the axis or as a distinct series, never silently netted.
- Comparison periods overlaid or shown as a delta, with the comparison basis stated.
- Annotations for known events (a rate change, an outage) prevent misreading a dip.

## Common mistakes
- A chart with no title, no units and no currency.
- Truncated y-axis making a 2% change look like a collapse.
- Pie chart with eleven slices.
- Series coloured green and red, implying good/bad where none is meant.
- Pending amounts included in a "revenue" line, then dropping when they fail.
- Chart with no empty state, rendering a blank box for new users.
- Tooltip values rounded differently from the table below.
- Heavy charting library loaded on a mobile dashboard, adding seconds to first paint. -> `performance.md`
- No accessible alternative to the visual.

## Review checklist
- [ ] Each chart answers one stated question
- [ ] Headline number present in text
- [ ] Currency, units, range, granularity and timezone labelled
- [ ] Zero-based axis for bars; no misleading truncation
- [ ] Pending vs settled distinguished
- [ ] Palette distinct from status colours, colourblind-safe, not colour-only
- [ ] Exact values available on hover/tap
- [ ] Loading, empty and insufficient-data states designed
- [ ] Accessible text/table alternative provided
- [ ] Mobile version simplified, not shrunk
