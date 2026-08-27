# Screen Spec — <screen name>

> Write this before building. Five minutes here prevents a rebuild.
> Reference: `../SKILL.md` §5

**Screen:** **Platform(s):** web / mobile / both
**Primary user:** **Author / date:**

---

## 1. The job
- **The one thing this screen exists for:**
- **The decision the user is making:**
- **The worst possible misreading here:**
- **What failure looks like on this screen:**

## 2. Hierarchy
| Level | Content | Treatment |
| --- | --- | --- |
| Primary | | |
| Secondary | | |
| Tertiary | | |

**Primary action:** <label including amount if it moves money>
**Secondary actions:**

## 3. Money on this screen
| Value | Label | Source | Format | Notes |
| --- | --- | --- | --- | --- |
| e.g. available balance | "Available" | GET /wallet | ₹ + 2dp + tabular | pending shown separately |

- Currency handling:
- Precision per currency:
- Direction indication (+/−, colour, label):
- Fee/tax/net breakdown shown where:

## 4. Status vocabulary used
| Backend status | Displayed label | Colour token | Icon |
| --- | --- | --- | --- |

## 5. States — all required
| State | Design | Copy | Next action |
| --- | --- | --- | --- |
| Loading | | | |
| Empty — first use | | | |
| Empty — no results | | | |
| Populated | | | |
| Partial data | | | |
| Error — request failed | | | |
| Offline / stale | | | |
| Restricted / unverified | | | |
| Processing (money in flight) | | | |
| Success (terminal) | | | |
| Failure (money-moved clarity) | | | |

## 6. Errors on this screen
| Condition | Placement | Message | Action offered |
| --- | --- | --- | --- |

## 7. Responsive / platform
| Breakpoint | Layout |
| --- | --- |
| < 480 | |
| 768 | |
| ≥ 1024 | |

- Mobile-specific: safe areas, keyboard behaviour, sheet vs modal, gestures
- Platform differences (Android / iOS):

## 8. Accessibility
- Contrast checked (both themes):
- Focus order:
- Labels and announcements:
- Touch targets:
- Reduced motion:

## 9. Data extremes to verify
- [ ] Zero and negative amounts
- [ ] Largest realistic amount
- [ ] Smallest unit
- [ ] 60+ character name
- [ ] Long reference id
- [ ] Missing optional fields
- [ ] Multiple currencies

## 10. Open questions for the user
| Question | Why it matters | Blocking? |
| --- | --- | --- |
