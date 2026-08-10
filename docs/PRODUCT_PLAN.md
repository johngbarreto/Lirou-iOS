# BudgetSense — Product Plan

Working product name: **BudgetSense** (Xcode target may still be NoteSense until a later rename). Source of truth for pivoting from a voice-notes learning app into a local-first, voice-capable **budget companion**.

This document is planning only for remaining phases. Execute phase by phase; do not treat every section as in-scope for the next coding session.

---

## 1. Vision and positioning

### Problem

People know roughly what they earn, but not how much room is left in each part of life (food, transport, fun, savings). Traditional expense apps optimize for transaction dumps and bank sync. What’s missing is a simple answer: **“How much can I still spend here this month?”**

### Product

A **budget companion** you set up once per month, then update as you spend:

1. Enter **monthly income** on a dedicated **Setup** screen
2. Start from **50/30/20** (Needs / Wants / Savings) and **tweak the percentages** to taste (must total 100%)
3. See **category cards** on home: budget / spent / remaining
4. Open a category for a **summary + expense log**
5. Add spend by **manual entry** first, then **voice → transcript → confirmed expense** (LLM later)

### Why voice

Logging spend in the moment is friction. Speaking “spent forty-five on groceries” should land as a structured expense with minimal typing—after a confirm step so money never changes silently.

### Positioning

| This product is | This product is not |
|-----------------|---------------------|
| Envelope / category budgets tied to income | A bank-sync finance dashboard |
| Glanceable “room left” cards | A receipt OCR scanner |
| Voice-assisted capture on device | A multi-user household ledger (v1) |
| Local-first learning project (TCA + SwiftData) | A shipping fintech product |

### Non-goals (v1)

- Bank / card sync, Plaid, CSV import
- Multi-currency and FX
- Shared households / family accounts
- Investment tracking, net worth, bills calendar
- Cloud accounts / sync across devices
- Fully autonomous AI budget changes without user confirmation

---

## 2. Information architecture

```mermaid
flowchart TD
  income[MonthlyIncome] --> setup[SetupScreen]
  setup --> splits[CategoryPercentages]
  splits --> categories[Categories]
  categories --> home[HomeCards]
  categories --> detail[CategoryDetail]
  expense[Expense] --> categories
  capture[ManualOrVoiceCapture] --> expense
```

### User flows

**Setup (first launch / new month)** — dedicated configuration screen:

1. Enter monthly income
2. See default split **50 / 30 / 20** for Needs / Wants / Savings
3. Tweak each percentage (sliders or steppers); live preview of allocated amounts from income
4. Validate percentages **sum to 100%** before continuing
5. Create categories with allocated budgets → Home

The user is not limited to the classic 50/30/20 numbers—that is only the default. Custom life-category names beyond Needs/Wants/Savings can come later; v1 focuses on **editable percentages** for those three buckets.

**Daily use**  
Home glance → (optional) open category → summary + log → add expense (manual or voice) → cards update.

**Category detail**  
- Summary: allocated, spent, remaining, % used  
- Log: chronological expenses (amount, date, note/merchant)

### Category philosophy (locked)

- **Home cards** are the spend categories the user cares about day to day.
- **50/30/20** is the **default allocator**; Setup lets the user change the three percentages before (and later, from Settings, re-apply for) the month.
- **Phases 1–3:** three buckets (**Needs**, **Wants**, **Savings**) with user-defined percentages. Renaming/splitting into finer life categories (Groceries, Uber, etc.) is later.

---

## 3. Data model (SwiftData targets)

Target entities for Phase 1+. Money: prefer **integer cents** (`Int64`)—**never** `Double` for currency.

### `MonthlyBudget`

| Field | Notes |
|-------|--------|
| `id` | UUID |
| `monthStart` | Start of calendar month (or year + month) |
| `incomeCents` | Monthly earnings in minor units (cents / centavos) |
| `needsPercent` / `wantsPercent` / `savingsPercent` | Integers 0–100; must sum to 100 (persist what the user configured on Setup) |
| `currencyCode` | ISO 4217 code captured at setup (`USD`, `BRL`, …); used for display formatting |
| `createdAt` / `updatedAt` | Audit |

Relationship: has many `BudgetCategory`.  
(Optional later: a named `ruleID` for presets; editable percents are the source of truth.)

### `BudgetCategory`

| Field | Notes |
|-------|--------|
| `id` | UUID |
| `name` | Display name (Needs / Wants / Savings in early phases) |
| `allocatedCents` | Budget for this month |
| `sortOrder` | Card / list order |
| `monthlyBudget` | Parent month |
| Optional later | color, icon, parent bucket |

Computed (not stored, or cached carefully): `spentCents`, `remainingCents` from linked expenses.

### `Expense`

| Field | Notes |
|-------|--------|
| `id` | UUID |
| `amountCents` | Positive spend |
| `date` | When spent |
| `note` | Merchant / free text |
| `category` | Parent `BudgetCategory` |
| `transcript` | Optional; filled for voice |
| `source` | `manual` \| `voice` |
| `createdAt` | Insert time |

### Allocation algorithm

Default template:

```text
50/30/20 → Needs 50% | Wants 30% | Savings 20%
```

Given `incomeCents` and three percentages (user-tweaked or default), create three `BudgetCategory` rows with `allocatedCents`. Resolve remainder cents so category totals match income.

### Schema strategy

Greenfield schema after notes cleanup: no `VoiceNote` migration. Destructive SwiftData reset when Phase 1 models land is fine for this learning app.

---

## 4. Screens and TCA feature map

Post-cleanup shell: Settings-only tab; `AudioRecorderClient` / `SpeechRecognizerClient` kept for Phase 4; notes features removed.

| Area | Path / direction |
|------|------------------|
| App shell | [`AppFeature`](../NoteSense/Features/App/AppFeature.swift), [`AppView`](../NoteSense/App/AppView.swift) — grow tabs as features return |
| Capture (later) | New expense capture feature (was Recording); keep [`AudioRecorderClient`](../NoteSense/Dependencies/AudioRecorderClient.swift) + [`SpeechRecognizerClient`](../NoteSense/Dependencies/SpeechRecognizerClient.swift) |
| Home (Phase 2) | New Home feature (category cards) |
| Setup (Phase 3) | New **Setup / configure budget** screen: income + tweakable % + preview |
| Category detail (Phase 2) | New feature: summary + expense log |
| Settings | [`SettingsFeature`](../NoteSense/Features/Settings/) — income, re-open Setup, month reset, about (**BudgetSense**) |
| Persistence | [`PersistenceClient`](../NoteSense/Dependencies/PersistenceClient.swift) — stub until Phase 1 rewrites around budget models |

### Target navigation (evolve over phases)

```text
First launch       → Setup (income + tweakable Needs/Wants/Savings %)
Tab: Home          → category cards → Category detail
Tab: Add / Capture → manual form; later voice record + confirm
Tab: Settings      → edit income/splits (Setup again), reset month, about
```

Exact tab labels TBD; keep TCA scoping pattern used in `AppFeature`.

---

## 5. Phased roadmap

### Phase 0 — Planning

- [x] Write this document (`docs/PRODUCT_PLAN.md`)
- [x] Document Setup as a dedicated screen with default 50/30/20 and tweakable percentages

### Phase 0.5 — Cleanup (pre–Phase 1)

Strip the voice-notes product so Phase 1 starts on a clean scaffold:

- [x] Remove `VoiceNote` / `VoiceNoteSummary` and notes Persistence APIs
- [x] Remove Recording and Library features + their unit tests
- [x] Leave minimal TCA app shell (Settings) branded **BudgetSense**
- [x] Keep `AudioRecorderClient` and `SpeechRecognizerClient` for Phase 4
- [x] Leave SwiftData empty / unwired until Phase 1 models

### Phase 1 — Domain foundation

- [x] Add SwiftData models: `MonthlyBudget`, `BudgetCategory`, `Expense` (+ `currencyCode`)
- [x] Rewrite `PersistenceClient` for create/fetch month, categories, expenses, aggregates
- [x] Seed helper: income + percentages (default 50/30/20) → three categories; remainder-safe cents
- [x] Update ModelContainer / app entry for new schema (destructive reset OK)
- [x] Unit tests for seeding math (percent → cents, remainder, sum-to-100 validation)

### Phase 2 — Core UI

- [ ] **Home**: category cards (name, allocated, spent, remaining; simple progress)
- [ ] **Category detail**: summary block + chronological expense log
- [ ] **Manual add expense**: amount, category, note, date → persist → refresh
- [ ] Wire Home into `AppFeature` / `AppView`
- [ ] `TestStore` coverage for home/detail/add reducers

### Phase 3 — Setup

- [ ] Dedicated **Setup** screen: monthly income + Needs/Wants/Savings percentages (default 50/30/20, user-editable)
- [ ] Live preview of allocated amounts; block continue unless percents sum to 100
- [ ] First-launch (or empty-state) presents Setup before Home
- [ ] Settings: re-open Setup / re-apply splits / reset current month (with confirmation)
- [ ] Gate Home until a `MonthlyBudget` exists for the current month

### Phase 4 — Voice capture

- [ ] Reuse `AudioRecorderClient` + `SpeechRecognizerClient` for capture UX
- [ ] Flow: record → transcript → **user confirms** amount + category (+ note) → save `Expense` with `source = voice` and optional `transcript`
- [ ] Heuristic parsing before any LLM: amount regex, simple keyword → category hints
- [ ] Tests with mocked speech/persistence dependencies

### Phase 5 — AI layer

- [ ] LLM or Apple Intelligence (choice at implementation time) to parse natural language into expense fields
- [ ] Optional Q&A grounded in local budget state (“how much left for wants?”)
- [ ] Hard rule: money-changing actions require confirmation; support undo / delete expense

### Phase 6 — Polish

- [ ] Empty states, stronger progress visuals, accessibility
- [ ] Rename Xcode project/target from NoteSense → BudgetSense (or final name) if still pending
- [ ] Update root [`README.md`](../README.md) to match the shipping product story
- [ ] Trim any leftover transitional copy

---

## 6. Technical constraints and reuse

### Keep

- **SwiftUI + TCA** feature folders, scoped reducers, `TestStore`
- **`@DependencyClient`** wrappers for audio, speech, persistence
- **SwiftData** local persistence (from Phase 1)
- Learning-project mindset—architecture practice over fintech polish

### Money and locale

- Store money as **integer cents**; format with locale currency styles for v1 (single currency display)
- Percentages as integers 0–100 that must sum to 100

### Privacy / local-first

- No accounts in early phases
- Voice audio may be ephemeral once transcript + expense are saved (decide at Phase 4)

### Known scaffolding note

Recorder and speech clients both touch the mic/session. Phase 4 may need a shared capture path for reliability—address when wiring voice expenses, not in Phase 1.

---

## 7. Open product decisions

| Decision | Lean default |
|----------|----------------|
| Working product name | **BudgetSense** (may change later) |
| Xcode project rename | Deferred to Phase 6 (or when convenient); code/docs use BudgetSense in UI |
| Categories in Phases 1–3 | Needs / Wants / Savings with **user-tweaked** percentages |
| Currency | Single locale currency formatting |
| Mid-month income / % change | Explicit “re-apply from Setup” in Settings (do not silently rewrite history) |

---

## 8. Success criteria for the first useful build

After Phases 1–3, a user can:

1. Open Setup, enter income, tweak (or keep) 50/30/20, and create a month
2. See three category cards with remaining balances
3. Add expenses manually and watch spent/remaining update
4. Open a category and see a summary plus a truthful expense log

Voice and AI deepen that loop; they are not required to validate the product direction.
