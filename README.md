# HapagPlan

**A customizable meal planner with a smart grocery list and budget tracker, built around Filipino food.**

*Hapag* is the Filipino word for the dining table. HapagPlan helps a household decide what to cook for the week, shows roughly what it will cost in pesos, and turns the plan into a single shopping list.

HapagPlan is an Android app written in Flutter and Dart.

**Contents:** [Features](#features) · [Tech stack](#tech-stack) · [Project status](#project-status) · [Getting started](#getting-started) · [Testing](#testing-and-code-quality) · [Project structure](#project-structure) · [Backend design](#backend-design) · [Design](#design) · [Credits](#credits)

## Features

- **Weekly planner.** Choose which days you cook, which meals (breakfast, lunch, dinner), how many portions, and a weekly budget range in PHP. Fill the plan with AI suggestions or pick each meal yourself. Review the result, lock the meals you love, and swap or remove the rest.
- **Filipino recipe catalog.** Search recipes, browse by category (ulam, sabaw, almusal, merienda, gulay), and filter by diet, maximum cost and maximum time. Each recipe has a photo, prep and cook time, calories, an ingredient list that scales with portions, and an allergen section. Favourite the ones you like.
- **Cooking mode.** Hands-free, step-by-step cooking with an ingredient checklist, built-in step timers, and the screen kept awake while you cook.
- **One merged grocery list.** Ingredients from every planned meal are combined into one list for the week. "Garlic" from two recipes becomes a single line, units are added up (g with kg, ml with L) and rounded up to amounts you can actually buy. The list is grouped the way you shop: *Gulay* (vegetables), *Karne* (meat), *Isda* (fish), *Pantry* and *Dairy*. Tick items as bought or already in your kitchen, add your own items, and copy or share the list as plain text.
- **Budget tracker.** See the estimated cost of the week against your range, the cost of each meal, a four-week history chart, and cheaper swaps for expensive meals.
- **AI assistant.** Chat for ideas such as "Cheap ulam for 4", "What can I cook with chicken?" or "Make my week Halal". Replies come with recipe cards.
- **Diet and allergy preferences.** Diet tags: Vegan, Vegetarian, Gluten-free, Keto, Halal. Allergens: Milk, Eggs, Peanuts, Nuts, Sesame, Soy, Shellfish.

### Rules the app follows

- **Allergens are a hard exclusion.** A recipe containing any of your allergens is never suggested or shown. This is enforced in the app and again on the server for AI requests.
- **Costs are estimates.** Prices are always labelled "approx. ₱", never shown as exact.
- **AI is optional.** If the AI is offline, over quota or not set up, the app falls back to its own built-in suggestions.

## Tech stack

| Area | Choice |
| --- | --- |
| App | Flutter (Material 3), Dart `^3.13.5`, Android only |
| State management | `flutter_riverpod` |
| Navigation | `go_router` |
| Charts | `fl_chart` |
| Sign-in | Google Sign-In through Supabase Auth (`google_sign_in`, `supabase_flutter`) |
| Backend | Supabase: Postgres with row-level security, and an Edge Function (Deno / TypeScript) |
| AI | Google Gemini, called only from the Edge Function so the API key never ships in the app |
| Other | `share_plus`, `wakelock_plus`, Urbanist font bundled locally |

## Project status

HapagPlan is under active development. What works today and what doesn't yet:

| Works now | Not yet |
| --- | --- |
| The full UI flow: onboarding, planner, recipes, cooking mode, grocery list, budget and settings | Saving user data. Your profile, plan, grocery ticks and favourites live in memory and reset when the app restarts |
| Google sign-in through Supabase, with the session restored on launch | Reading recipes from Supabase. The 10 recipes are bundled in the app (`lib/data/mock/mock_recipes.dart`) |
| AI week planning and chat through the `ai` Edge Function | Syncing with the database. The schema and sync rules are written (`supabase/migrations`), but the app does not read or write those tables yet |
| Allergen filtering, portion scaling, grocery merging and budget maths, all covered by tests | A signed release build. Release builds currently use the debug signing key |

Without a Supabase config the app runs entirely on its built-in sample data, with sign-in turned off. This is also how the tests run.

### What's next

- Save user data on the phone and sync it with Supabase, using the rules in the existing schema.
- Load the recipe catalog from Supabase instead of bundling it, and grow it beyond the first 10 recipes.
- Set up a proper release signing key for Play Store builds.
- Remove the temporary `/gallery` developer route.

## Getting started

### Prerequisites

- [Flutter](https://docs.flutter.dev/get-started/install) (stable channel) with the Android toolchain, and an Android device or emulator
- For the backend (optional): a [Supabase](https://supabase.com) project, the [Supabase CLI](https://supabase.com/docs/guides/cli), and [Deno](https://deno.com) to run the Edge Function tests

### Run with sample data

```bash
flutter pub get
flutter run
```

No account or configuration needed. You will see a note in the debug console that the app is running on sample data with sign-in off.

### Run with sign-in and AI

1. Copy the example config and fill in your values:

   ```bash
   cp config/supabase.example.json config/supabase.json
   ```

   ```json
   {
     "SUPABASE_URL": "https://YOUR-PROJECT.supabase.co",
     "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_...",
     "GOOGLE_WEB_CLIENT_ID": "1234567890-abc.apps.googleusercontent.com"
   }
   ```

   Only public values belong in this file. Never put a service-role key or a client secret in it. `config/supabase.json` is git-ignored.

2. Set up Google sign-in. Enable the Google provider in your Supabase project, using an OAuth client of type **Web application**. Its client ID is `GOOGLE_WEB_CLIENT_ID`. Android sign-in also needs an Android OAuth client in Google Cloud for the package `com.hapagplan.hapag_plan` and your signing certificate's SHA-1.

3. Run the app with the config:

   ```bash
   flutter run --dart-define-from-file=config/supabase.json
   ```

### Set up the backend

```bash
# Link the CLI to your project
supabase link --project-ref YOUR-PROJECT-REF

# Create the tables, security policies and the reset_my_data() function
supabase db push

# Deploy the AI function and give it your Gemini key
supabase secrets set GEMINI_API_KEY=your-key
supabase functions deploy ai
```

Then load the recipe catalog by running `supabase/seed.sql` in your project's SQL editor.

`GEMINI_MODEL` is an optional secret that overrides the default model set in `supabase/functions/ai/index.ts`. The function requires a signed-in user (JWT verification stays on).

`supabase/seed.sql` is generated from the app's recipes. Don't edit it by hand. After changing `lib/data/mock/mock_recipes.dart`, regenerate it with:

```bash
flutter test tool/export_seed_test.dart
```

The seed is safe to run more than once: recipes are upserted and their ingredients and steps replaced.

## Testing and code quality

```bash
flutter analyze                                  # lints; keep this clean
flutter test                                     # app unit and widget tests
deno test supabase/functions/ai/logic_test.ts    # Edge Function logic tests
```

## Project structure

```
lib/
├── main.dart                 # App entry: fonts, optional Supabase init, router
├── app/                      # Router, routes, bottom-bar shell, AI provider, reset
├── core/
│   ├── config/               # Build-time settings (Env)
│   ├── theme/                # Colours, spacing, Material 3 theme
│   ├── utils/                # Portion scaler, grocery merger, budget range, formatters
│   ├── services/             # Share and keep-screen-on helpers
│   └── widgets/              # Shared widgets (cards, chips, steppers, logo...)
├── data/
│   ├── models/               # Recipe, meal plan, grocery item, user profile, enums
│   ├── mock/                 # Bundled sample recipes, plan, budget history, photo credits
│   └── ai/                   # AiService interface and the Gemini-backed client
└── features/                 # One folder per feature (presentation / application / data)
    ├── onboarding/  auth/  home/  planner/  recipes/
    ├── cooking/  grocery/  budget/  assistant/  settings/

supabase/
├── migrations/               # Database schema and row-level security
├── seed.sql                  # Generated recipe catalog
└── functions/ai/             # Gemini Edge Function (index.ts) and its pure logic + tests

assets/images/                # App logo and recipe photos
google_fonts/                 # Urbanist font files and licence
design/                       # UI reference designs and app icon
test/                         # Flutter tests
tool/                         # Seed export script
config/                       # Example Supabase / Google config
android/                      # Generated Android project
```

## Backend design

### Data and sync rules

The schema in `supabase/migrations/20261124000000_init.sql` is built for an offline-first app. Recipes are a read-only catalog. Everything else belongs to one user and is protected by row-level security. The planned sync rules:

- The client sends `client_updated_at`, and an older write never replaces a newer one (last write wins).
- The server sets `updated_at` on every write, and the app pulls rows changed since its last pull.
- Rows are soft-deleted with `deleted_at`, so deletes sync too.
- Rows with a natural key (a week, a day plus meal, a grocery item) use it as the primary key, so two offline phones can't create duplicates.

User tables: `profiles`, `meal_plans`, `planned_meals`, `grocery_checks`, `custom_grocery_items`, `favourites`, `chat_messages`. Catalog tables: `recipes`, `recipe_ingredients`, `recipe_steps`. The `reset_my_data()` function clears a signed-in user's data on every device.

### AI function

The `ai` Edge Function handles two tasks, `plan_week` and `chat`. It only chooses from the recipes the app sends, filters out allergens again on the server, validates and trims the model's reply, and never trusts any cost the model reports. The app sends recipes, budget, diet tags, allergens, portions and chat text, but never the user's name or email. Requests are not stored on Google's side.

## Design

- Mobile screens follow the references in `design/`.
- All colours come from `lib/core/theme/app_colors.dart`, not from hard-coded values in widgets.
- The Urbanist font is bundled, so the app never downloads fonts at runtime.
- `/gallery` is a temporary developer route that shows the shared widgets. It is meant to be removed.

## Credits

- Recipe photos are from Wikimedia Commons, each credited to its author under its own licence. See *Settings → About and disclaimers → Photo credits* in the app, or `lib/data/mock/recipe_photo_credits.dart`.
- [Urbanist](https://github.com/coreyhu/Urbanist) font, licensed under the SIL Open Font License (`google_fonts/OFL.txt`).
