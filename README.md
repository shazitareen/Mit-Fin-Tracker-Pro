# Finance Tracker v2.0

Personal finance app built in Flutter. Fully compatible with your existing Life Tracker backup JSON.

## Features
- Income & Expense tracking with month navigation
- Custom categories with rename/delete
- Monthly budget with rollover option
- Financial goals with progress tracking
- **Bills & Subscriptions** tracker with due-date alerts
- **Net Worth** monthly snapshots with trend chart
- Calendar heatmap view of daily spending
- 6-month bar chart overview
- Category breakdown pie chart
- Export to JSON (Life Tracker compatible) or CSV
- Dark/Light theme

## Setup

```bash
flutter pub get
flutter run
```

## Import Your Existing Data

Your financial data has been pre-extracted from the Life Tracker backup.
In the app: **Settings → Import / Restore from JSON** → select `finance_data_export.json`

This file contains all 268 of your existing transactions and 6 categories.

The import also accepts the full Life Tracker backup format directly.

## Data Compatibility

| Format | Export | Import |
|--------|--------|--------|
| Finance Tracker JSON (v2) | ✅ | ✅ |
| Life Tracker full backup | — | ✅ |
| CSV (transactions only) | ✅ | — |

## File Structure

```
lib/
├── main.dart
├── models/           # Hive models (Transaction, Budget, Goal, Category, Bill, NetWorthEntry)
├── providers/        # ChangeNotifier state (Transaction, Bill, NetWorth, Theme)
├── screens/          # All UI screens
└── utils/constants.dart
```

## Hive TypeId Registry

| TypeId | Model |
|--------|-------|
| 0 | Transaction |
| 1 | FinancialGoal |
| 2 | Budget |
| 3 | AppCategory |
| 4 | Bill |
| 5 | NetWorthEntry |
