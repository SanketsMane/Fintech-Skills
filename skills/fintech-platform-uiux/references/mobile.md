# Mobile

## Purpose
Build financial mobile experiences that respect the platform, the hand holding the device and the conditions the app is actually used in.

## Principles
- A phone is not a small desktop. Reachability, interruption and one-handed use drive the layout.
- Mobile is where most financial transactions happen, and where the network is worst.
- The app is interrupted constantly — calls, notifications, OS memory pressure. Every state must survive being backgrounded.

## Rules

1. **Thumb zone matters.** Primary actions in the lower half; destructive actions away from the thumb's natural resting arc.
2. **Touch targets ≥44pt (iOS) / 48dp (Android)** with ≥8px separation. -> `accessibility.md`
3. **Safe areas always**: notch/dynamic island at the top, home indicator at the bottom, and the rounded corners. A submit button flush with the bottom edge is unusable on modern devices.
4. **Keyboard avoidance is mandatory.** The focused field and the primary action must both remain visible. Test on the smallest supported device.
5. **Handle backgrounding**: on resume, refresh authoritative state before rendering money screens. Never show a stale "processing" as current without re-checking. -> `offline.md`
6. **Privacy on app switch**: blur or mask the app preview so balances are not visible in the app switcher; hide sensitive fields from screenshots where the platform allows.
7. **No hover-dependent interactions.** Everything must work with tap, long-press or explicit controls.
8. **Bottom sheets over modals** for secondary content. -> `bottom-sheets.md`
9. **Native gestures respected**: iOS swipe-back, Android system back and predictive back. Never break them; confirm rather than block when there is unsaved input.
10. **Loading is more visible on mobile** — slow networks are the norm. Skeletons and progressive rendering matter more here. -> `skeletons.md`
11. **Test on a real low-end device** on a throttled connection, not only a simulator on wifi.

## Financial mobile specifics
- **Biometric unlock** for app entry, and again as step-up for money movement, always with a fallback. -> `authentication-ui.md`
- **Balance visibility toggle**, remembered per device.
- **OTP autofill** (`autocomplete="one-time-code"`, Android SMS Retriever) — typing a code manually in 2026 is a design failure.
- **Deep links** from notifications land on the authorized record, or on a proper not-found state. -> `navigation.md`
- **Clipboard**: offer copy for references and account numbers; be careful about auto-copying sensitive values, and clear sensitive clipboard content where the platform supports it.
- **Screenshots and screen recording** of balance, KYC and card screens should be blocked or masked where the platform allows.
- **Session timeout** shorter on mobile if the device is shared, with biometric re-entry rather than a full re-login.

## Interruption scenarios to design and test
| Scenario | Required behaviour |
| --- | --- |
| Backgrounded during payment | On resume, re-check status; never show a stale processing screen |
| Incoming call mid-OTP | OTP still valid; state preserved |
| App killed by the OS mid-flow | Resume at a safe step; never a half-submitted transaction |
| Network switch (wifi → cellular) | Request retried safely or reported as unknown |
| Low battery mode | Animations degrade, functionality does not |
| Device rotation | State preserved (especially on Android configuration change) |
| Deep link while logged out | Authenticate, then land on the intended record |

## Performance targets
- Cold start to interactive: < 2s on a mid-range device.
- Balance visible: < 1s after authentication.
- List scrolling: 60fps with virtualization.
- Bundle/app size kept lean — large financial apps see meaningful install drop-off.
-> `performance.md`

## Common mistakes
- Content under the notch or the home indicator.
- Keyboard covering the amount field or the submit button.
- Balance visible in the app switcher preview.
- Manual OTP typing with no autofill.
- App resuming to a stale processing screen that is actually complete.
- Web modal reused as a centred dialog on a phone.
- Hover tooltips carrying essential information.
- Breaking Android back or iOS swipe-back mid-flow.
- Testing only on the latest flagship on office wifi.
- Fixed pixel heights that clip at large OS font sizes.

## Review checklist
- [ ] Safe areas handled on all screens, both platforms
- [ ] Keyboard avoidance verified on the smallest supported device
- [ ] Touch targets and spacing meet platform minimums
- [ ] Background/resume re-checks authoritative state
- [ ] App-switcher privacy and screenshot protection on sensitive screens
- [ ] Biometrics with fallback; OTP autofill working
- [ ] Native gestures preserved; unsaved input protected
- [ ] Deep links authorized and state-valid
- [ ] Tested on a real low-end device on a throttled network
