# Mobile Audit

## Purpose
Assess a financial mobile app for data exposure, credential handling, state-loss defects and platform-specific risks.

## Scope note
State clearly whether you are auditing **source only** or also the built artifact. Source-only auditing cannot verify obfuscation, runtime protections or what the shipped binary contains.

## 1. Credential and data storage
```bash
grep -rniE "AsyncStorage|UserDefaults|SharedPreferences|localStorage" src/ android/ ios/ | grep -iE "token|auth|session|pin|password|card"
grep -rniE "Keychain|Keystore|EncryptedSharedPreferences|SecureStore" src/ android/ ios/
```
- Tokens must be in Keychain (iOS, `WhenUnlockedThisDeviceOnly`) or Keystore/EncryptedSharedPreferences (Android). `AsyncStorage`/`UserDefaults`/plain `SharedPreferences` for a session token is **HIGH/CRITICAL**.
- Is any PII, card data or KYC document cached on disk unencrypted?
- Is sensitive data written to app logs (`Log.d`, `NSLog`, `console.log` in release)?

## 2. Secrets in the binary
```bash
grep -rniE "(api[_-]?key|secret|client[_-]?secret)\s*[:=]\s*['\"][A-Za-z0-9]{16,}" src/ android/ ios/
grep -rniE "BuildConfig\.|Info\.plist" -A 3 android/ ios/ | grep -iE "key|secret"
```
Anything in the app package is readable. Only publishable keys belong there; a server-side secret in the app is CRITICAL.

## 3. Network security
- TLS enforced; is `NSAllowsArbitraryLoads` or a permissive `network_security_config.xml` present? (CRITICAL if it disables validation.)
- Certificate pinning present for high-value rails? (Its absence is a MEDIUM defence-in-depth finding, not a vulnerability.)
- Any custom `TrustManager`/`ServerTrustEvaluator` that accepts all certificates? (CRITICAL.)

```bash
grep -rniE "NSAllowsArbitraryLoads|cleartextTrafficPermitted|TrustAllCerts|checkServerTrusted\s*\(\s*\)\s*\{\s*\}" ios/ android/ src/
```

## 4. Screen and data leakage
| Check | Platform | Finding if absent |
| --- | --- | --- |
| App-switcher preview blurred on balance/KYC screens | both | MEDIUM–HIGH |
| `FLAG_SECURE` on sensitive screens | Android | MEDIUM–HIGH |
| Screenshot/recording handling | iOS | MEDIUM (note the platform limitation honestly) |
| Sensitive fields excluded from session replay/analytics | both | HIGH |
| Clipboard handling for account numbers/OTP | both | LOW–MEDIUM |
| Keyboard cache disabled on sensitive fields | both | LOW |
| Deep links authorized before rendering | both | HIGH |

## 5. Authentication and session
- Biometric result bound to a `CryptoObject` (Android) / Keychain access control (iOS), or merely a boolean the app trusts? A boolean-only biometric gate on a money action is a HIGH finding.
- Is there a server-side session behind the biometric unlock, or does local unlock alone grant access?
- Session timeout and re-authentication on resume?
- Root/jailbreak detection — present? (Its absence is INFO/LOW; its presence should not be the only control.)

## 6. State and money-flow defects
These produce real financial incidents and are often missed:
- **Process death / backgrounding during a payment**: on resume, does the app re-check the transaction status, or render a stale processing/success screen?
- **Configuration change (Android rotation)**: is in-flight state lost?
- **Offline behaviour**: is any money operation queued locally? (CRITICAL — it must not be.)
- **Network switch mid-request**: is the outcome treated as unknown, or as failure?
- **Double submit**: disabled control plus server idempotency?
- **Deep link from a push while logged out**: does it land correctly after auth, and is it authorized?

## 7. Platform configuration
```bash
grep -rniE "android:exported|intent-filter|android:allowBackup|android:debuggable" android/app/src/main/AndroidManifest.xml
grep -rniE "NSFaceIDUsageDescription|CFBundleURLTypes|UIFileSharingEnabled" ios/**/Info.plist
```
- `allowBackup="true"` on a financial app exposes app data via ADB backup on older devices (MEDIUM–HIGH).
- Exported activities/receivers that should not be exported.
- `debuggable` in a release configuration (CRITICAL).
- Over-broad permissions (especially `READ_SMS` for OTP — a policy and privacy finding).

## 8. Build and distribution
- Obfuscation (R8/ProGuard) enabled for release? Verify from the build configuration.
- Debug logging stripped in release builds?
- Certificate/keystore handling in CI (not committed)?
- Crash reporting configured to exclude PII? -> `privacy-audit.md`

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Server-side secret in the app package | CRITICAL |
| TLS validation disabled or all-trust manager | CRITICAL |
| `debuggable` release build | CRITICAL |
| Money operation queued locally while offline | CRITICAL |
| Session token in AsyncStorage/UserDefaults/plain prefs | HIGH |
| Biometric gate without cryptographic binding | HIGH |
| Sensitive fields captured by session replay | HIGH |
| Stale success/processing shown after resume | HIGH |
| Deep link renders unauthorized data | HIGH |
| `allowBackup="true"` | MEDIUM–HIGH |
| No app-switcher privacy | MEDIUM |
| No certificate pinning | MEDIUM |
| No root/jailbreak detection | LOW–INFO |

## Rules
1. State whether you audited source, the binary, or both.
2. Do not report the absence of pinning or root detection as a vulnerability — they are defence in depth.
3. Check the release build configuration, not just the debug one.
4. Verify the state-restoration path; it is where mobile financial defects actually live.
5. Check both platforms; they frequently differ in exactly these controls.

## Common mistakes
- Auditing the JS layer of a React Native app and ignoring the native configuration.
- Reporting missing obfuscation as high severity (it is not a security control by itself).
- Assuming Keychain/Keystore is used because a wrapper library is imported — check the actual call.
- Missing the resume-path staleness defect because it requires reasoning about lifecycle, not grepping.
- Treating iOS screenshot protection as achievable in the way Android's `FLAG_SECURE` is.

## Checklist
- [ ] Token and sensitive-data storage verified on both platforms
- [ ] No server-side secrets in the package
- [ ] TLS configuration and trust handling verified in release config
- [ ] Screen leakage controls (app switcher, FLAG_SECURE, replay masking)
- [ ] Biometric binding, session model and timeout assessed
- [ ] Resume/process-death/offline/network-switch behaviour traced
- [ ] Deep links authorized
- [ ] Manifest/Info.plist configuration reviewed
- [ ] Release build settings (obfuscation, logging, debuggable) verified
- [ ] Scope of the audit (source vs binary) stated
