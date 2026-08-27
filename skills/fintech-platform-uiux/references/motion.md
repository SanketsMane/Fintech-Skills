# Motion

## Purpose
Use animation to explain state changes and spatial relationships — never to decorate, and never to delay a money action.

## Principles
- Motion should answer "where did that come from / go to", not "look at this".
- In a financial product, the fastest perceived interface is the most trustworthy one.
- Every animation is a delay. Justify it.

## The system
```
duration.fast    120ms   micro-feedback: press, toggle, focus
duration.base    180ms   most transitions: fade, small movement
duration.slow    260ms   larger movement: sheets, page transitions
duration.slower  340ms   full-screen transitions (rare)

easing.standard    cubic-bezier(0.2, 0, 0, 1)     most transitions
easing.decelerate  cubic-bezier(0, 0, 0, 1)       entering elements
easing.accelerate  cubic-bezier(0.3, 0, 1, 1)     exiting elements
easing.emphasized  cubic-bezier(0.2, 0, 0, 1)     hero moments only
```
Never `linear` for UI motion (it reads mechanical) and never a bouncy spring on financial confirmations.

## Rules

1. **Nothing over 300ms** except deliberate full-screen transitions.
2. **Never delay a money action for an animation.** Fire the request immediately; animate in parallel.
3. **Respect `prefers-reduced-motion`**: replace movement with a fade, or nothing at all. -> `accessibility.md`
4. **Animate transform and opacity only.** Animating layout properties (`width`, `height`, `top`) causes jank.
5. **Motion is directional and consistent**: a sheet rises from the bottom and returns there; a drawer slides from its edge; a detail view expands from the row that opened it.
6. **State changes are animated, not just appearances**: a status badge changing from Processing to Completed should transition, so the user notices.
7. **No animation on data updates in a list** that would cause rows to jump while the user is reading or tapping.
8. **Loading animations must be honest** — a progress bar that advances to 90% and stops is a lie. Use indeterminate indicators when the duration is unknown. -> `loading.md`
9. **Success animation only on terminal success**, and kept brief. -> `success-states.md`
10. **60fps or do not ship it.** Test on a low-end device.

## Where motion earns its place in fintech
| Moment | Motion |
| --- | --- |
| Sheet/drawer open | Slide from the edge, 260ms decelerate |
| Modal open | Fade + 2% scale up, 180ms |
| Row → detail | Shared-element or a quick crossfade |
| Status change | Colour and label crossfade, 180ms |
| Balance update after a transaction | Brief count or highlight — never a long counting animation on a large number |
| Success confirmation | Checkmark draw, ~400ms total, once |
| Error appearing | Fade in; a very small shake is acceptable, once, and not on every keystroke |
| Skeleton | Slow shimmer, 1.6s cycle |
| Pull to refresh | Follows the finger, then a standard spinner |

## Where motion does not belong
- Page loads (users want content, not a reveal).
- Every card entering with a stagger.
- Parallax on a financial dashboard.
- Number counting on a balance the user needs to read immediately.
- Confetti — and never before terminal success.
- Auto-playing loops anywhere near data.

## Implementation
```css
.sheet { transform: translateY(100%); transition: transform var(--duration-slow) var(--easing-decelerate); }
.sheet[data-open="true"] { transform: translateY(0); }

@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after {
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important;
  }
}
```
React Native: Reanimated on the UI thread; avoid JS-driven animation for anything that runs during a network request.

## Common mistakes
- 500ms+ transitions that make the app feel slow.
- Success animation playing before the server confirmed anything.
- Bouncy spring on a payment confirmation, reading as unserious.
- Animating `height` on a list, causing dropped frames.
- Ignoring reduced-motion, causing discomfort for users who need it.
- Rows animating and shifting under the user's finger as new data arrives.
- A fake progress bar during an unknown-duration payment.
- Staggered entrance animations on a transaction list, delaying reading by a second.

## Review checklist
- [ ] Durations within the scale; nothing gratuitously long
- [ ] No money action delayed by animation
- [ ] `prefers-reduced-motion` honoured throughout
- [ ] Transform/opacity only; 60fps on a low-end device
- [ ] Direction consistent and spatially meaningful
- [ ] Status transitions animated so changes are noticed
- [ ] No premature success animation; no fake progress
- [ ] Lists stable during data updates
