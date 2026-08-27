# Android

## Purpose
Make a financial app feel native on Android rather than like an iOS port, and handle the platform behaviours that break money flows.

## Platform conventions
- **Material Design 3** as the baseline: elevation, state layers, ripple feedback, dynamic type.
- **Back**: the system back gesture/button must work everywhere and predictably. Support predictive back on Android 14+.
- **Dialog button order**: dismissive on the left, confirming on the right.
- **Bottom sheets** for secondary content; `BottomSheetDialogFragment` or Material 3 sheets.
- **Snackbars**, not toasts, for actionable feedback — and never as the only record of a financial outcome. -> `toast.md`
- **FAB** for a single primary action where it fits the pattern; do not force it if the screen has a natural button.
- **Navigation**: bottom navigation bar (3–5 items) or a navigation rail on large screens.

## Financial-specific Android concerns

1. **Edge-to-edge with correct insets.** From Android 15, edge-to-edge is enforced — handle `WindowInsets` for status bar, navigation bar and IME, or the submit button ends up under the system bars.
2. **Screenshot/recording protection**: `FLAG_SECURE` on balance, card, KYC and OTP screens. This also blanks the app-switcher preview.
3. **OTP autofill**: SMS Retriever API (no SMS permission required) or `autofill` hints. Never request `READ_SMS` for OTP — it triggers Play policy review and users decline it.
4. **Biometrics**: `BiometricPrompt` with `setAllowedAuthenticators(BIOMETRIC_STRONG or DEVICE_CREDENTIAL)`; use `CryptoObject` for anything gating money so the result cannot be spoofed by a rooted overlay.
5. **Keystore** for tokens; `EncryptedSharedPreferences` for small secrets. Never plain `SharedPreferences`. -> `../../fintech-engineer/references/session-security.md`
6. **Configuration changes** (rotation, dark mode toggle, font scale, split screen) must not lose in-flight state — use `ViewModel`/`SavedStateHandle`.
7. **Process death**: Android kills backgrounded apps aggressively. On restore, re-check transaction status; never restore a stale processing screen. -> `offline.md`
8. **Deep links / App Links** verified with `assetlinks.json` so links open the app, not the browser, and land authorized.
9. **Notification channels** per category (transactions, security, marketing) so users can mute marketing without muting security alerts. -> `notifications.md`
10. **Doze and background limits** affect polling — rely on FCM push plus a foreground refresh, not on background timers.
11. **Large-screen and foldables**: handle resizing and hinge; do not lock orientation on tablets. A wallet stretched across an unfolded device must re-layout, not scale.

## Density and sizing
- Use `dp` and `sp` — `sp` for text so OS font scaling is respected.
- Touch targets ≥48dp.
- Test at font scale 1.3–2.0; financial layouts frequently clip.
- Test on a 5" device at 320dp width.

## Material specifics that matter for fintech
- **State layers** (hover/focus/press) on every interactive element — Material's affordance system depends on them.
- **Dynamic colour (Material You)**: consider disabling it for financial status colours; a user's wallpaper must not repaint the "failed" state. Keep status colours fixed and brand-controlled. -> `color-system.md`
- **Elevation** in Material 3 is expressed via tonal surfaces; avoid stacking shadows.

## Play Store considerations
- Financial apps face additional Play policy review; declare permissions minimally and justify them.
- Data safety section must accurately reflect what is collected and shared, including analytics SDKs. -> `../../fintech-engineer/references/pii-protection.md`
- Target API level requirements change annually and are enforced.

## Common mistakes
- iOS layout ported directly: no ripple, wrong dialog button order, iOS-style back arrow with no system back handling.
- Missing `FLAG_SECURE`, so balances appear in the app switcher and in screenshots.
- Requesting SMS permission for OTP.
- Losing a half-completed transfer on rotation.
- Buttons under the gesture navigation bar because insets were not handled.
- Biometric result used without a `CryptoObject` for a money action.
- One notification channel, so muting marketing mutes payment failures.
- Fixed `dp` heights clipping text at large font scales.
- Not testing on a low-end device — where the target audience often is.

## Review checklist
- [ ] Edge-to-edge insets handled; nothing under system bars
- [ ] System back and predictive back work everywhere
- [ ] FLAG_SECURE on sensitive screens
- [ ] OTP autofill without SMS permission
- [ ] BiometricPrompt with CryptoObject for money actions
- [ ] Tokens in Keystore/EncryptedSharedPreferences
- [ ] State survives rotation, split screen and process death
- [ ] App Links verified and authorized
- [ ] Per-category notification channels
- [ ] Tested at large font scales, small widths, and on a low-end device
