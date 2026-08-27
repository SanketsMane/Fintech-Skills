# Cards and Surfaces

## Purpose
Use container surfaces deliberately, so grouping means something instead of everything floating in boxes.

## The problem
The single most recognizable trait of generic AI-generated UI is that everything is in a card: every metric, every section, every list, each with a border, a shadow and a 16px radius. It flattens hierarchy, wastes space, and makes a financial product look like a toy.

## When to use a card
- The content is a **discrete, self-contained object** the user acts on (a beneficiary, a payment method, an account).
- The content is **selectable or comparable** side by side (choose a plan, choose an account).
- The content is genuinely **elevated above** the page (a floating summary, a popover).

## When not to use a card
- To group a form section — use a heading and spacing.
- To hold a page's main content — that is the page.
- To wrap a table or a list — use a border and a header row.
- To display a single number — use type hierarchy.
- Inside another card. Nested cards are almost always a design failure.

## Rules

1. **Prefer spacing and headings for grouping.** Reach for a card only when the content is a discrete object.
2. **One elevation level per context.** If everything is raised, nothing is.
3. **Border or shadow, not both.** A 1px border reads cleaner and is more legible in dark mode.
4. **Consistent radius** from the token scale — 8px containers, 6px controls. Never 20px+ on a data surface.
5. **No gradients on cards**, especially behind numbers. Contrast becomes unpredictable. -> `color-system.md`
6. **Consistent internal padding** (16px mobile / 20–24px desktop), and consistent gaps between cards.
7. **A clickable card is a single target** with a visible hover/press state and a real focus ring — not a div with an onClick.
8. **Card headers are optional**; a title plus an action is enough. Do not add a header bar to every card by default.
9. **Avoid card grids of unequal content** that produce ragged heights; either equalize or switch to a list.

## Surface hierarchy
```
background      the page canvas
surface         primary content surface (often the same as background on desktop)
surfaceRaised   modals, sheets, popovers, dropdowns — genuinely floating
surfaceSunken   table headers, code blocks, inset panels
```
Financial data is usually best on a plain surface with borders separating rows — a list of 50 transactions as 50 cards is unscannable.

## Metric tiles
Tiles are the one place a light card works well on a dashboard, because each is a discrete comparable object:
```
┌────────────────────┐ ┌────────────────────┐
│ Pending settlement │ │ Today's collections│
│ ₹1,24,500.00       │ │ ₹42,100.00         │
│ 12 txns · 15 Mar   │ │ ↗ +12% vs last Tue │
└────────────────────┘ └────────────────────┘
```
Keep them flat with a border, equal height, and no more than 4–6 across the dashboard. -> `dashboard.md`

## Common mistakes
- Every section wrapped in a card, so the page is a stack of boxes.
- Card inside card inside card, each adding 16–24px of padding.
- Shadow plus border plus background tint on the same surface.
- 24px radius on a data table container.
- Gradient card behind a balance with white text failing contrast.
- Cards of different heights in a grid, creating a ragged, unfinished look.
- Clickable card with no hover, no focus state and no cursor change.
- A card whose header takes more vertical space than its content.

## Review checklist
- [ ] Cards used only for discrete, self-contained objects
- [ ] Grouping otherwise achieved with spacing and headings
- [ ] One elevation level per context; border or shadow, not both
- [ ] Radius, padding and gaps from the token scale
- [ ] No gradients behind financial values
- [ ] No nested cards
- [ ] Clickable cards have hover, press and focus states
- [ ] Lists used instead of card grids for scannable data
