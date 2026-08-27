# Drawers and Side Panels

## Purpose
Show secondary content or detail without losing the user's place in a list — the workhorse pattern of admin and merchant consoles.

## When to use
- **Detail view from a list** where the user will look at several in sequence (transactions, merchants, disputes).
- **Filters** on tablet and desktop. -> `filters.md`
- **Secondary navigation** on tablet.
- **Contextual help or an audit trail** alongside the main content.

## When not to use
- Primary content — that belongs on the page.
- Complex multi-step flows — use a route so back and refresh work.
- On mobile — use a bottom sheet or a full-screen view instead. -> `bottom-sheets.md`

## Rules

1. **Width 400–600px** for detail; 320–400px for filters. Full-height, anchored right (detail) or left (navigation).
2. **The list stays visible and usable behind it** — that is the whole point. Do not dim the background to the point of unusability.
3. **Selecting another list row updates the drawer** without closing and reopening it.
4. **Deep-linkable**: the open drawer is reflected in the URL so the view can be shared and survives a refresh.
5. **`Esc` closes; the close control is always visible** at the top.
6. **Keyboard navigation between records** (up/down or J/K) is a large win for operators reviewing many items.
7. **Sticky header with the record identity**; sticky footer for actions when the content scrolls.
8. **Focus moves into the drawer on open** and returns to the triggering row on close.
9. **Never nest drawers.** If a drawer needs to open something, use a modal or navigate.
10. **Unsaved changes are protected** — confirm before closing.

## Anatomy
```
┌───────── list ─────────┬────────── drawer ──────────┐
│ 14 Mar  Priya  −₹1,250 │ TXN-8842-K            ✕    │
│ 14 Mar  Cash    +₹50   │ ───────────────────────────│
│ 13 Mar  Bank  −₹5,000  │ −₹1,250.00                 │
│ ...                    │ ● Processing               │
│                        │                            │
│                        │ Timeline                   │
│                        │ ✓ Initiated  09:21:04      │
│                        │ ● Processing 09:21:07      │
│                        │                            │
│                        │ Details / breakdown        │
│                        │ ───────────────────────────│
│                        │ [ Refund ]  [ View logs ]  │
└────────────────────────┴────────────────────────────┘
```

## Common mistakes
- Drawer that covers the list entirely, defeating its purpose.
- No URL reflection, so a refresh loses the open record and the view cannot be shared with support.
- Closing and reopening on every row selection, causing a jarring animation each time.
- Drawer opening another drawer.
- Actions in the drawer that navigate away, losing the list context.
- No keyboard navigation in an operator tool where users review hundreds of records.
- Drawer on mobile rendered as a 500px panel on a 360px screen.
- Losing unsaved edits on an accidental Esc.

## Review checklist
- [ ] Appropriate width; list remains visible and usable
- [ ] Row selection updates the drawer in place
- [ ] Open state reflected in the URL and restorable
- [ ] Esc and a visible close control; focus moves in and returns
- [ ] Keyboard navigation between records where operators review many
- [ ] Sticky identity header and action footer
- [ ] No nested drawers
- [ ] Unsaved-change protection
- [ ] Mobile uses a sheet or full screen instead
