# Design System

## Purpose
Define the tokens and component contracts that make every screen in the product look and behave like one product — and stop arbitrary values leaking into the codebase.

## Rule zero
**If the project already has a design system, use it.** Read the theme, the tokens, the component library and two or three existing screens before writing anything. Introducing a second system is a defect, not an improvement.

## Token layers

```
Primitive   ->  Semantic        ->  Component
#0F62FE         color.action.primary   button.primary.background
4px             space.2                card.padding
```

Never use a primitive directly in a component. Semantic tokens are what allow theming, dark mode and rebranding.

```ts
export const tokens = {
  color: {
    // surfaces
    background: 'var(--bg)', surface: 'var(--surface)', surfaceRaised: 'var(--surface-raised)',
    border: 'var(--border)', borderStrong: 'var(--border-strong)',
    // content
    text: 'var(--text)', textMuted: 'var(--text-muted)', textDisabled: 'var(--text-disabled)',
    textInverse: 'var(--text-inverse)',
    // action
    actionPrimary: 'var(--action-primary)', actionPrimaryHover: 'var(--action-primary-hover)',
    actionDestructive: 'var(--action-destructive)',
    // financial status
    success: 'var(--success)', warning: 'var(--warning)', error: 'var(--error)',
    info: 'var(--info)', pending: 'var(--pending)', processing: 'var(--processing)',
    credit: 'var(--credit)', debit: 'var(--debit)',
  },
  space: { 0:'0', 1:'4px', 2:'8px', 3:'12px', 4:'16px', 5:'20px', 6:'24px', 8:'32px', 10:'40px', 12:'48px' },
  radius: { sm:'4px', md:'6px', lg:'8px', xl:'12px', full:'9999px' },
  font: {
    size: { xs:'12px', sm:'13px', base:'15px', md:'17px', lg:'20px', xl:'24px', '2xl':'32px', '3xl':'40px' },
    weight: { regular:400, medium:500, semibold:600, bold:700 },
    lineHeight: { tight:1.2, base:1.45, relaxed:1.6 },
  },
  elevation: { 0:'none', 1:'0 1px 2px rgb(0 0 0 / .06)', 2:'0 4px 12px rgb(0 0 0 / .10)', 3:'0 12px 32px rgb(0 0 0 / .16)' },
  duration: { fast:'120ms', base:'180ms', slow:'260ms' },
  easing: { standard:'cubic-bezier(.2,0,0,1)', decelerate:'cubic-bezier(0,0,0,1)' },
} as const;
```

## Rules

1. **No literal values in components.** No `#3B82F6`, no `margin: 13px`, no `fontSize: 15`. Everything from a token.
2. **Semantic naming.** `color.success`, not `color.green`. The green may become teal; the meaning does not.
3. **One scale per dimension.** Spacing multiples of 4; a fixed type scale; three or four radii; three elevation levels.
4. **Financial status tokens are part of the system**, not per-screen decisions: `pending`, `processing`, `success`, `failed`, `reversed`, `refunded`, `disputed`, `expired`, plus `credit`/`debit`. -> `color-system.md`
5. **Every component defines all its states**: default, hover, active, focus-visible, disabled, loading, error, and (where relevant) selected and read-only.
6. **Components take a status enum, not booleans.** `status="processing"` beats `isLoading && !isDone && !isError`.
7. **Dark mode is a token swap**, not a set of overrides scattered through components. -> `dark-mode.md`
8. **Document the contract** for each component: props, states, when to use it, and when not to.

## Component inventory for a fintech product
Foundations: Text, Heading, Amount, Stack/Box, Divider, Icon.
Controls: Button (primary/secondary/tertiary/destructive), IconButton, Input, AmountInput, Select, Checkbox, Radio, Toggle, DatePicker, SearchField, OTPInput.
Feedback: StatusBadge, Toast, InlineAlert, Banner, ProgressIndicator, Skeleton, EmptyState, ErrorState.
Data: DataTable, TransactionRow, KeyValueList, Card, StatTile, Chart wrappers.
Layout: PageHeader, Section, Modal, Drawer, BottomSheet, Tabs, Stepper.
Financial: BalanceDisplay, AmountBreakdown, TransactionStatus, BeneficiaryCard, PaymentMethodRow, ReceiptView.

`Amount` and `TransactionStatus` are the two components that must exist and must be used everywhere — they are what stop money and status from being formatted inconsistently.

```tsx
<Amount minor={125000n} currency="INR" direction="debit" size="lg" />
// -> −₹1,250.00  with tabular numerals, correct precision, semantic colour + sign
```

## Common mistakes
- Building a second component library alongside the project's existing one.
- Tokens defined but bypassed in half the components.
- Colour tokens named by hue, so dark mode or a rebrand breaks the semantics.
- A spacing scale with 20 values — effectively no scale.
- Components with a `variant` prop that accepts arbitrary strings.
- Money formatted inline with `toFixed(2)` in twelve different files.
- Elevation applied to everything, flattening the hierarchy it was meant to create.
- Dark mode implemented with `filter: invert()` or per-component conditionals.

## Review checklist
- [ ] Existing project system identified and reused
- [ ] All values come from tokens; no literals in components
- [ ] Semantic names, not hue names
- [ ] Financial status tokens defined once and used everywhere
- [ ] Every component covers all its states
- [ ] Status modelled as an enum, not boolean soup
- [ ] `Amount` and `TransactionStatus` components exist and are used
- [ ] Dark mode achieved by token swap
