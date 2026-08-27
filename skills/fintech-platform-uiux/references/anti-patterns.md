# UI/UX Anti-Patterns

## Purpose
A scan list of what not to ship in a financial interface, with the correct approach. Use it during design, implementation and review.

---

## The generic-AI-dashboard look
| Anti-pattern | Instead |
| --- | --- |
| Everything wrapped in a card | Spacing and headings for grouping; cards for discrete objects. -> `cards.md` |
| Gradient headers and gradient cards | Flat surfaces; gradients never behind numbers |
| Glassmorphism / heavy blur | Solid surfaces with a 1px border |
| Shadow on every element | One elevation level per context |
| 16–24px radius on everything | 8px containers, 6px controls |
| Four accent colours | One accent, reserved for primary actions |
| Giant decorative icons | Small functional icons; let the numbers lead |
| Emoji as iconography | A consistent icon set |
| Centred hero text on a data screen | Left-aligned, scannable hierarchy |
| KPI tiles with no context | Label + value + context + comparison. -> `dashboard.md` |
| A chart because the space was empty | A chart that answers a stated question. -> `charts.md` |

## Money display
| Anti-pattern | Instead |
| --- | --- |
| Bare number with no currency | Currency + exact precision always |
| `₹1.2K` on an actionable balance | Full precision; abbreviate only on chart axes |
| Proportional figures in a column | Tabular numerals |
| Truncated amount or reference id | Never truncate money, ids or status |
| Colour-only +/− indication | Sign + colour + label |
| Unlabelled "Balance" | Available / On hold / Pending / Total |
| Total that does not equal the visible lines | Exact components summing to the total |
| Currency inferred from device locale | Currency from the record |

## Transaction and status
| Anti-pattern | Instead |
| --- | --- |
| Green tick on a processing transaction | Distinct pending/processing treatment. -> `transaction-ui.md` |
| Raw backend status (`PSP_CAPTURED`) | User-facing status vocabulary |
| Coloured dot with no label | Colour + icon + text |
| Different status names per screen | One fixed mapping product-wide |
| Optimistic UI on money movement | Real state, server-confirmed |
| "Cancel" on something that cannot be cancelled | Offer only actions the state allows |
| Confetti on submission | Celebration only on terminal success |

## Flows
| Anti-pattern | Instead |
| --- | --- |
| One-screen irreversible transfer | Destination → amount → review. -> `confirmation.md` |
| Fee revealed after commitment | Itemized before the action |
| "Submit" on a payment button | "Pay ₹1,261.80" |
| Double-tap creating two payments | Disable on press + server idempotency |
| Back returning to an armed confirm screen | Replace the history entry |
| Beneficiary shown by nickname only | Bank-verified name displayed |
| Limits revealed as an error after entry | Limits shown before entry |
| Countdown pressure on a transfer | No urgency patterns near money |

## Feedback and errors
| Anti-pattern | Instead |
| --- | --- |
| "Something went wrong" on a money screen | What happened, whether money moved, what to do. -> `error-states.md` |
| Payment result as a disappearing toast | A result screen and a persistent record |
| Provider error code shown to the user | Plain language + a reference id |
| Retry offered on an unknown outcome | Explicit "do not retry" + status tracking |
| Error only as a red border | Border + icon + text, announced to AT |
| Form cleared on error | Input preserved |
| Infinite spinner | Timeout state with a next step |
| Fake progress bar | Indeterminate indicator when duration is unknown |

## States
| Anti-pattern | Instead |
| --- | --- |
| Only the happy state built | Loading, empty, no-results, error, partial, restricted |
| One generic "No data" | First-use vs no-results vs cleared, each with an action |
| Empty state hiding the filters | Keep controls visible; show what excluded the data |
| Skeleton dimensions ≠ real content | Exact match, no layout shift |
| Disabled button with no explanation | Say what is missing or why it is blocked |
| Frozen account with no reason | Reason, timeline, balance safety, support reference |

## Platform
| Anti-pattern | Instead |
| --- | --- |
| Desktop layout shrunk to mobile | Re-layout: stacked rows, sheets, bottom actions |
| Table with horizontal scroll and no frozen column | Explicit mobile strategy. -> `tables.md` |
| Financial columns hidden on mobile with no detail view | Always reachable |
| Web modal as a centred dialog on a phone | Bottom sheet |
| Hover-only actions | Touch equivalents |
| Content under the notch or home indicator | Safe-area handling |
| Keyboard covering the amount field | Keyboard-aware layout |
| Balance visible in the app switcher | Blur/FLAG_SECURE |
| iOS design shipped verbatim on Android | Platform conventions on each |

## Accessibility
| Anti-pattern | Instead |
| --- | --- |
| `outline: none` | Visible focus indicator |
| Placeholder as the only label | Persistent visible label |
| Icon-only button with no name | Accessible label |
| Status by colour alone | Colour + icon + text |
| Muted grey failing contrast | Verified 4.5:1 in both themes |
| Modal without focus trap | Trap and restore focus |
| Error not announced | Live region + `aria-describedby` |
| Motion ignoring reduced-motion | Honour the preference |

## Process
| Anti-pattern | Instead |
| --- | --- |
| "It compiles, the UI is done" | Render it and inspect every state. -> `visual-qa.md` |
| Testing with short tidy data | Long names, large amounts, zero, negative |
| Never opening dark mode | Verify both themes |
| A second design system alongside the project's | Reuse what exists |
| Arbitrary spacing and colours | Tokens only |
| Claiming a visual QA pass not performed | Report exactly what was verified |

---

## How to use this file
Scan the left column against the screen you built. Any match is a defect unless there is a stated, deliberate reason. Everything in **Money display**, **Transaction and status** and **Flows** is a blocker on a screen that moves money.
