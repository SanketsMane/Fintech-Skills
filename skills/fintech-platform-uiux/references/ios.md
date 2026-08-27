# iOS

## Purpose
Make a financial app feel native on iOS and handle the platform behaviours that affect money flows.

## Platform conventions
- **Human Interface Guidelines** as the baseline: clarity, deference, depth.
- **Navigation**: `UINavigationController` semantics — back button top-left with the previous screen's title, and the interactive swipe-back gesture must work.
- **Tab bar** for 3–5 primary destinations, always with labels.
- **Sheets** (`UISheetPresentationController`) with detents for secondary content. -> `bottom-sheets.md`
- **Alerts** for confirmations: cancel on the left, action on the right; destructive actions use the destructive style.
- **Action sheets** for contextual choices from a list item.
- **Large titles** on top-level screens, collapsing on scroll.
- **SF Symbols** for iconography, with weight matched to the adjacent text.

## Financial-specific iOS concerns

1. **Safe areas**: notch/Dynamic Island at the top, home indicator at the bottom. Primary actions sit above the home indicator, not flush with the screen edge.
2. **App-switcher privacy**: blur or cover the window in `sceneWillResignActive` so balances are not visible in the app switcher.
3. **Screenshot protection**: iOS provides no direct equivalent of `FLAG_SECURE`. Detect `UIScreen.isCaptured` for recording, use `UIApplication.userDidTakeScreenshotNotification` to log or warn, and use a secure text-entry layer trick for the most sensitive fields. Be honest about the limitation rather than claiming protection you do not have.
4. **OTP autofill**: `textContentType = .oneTimeCode` — iOS surfaces the code from SMS automatically. Manual entry should be the fallback, not the default.
5. **Face ID / Touch ID**: `LAContext` with `.deviceOwnerAuthenticationWithBiometrics`, falling back to passcode. Add `NSFaceIDUsageDescription` with an honest reason string. Use Keychain access control (`.biometryCurrentSet`) so adding a new face/finger invalidates the stored credential.
6. **Keychain** for tokens with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`; never `UserDefaults`. -> `../../fintech-engineer/references/session-security.md`
7. **Dynamic Type**: support it. Financial apps are used by older users; a fixed 13pt label is a real accessibility failure. Test at the largest accessibility sizes.
8. **Universal Links** with a valid `apple-app-site-association`, landing on the authorized record.
9. **App Store review**: financial apps get extra scrutiny — account deletion must be available in-app if account creation is, and the privacy nutrition label must be accurate including third-party SDKs.
10. **Background handling**: on `sceneDidBecomeActive`, refresh authoritative state before rendering money screens. -> `offline.md`

## iOS-specific UI details
- **Haptics** for meaningful feedback: a light impact on confirmation, a notification-success haptic on a completed transaction, an error haptic on failure. Never for routine taps. -> `micro-interactions.md`
- **Pull-to-refresh** on balance and transaction lists — expected behaviour on iOS.
- **Swipe actions** on list rows for secondary actions; never place a destructive action as the only swipe action without confirmation.
- **Keyboard**: `.decimalPad` for amounts, `.numberPad` for OTP; handle the keyboard with a scroll adjustment so the field and the action stay visible.
- **Context menus** (long press) for row actions rather than hidden gestures.

## Common mistakes
- Material components on iOS, or an Android-style bottom nav with no labels.
- Breaking the interactive swipe-back gesture with a custom navigation stack.
- Primary action flush with the bottom edge, under the home indicator.
- Balance visible in the app switcher.
- Manual OTP entry with no `oneTimeCode` content type.
- Face ID result trusted without Keychain access control, so it can be bypassed after a biometric change.
- Ignoring Dynamic Type, clipping text for users who need larger fonts.
- Tokens in `UserDefaults`.
- Claiming screenshot protection that iOS does not actually provide.
- No in-app account deletion, causing App Store rejection.

## Review checklist
- [ ] Safe areas respected; actions above the home indicator
- [ ] Swipe-back and navigation semantics intact
- [ ] App-switcher blur on sensitive screens
- [ ] `oneTimeCode` autofill for OTP
- [ ] Biometrics with passcode fallback and Keychain access control
- [ ] Tokens in Keychain with appropriate accessibility class
- [ ] Dynamic Type supported and tested at accessibility sizes
- [ ] Universal Links verified and authorized
- [ ] Haptics used meaningfully, not for every tap
- [ ] Resume refreshes authoritative state
