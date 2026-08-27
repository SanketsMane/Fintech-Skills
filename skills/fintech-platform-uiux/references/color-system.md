# Color System

## Purpose
Define a semantic palette where every colour means one thing, financial status is unambiguous, and nothing depends on colour alone.

## Principles
- Colour carries meaning in a financial product. Reusing a status colour for decoration destroys that meaning.
- One accent. A product with four accent colours has none.
- **Colour is never the only signal.** Always pair with a label, and often an icon or shape.

## Semantic categories

| Token | Meaning | Typical light value |
| --- | --- | --- |
| `background` | Page canvas | #FFFFFF or #F7F8FA |
| `surface` | Card/panel | #FFFFFF |
| `surfaceRaised` | Elevated layer (modal, sheet, popover) | #FFFFFF + elevation |
| `surfaceSunken` | Inset areas, table headers | #F2F4F7 |
| `border` | Default separators | #E4E7EC |
| `borderStrong` | Input borders, emphasis | #D0D5DD |
| `text` | Primary content | #101828 |
| `textMuted` | Secondary/metadata | #667085 |
| `textDisabled` | Disabled | #98A2B3 |
| `actionPrimary` | The single accent | brand colour |
| `actionDestructive` | Irreversible/danger | #D92D20 |
| `success` | Completed, credited | #067647 |
| `warning` | Attention, action needed | #B54708 |
| `error` | Failed, rejected | #D92D20 |
| `info` | Neutral information | #175CD3 |
| `pending` | Awaiting action/confirmation | #B54708 (amber family) |
| `processing` | In progress with the provider | #175CD3 (blue family) |
| `credit` | Money in | #067647 |
| `debit` | Money out | `text` (neutral) or #B42318 |

## Financial status mapping — fixed, product-wide

| Status | Colour | Icon | Label |
| --- | --- | --- | --- |
| Pending | warning/amber | clock | "Pending" |
| Processing | info/blue | spinner or arrows | "Processing" |
| Succeeded | success/green | check | "Completed" |
| Failed | error/red | x or alert | "Failed" |
| Reversed | neutral/grey | undo arrow | "Reversed" |
| Refunded | info/blue | return arrow | "Refunded" |
| Disputed | warning/amber | flag | "Disputed" |
| Expired | neutral/grey | clock-off | "Expired" |
| On hold | warning/amber | lock | "On hold" |

Define this once, in a `TransactionStatus` component, and never diverge from it.

## Rules

1. **Never use colour alone** to convey status, direction or validity. Colourblind users (~8% of men) and greyscale printouts must still read it correctly.
2. **Debit is not automatically red.** Red means *problem*. A normal outgoing payment is neutral or dark; only failures are red. Overusing red makes the interface feel alarming and hides real errors.
3. **Credit green, debit neutral/dark** is the safest default; if the product uses red for debits, use a muted variant distinct from the error red.
4. **One accent colour** for primary actions. Do not use the accent for status, decoration, headers or charts.
5. **Contrast**: 4.5:1 for body text, 3:1 for large text (≥24px or ≥19px bold) and for meaningful UI boundaries. Verify — do not eyeball. -> `accessibility.md`
6. **Status colours need a background variant** (tinted surface) and a foreground variant (text/icon) that both pass contrast on the surfaces where they appear.
7. **Charts get their own categorical palette**, distinct from status colours, ordered and colourblind-safe. -> `charts.md`
8. **Dark mode is a separate, deliberately chosen palette**, not an inversion. Saturated colours must be desaturated and lightened. -> `dark-mode.md`
9. **Never use pure black (#000) or pure white (#FFF) for text on the opposite pure background** — use near-black/near-white for comfort, especially in dark mode.
10. **Gradients: essentially never.** No gradient headers, no gradient buttons, no gradient cards. They read as consumer-app decoration and reduce legibility of numbers.

## Palette construction
For each semantic colour, define a small ramp so tinted backgrounds and strong foregrounds both exist:
```
success:  50 (#ECFDF3 tint bg) | 500 (#12B76A) | 600 (#067647 text/icon) | 700 (#054F31 hover)
warning:  50 (#FFFAEB)         | 500 (#F79009) | 600 (#B54708)          | 700 (#93370D)
error:    50 (#FEF3F2)         | 500 (#F04438) | 600 (#D92D20)          | 700 (#912018)
info:     50 (#EFF8FF)         | 500 (#2E90FA) | 600 (#175CD3)          | 700 (#194185)
```
Use the 50 for badge/alert backgrounds and the 600 for text and icons on them.

## Common mistakes
- Green for success and green for the primary button — the user cannot tell an action from a state.
- Every debit in red, so the transaction list looks like a list of errors.
- Status colour chosen per screen, so "pending" is amber in one place and grey in another.
- Text at 3:1 contrast because the muted grey looked nice on white.
- Dark mode made by inverting, producing glowing saturated colours and grey-on-grey text.
- Using the brand colour for chart series, making one series look "primary".
- Colour-only indication of positive/negative amounts.
- Gradient hero card with a balance printed on it at 3:1 contrast.

## Review checklist
- [ ] Semantic tokens defined; no raw hex in components
- [ ] Status→colour+icon+label mapping fixed product-wide
- [ ] No status conveyed by colour alone
- [ ] One accent, reserved for primary actions
- [ ] Contrast verified in both themes with a tool
- [ ] Tinted background + strong foreground variants exist for each status
- [ ] Chart palette separate and colourblind-safe
- [ ] Dark palette purpose-built, not inverted
