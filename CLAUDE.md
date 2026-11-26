# HapagPlan — Project Rules

## Platform
- Android app built with Flutter and Dart. Android only for now.
- All app code is Dart in `lib/`. Don't edit the generated Kotlin files.

## Product
- HapagPlan is a Filipino meal planner.
- Users choose which days and which meals they cook (breakfast, lunch, dinner), the number of portions, and a weekly budget range in PHP.
- The app suggests Filipino meals, either picked by AI or chosen manually.
- It builds one merged grocery list for the week.
- Estimated costs are always labelled "approx. ₱". Never show exact prices.
- Each meal has step-by-step cooking instructions.

## Diet tags and allergens
- Diet tags: Vegan, Vegetarian, Gluten-free, Keto, Halal.
- Allergens: Milk, Eggs, Peanuts, Nuts, Sesame, Soy, Shellfish.
- Allergen filtering is a hard exclusion: never suggest or show a meal that contains a selected allergen.

## Tech stack
- Latest stable Flutter with Material 3.
- `flutter_riverpod` for state management.
- `go_router` for navigation.
- Feature-first folders:
  - `lib/app` for the app shell, router and providers
  - `lib/core` for theme, constants and shared widgets
  - `lib/data` for models and mock data
  - `lib/features/<feature>/presentation` for screens and feature widgets

## Current stage
- UI only, using mock data from `lib/data/mock`.
- No database and no AI calls yet.

## Design
- UI designs are in `design/`. Match them closely.
- Take all colours from `lib/core/theme/app_colors.dart`. Don't hardcode colour values in widgets.

## Code rules
- Use sound null safety.
- Build small, reusable widgets.
- Don't use deprecated APIs.
- Run `flutter analyze` after every change and fix all errors and warnings.
