# BudgetSense (NoteSense)

Local-first iOS **budget companion** — income, tweakable category splits (default 50/30/20), spend tracking, and later voice capture. Currently mid-pivot from an earlier voice-notes prototype.

This is a personal learning project (TCA + SwiftData + dependency clients).

## Status

**Phase 1 domain foundation complete.** SwiftData models (`MonthlyBudget`, `BudgetCategory`, `Expense`), allocation helpers, and `PersistenceClient` seeding are in place. UI is still Settings-only; Home / Setup come in Phases 2–3. Audio and speech clients remain for Phase 4.

See [`docs/PRODUCT_PLAN.md`](docs/PRODUCT_PLAN.md) for vision, data model, and phased roadmap.

## Next

**Phase 2 — Core UI:** Home category cards, category detail (summary + log), manual add expense.

## Requirements

- Xcode with a recent iOS SDK (project targets iOS 26.4)
- Physical device or simulator (microphone needed once voice capture returns)

## Getting started

1. Clone the repo
2. Open `NoteSense.xcodeproj` in Xcode
3. Build and run

Dependencies resolve via Swift Package Manager (TCA).

## Running tests

```bash
xcodebuild test -scheme NoteSense -destination 'platform=iOS Simulator,name=iPhone 16'
```

## License

Licensed under the [GNU General Public License v3.0](LICENSE).
