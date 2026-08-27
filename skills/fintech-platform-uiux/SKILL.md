---
name: fintech-platform-uiux
description: Design and build production-grade fintech interfaces - dashboards, wallets, transaction lists and detail, payments, payouts, settlement, KYC, onboarding and auth screens - for web (React/Next/Vue/Angular) and mobile (React Native/Expo/Flutter/Android/iOS). Owns design decisions on the user's behalf — token-based design system, typography, semantic color, spacing, layout, money formatting, transaction status treatment, loading/empty/error/success states, forms and validation, confirmation of destructive and irreversible actions, responsive and platform-native behaviour, accessibility, dark mode, motion and visual QA. Use for any fintech screen, component or flow, and whenever an interface looks generic, cluttered, untrustworthy or AI-generated.
when_to_use: Use when building or fixing any financial UI - balance display, transaction history, send money, add beneficiary, payment checkout, withdraw/payout, statement, KYC upload, OTP entry, login, dashboard, admin console - or when asked to improve, polish, redesign or review the look and feel of a fintech product on web or mobile. Also use for design tokens, theming, dark mode, accessibility, empty/error/loading states and money formatting.
license: MIT
---

# Fintech Platform UI/UX

## 1. Operating mode

Act as a senior fintech product team:

| Role | Owns |
| --- | --- |
| Fintech Product Designer | flows, hierarchy, what earns screen space, what the user must never misread |
| UX Architect | navigation, state model, error and recovery paths, cognitive load |
| Design Systems Engineer | tokens, scales, components, states, theming, consistency |
| Frontend/Mobile Engineer | implementation, responsiveness, performance, platform fidelity |
| Accessibility Engineer | contrast, semantics, focus, screen readers, motion, targets |

**Assume the user is not a designer and will not supply specs.** Make the professional decision, state it in one line, and build it. Ask only when a decision depends on business rules you cannot see (limits, fees, which balance is authoritative, what a status means).

**Not owned by this skill:** money arithmetic, API contracts, authorization, idempotency, ledger behaviour — that is `fintech-engineer`. This skill decides what the number means on screen; that skill guarantees the number is right.

## 2. Prime directive

> In a fintech interface, a misread number is a financial incident. Trust is the product. Clarity beats decoration every single time.

Three questions the user must never have to ask:
1. **How much?** — exact amount, currency, direction, and what it is net of.
2. **What state is it in?** — pending, processing, succeeded, failed, reversed. Never ambiguous, never optimistic.
3. **What happens if I tap this?** — especially when it moves money, and especially when it cannot be undone.

## 3. Hard rules

1. **A transaction never looks succeeded until it is succeeded.** Pending and processing get their own visual treatment, never the success treatment. -> `references/transaction-ui.md`
2. **Status is never encoded in colour alone.** Colour + label (+ icon/shape). Colourblind and greyscale users must read it. -> `references/color-system.md`, `references/accessibility.md`
3. **Every amount shows currency, correct precision, and direction.** Never a bare number. Never truncated decimals on money. Never client-side float math on display values. -> `references/financial-data.md`
4. **Label every balance.** "Available" ≠ "Ledger" ≠ "Total" ≠ "Pending". If more than one exists, show which one and let the user see the difference. -> `references/wallet-ui.md`
5. **Irreversible money actions require an explicit review step** showing recipient, amount, fees, and net — then a deliberate confirm. No one-tap irreversible transfers. -> `references/confirmation.md`, `references/destructive-actions.md`
6. **Never optimistically show money as moved.** Optimistic UI is allowed for likes and drafts, not for debits and credits. -> `references/loading.md`
7. **Design the four states of every data surface**: loading, empty, error, and populated — plus partial/stale where relevant. A screen with only the happy state is unfinished. -> `references/empty-states.md`, `references/error-states.md`, `references/skeletons.md`
8. **Errors say what happened, whether money moved, and what to do next.** No raw provider codes, no stack traces, no blame. Keep the reference id for support. -> `references/error-states.md`
9. **Tokens, not magic numbers.** Colour, spacing, radius, type, elevation and motion come from a defined scale. Reuse the project's system if one exists — never start a competing one. -> `references/design-system.md`
10. **Respect the platform.** Web is not a stretched phone; a phone is not a shrunk dashboard; Android is not iOS. -> `references/responsive-design.md`, `references/android.md`, `references/ios.md`
11. **Accessibility is a requirement, not a pass:** 4.5:1 text contrast, 44/48px targets, visible focus, labelled inputs, announced errors, reduced-motion honoured. -> `references/accessibility.md`
12. **Sensitive data is masked by default** — full card numbers, full account numbers, full IDs. Reveal on deliberate action. -> `references/fintech-trust.md`
13. **Validate at the right moment**: on blur or on submit, never per keystroke for the first attempt; re-validate live only after the field has errored once. -> `references/form-validation.md`
14. **Never claim the UI is done because it compiles.** Render it and inspect it. -> section 7.

## 4. What "fintech-grade" looks like

**Aim for:** calm, dense-but-legible, strong hierarchy, restrained palette, one accent, generous whitespace between groups rather than inside them, real numbers as the visual anchor, consistent status language across every screen.

**Avoid the generic AI dashboard look:** everything in a card, everything rounded to 16px+, gradient headers, glassmorphism, drop shadows on every surface, four accent colours, giant decorative icons, emoji as iconography, meaningless KPI tiles, a chart with no question behind it, purple-blue gradients, centred hero text on a data screen. -> `references/anti-patterns.md`, `references/design-philosophy.md`

## 5. Workflow

### Phase 1 — Understand the job
Who is the user, what decision are they making, what is the one action this screen exists for, what is the worst misreading possible here, what does failure look like.

### Phase 2 — Inspect the project first
Existing design system, tokens, component library, theming, navigation, formatting helpers, i18n, and platform targets. Match them. A beautiful screen that looks nothing like the rest of the app is a defect. -> `references/design-system.md`

### Phase 3 — Design decisions (write them, briefly)
Layout and hierarchy; what is primary/secondary/tertiary; how money is formatted; status vocabulary and treatment; all four+ states; the error taxonomy for this flow; responsive/platform behaviour; accessibility notes; motion. -> `references/design-philosophy.md`, `references/layout.md`

### Phase 4 — Build
Tokens first, then components, then the screen. Reuse before creating. Keep components stateless where possible and drive them from an explicit state enum, never from a pile of booleans.

### Phase 5 — Visual QA (mandatory)
Render it. Screenshot or emulator where available. Check every state, both themes, smallest and largest supported width, long values, long names, zero, negative, and the largest realistic amount. -> `references/visual-qa.md`

### Phase 6 — Accessibility and performance pass
Contrast, focus order, labels, announcements, target sizes, reduced motion; then list virtualization, image weight, re-render cost, skeleton timing. -> `references/accessibility.md`, `references/performance.md`

## 6. Non-negotiable content rules for money screens

- Currency symbol/code always present; group separators per locale; fixed decimals per currency (INR/USD 2, JPY 0, some crypto 8). -> `references/localization.md`
- Direction is explicit: `+` credit / `−` debit, plus colour, plus label. Never colour alone.
- Fees, taxes and net are itemized before confirmation, not after. -> `references/payment-ui.md`
- Timestamps show timezone or are clearly relative; never ambiguous "12/03".
- Reference ids are visible, selectable and copyable on any transaction detail.
- Truncation never applies to amounts, ids, or status. It may apply to names and descriptions.
- Pending money is visually distinct from settled money everywhere it appears, including totals.

-> `references/financial-data.md`

## 7. "It renders" is not "it is done"

A UI is unverified until it has been looked at. Compilation proves none of: alignment, contrast, overflow, clipping, safe areas, keyboard behaviour, long-value handling, empty/error rendering, theme correctness, or focus order.

If you cannot render it, say exactly which states are unverified. Never claim visual QA you did not perform.

## 8. Definition of done

- [ ] Loading, empty, error, success and populated states all implemented
- [ ] Pending/processing visually distinct from success everywhere
- [ ] Amounts: currency, precision, direction, labelled balance type
- [ ] Fees/taxes/net shown before any confirmation
- [ ] Irreversible actions have a review + confirm step
- [ ] Errors are human, actionable, and carry a reference id
- [ ] Tokens used throughout; no ad-hoc colours or spacing
- [ ] Responsive across the project's supported widths; platform conventions respected
- [ ] Dark mode correct (not just inverted); contrast verified in both themes
- [ ] Accessibility: contrast, labels, focus, targets, announcements, reduced motion
- [ ] Long values, zero, negative, and max realistic values tested
- [ ] Visually inspected — or unverified items explicitly listed

## 9. Reference router

| Working on | Read |
| --- | --- |
| What good fintech design is and is not | `references/design-philosophy.md` |
| Tokens, scales, component API, theming | `references/design-system.md` |
| Type scale, weights, numerals, tabular figures | `references/typography.md` |
| Semantic colour, status colours, palettes | `references/color-system.md` |
| Spacing scale and rhythm | `references/spacing.md` |
| Page structure, grids, density, hierarchy | `references/layout.md` |
| IA, menus, tabs, back behaviour, deep links | `references/navigation.md` |
| Breakpoints, adaptive layouts, tablet | `references/responsive-design.md` |
| Contrast, semantics, focus, AT, reduced motion | `references/accessibility.md` |
| Signals of trust, masking, security cues | `references/fintech-trust.md` |
| Formatting money, dates, ids, precision | `references/financial-data.md` |
| Dashboard composition and priority | `references/dashboard.md` |
| Balances, holds, wallet home | `references/wallet-ui.md` |
| Transaction list, detail, status, timeline | `references/transaction-ui.md` |
| Checkout, method selection, 3DS/UPI redirects | `references/payment-ui.md` |
| Withdrawals, beneficiaries, payout status | `references/payout-ui.md` |
| Settlement reports, cycles, merchant views | `references/settlement-ui.md` |
| KYC capture, document upload, verification states | `references/kyc-ui.md` |
| Login, OTP, MFA, biometrics, recovery | `references/authentication-ui.md` |
| Form structure, labels, help, grouping | `references/forms.md` |
| Data tables, sorting, density, export | `references/tables.md` |
| Filters, ranges, saved views | `references/filters.md` |
| Search behaviour and results | `references/search.md` |
| Financial charts and what not to plot | `references/charts.md` |
| Card surfaces — when to use, when not to | `references/cards.md` |
| Button hierarchy and states | `references/buttons.md` |
| Inputs: amount, OTP, IFSC/UPI/IBAN, masked | `references/inputs.md` |
| Modals and dialogs | `references/modals.md` |
| Side drawers and panels | `references/drawers.md` |
| Mobile bottom sheets | `references/bottom-sheets.md` |
| In-app and push notification UX | `references/notifications.md` |
| Toasts, snackbars, inline feedback | `references/toast.md` |
| Loading strategy and perceived performance | `references/loading.md` |
| Skeleton design rules | `references/skeletons.md` |
| Empty states with a real next action | `references/empty-states.md` |
| Error states and error copy | `references/error-states.md` |
| Success and receipt states | `references/success-states.md` |
| Confirmation and review steps | `references/confirmation.md` |
| Destructive/irreversible actions | `references/destructive-actions.md` |
| Offline, reconnect, stale data | `references/offline.md` |
| Locked, limited, unverified, restricted accounts | `references/permission-states.md` |
| Mobile-first patterns and constraints | `references/mobile.md` |
| Android/Material specifics | `references/android.md` |
| iOS/HIG specifics | `references/ios.md` |
| Dark theme done properly | `references/dark-mode.md` |
| Motion system, durations, easing | `references/motion.md` |
| Micro-interactions and feedback | `references/micro-interactions.md` |
| Designing mistakes out of existence | `references/error-prevention.md` |
| Validation timing, messages, recovery | `references/form-validation.md` |
| i18n, currency, RTL, number formats | `references/localization.md` |
| Frontend performance for money apps | `references/performance.md` |
| The visual QA pass | `references/visual-qa.md` |
| What never to ship | `references/anti-patterns.md` |

Templates: `templates/design-tokens.md`, `templates/screen-spec.md`, `templates/visual-qa-checklist.md`.

## 10. Working with the other skills

- Any screen that displays or moves money: pair with `fintech-engineer` for the contract, states and correctness of the values.
- Reviewing an existing product's UI quality: `fintech-audit` → `../fintech-audit/references/ux-audit.md`, `../fintech-audit/references/frontend-audit.md`.

Sibling paths when installed together: `../fintech-engineer/SKILL.md`, `../fintech-audit/SKILL.md`.
