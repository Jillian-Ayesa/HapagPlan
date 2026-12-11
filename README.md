<p align="center">
<img src="assets/images/app_logo.png" alt="HapagPlan logo" width="140">
</p>

<h1 align="center">HapagPlan</h1>

<p align="center">
  <b>Plan the week. Shop once. Eat well within budget.</b>
</p>

<p align="center">
  <i>HapagPlan is a Filipino meal planner that turns your cooking days, household size and weekly budget</i> <br>
  <i>into a week of meals, one merged grocery list and a running cost estimate.</i>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/version-1.0.0-2f855a" alt="Version 1.0.0">
  <img src="https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter&logoColor=white" alt="Flutter, Material 3">
  <img src="https://img.shields.io/badge/Dart-%E2%89%A5%203.13.5-0175C2?logo=dart&logoColor=white" alt="Dart 3.13.5 or newer">
  <img src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white" alt="Android">
  <img src="https://img.shields.io/badge/Backend-Supabase-3FCF8E?logo=supabase&logoColor=white" alt="Supabase">
</p>

<p align="center">
  <b>De Castro, Aicert Reimiel E.</b><br>
  <b>Palicpic, Nicko S.</b><br>
  <b>Salem, Jillian Ayesa T.</b><br>
  <b>Santiago, Francis D.</b>
</p>

## Table of Contents

1. [Development and Installation](#1-development-and-installation)
2. [How to Use HapagPlan](#2-how-to-use-hapagplan)
3. [What HapagPlan Does](#3-what-hapagplan-does)
4. [Technology Stack](#4-technology-stack)
5. [Architecture Overview](#5-architecture-overview)
6. [Dependencies](#6-dependencies)
7. [Commands and Testing](#7-commands-and-testing)
8. [Troubleshooting](#8-troubleshooting)
9. [Privacy and Internet Use](#9-privacy-and-internet-use)
10. [Project Structure](#10-project-structure)
11. [Known Limitations and Future Improvements](#11-known-limitations-and-future-improvements)
12. [Academic Context](#12-academic-context)

---

## 1. Development and Installation

### Prerequisites

- **Flutter**, stable channel, with a Dart SDK of **3.13.5 or newer**. Get it at <https://docs.flutter.dev/get-started/install>. Check with `flutter --version` and `flutter doctor`.
- **Android toolchain.** Android Studio (or the Android command-line tools) with an Android SDK, and **JDK 17** (the Android project targets Java 17).
- **An Android phone or emulator.** HapagPlan is Android only for now.
- **Git**, to clone the project. Check with `git --version`.
- **Optional, only for the backend:** a [Supabase](https://supabase.com) project, the [Supabase CLI](https://supabase.com/docs/guides/cli), and [Deno](https://deno.com) to run the AI function's tests. You do **not** need any of these to run the app on its built-in sample data.

### Setup

**Step 1 — Get the code and install packages** (run in a terminal):

```bash
git clone https://github.com/Jillian-Ayesa/HapagPlan.git
cd HapagPlan
flutter pub get
```

**Step 2 — Run it on sample data** (no account, no setup):

```bash
flutter run
```

Pick your phone or emulator if Flutter asks. The debug console prints a note that the app is running on sample data with sign-in off. This is the quickest way to see the whole app.

**Step 3 — Build an installable APK (optional):**

```bash
flutter build apk --release
```

The file is created at `build/app/outputs/flutter-apk/app-release.apk`. Release builds are currently signed with the debug key, which is fine for testing but not for the Play Store.

**Step 4 — Turn on Google sign-in and AI (optional):**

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

   Only public values go in this file. Never put a service-role key or a client secret in it. `config/supabase.json` is not saved in Git.

2. Set up Google sign-in. In your Supabase project, enable the **Google** provider with an OAuth client of type **Web application**. That client's ID is `GOOGLE_WEB_CLIENT_ID`. Android sign-in also needs an **Android** OAuth client in Google Cloud for the package `com.hapagplan.hapag_plan` and the SHA-1 of the key you build with.

3. Set up the backend (once per Supabase project):

   ```bash
   supabase link --project-ref YOUR-PROJECT-REF
   supabase db push                                  # tables and security rules
   supabase secrets set GEMINI_API_KEY=your-key      # Google Gemini key
   supabase functions deploy ai                      # the AI function
   ```

   Then run `supabase/seed.sql` in your project's SQL editor to load the recipe catalog.

4. Run the app with the config:

   ```bash
   flutter run --dart-define-from-file=config/supabase.json
   ```

**After you change the code:** press `r` (hot reload) or `R` (hot restart) in the terminal that is running `flutter run`.

**After you change the recipes** in `lib/data/mock/mock_recipes.dart`: run `flutter test tool/export_seed_test.dart` to regenerate `supabase/seed.sql`, then run that file in Supabase again. Recipe photos go in `assets/images/recipes/` and are named after the recipe id, for example `chicken_adobo.jpg`.

---

## 2. How to Use HapagPlan

### Quick Start

1. **Set up:** Open HapagPlan, sign in with Google (if your build has it), and answer three short questions about who is cooking, any food rules, and your weekly budget.
2. **Plan:** Open **Planner**, tap **New plan**, choose your cooking days, meals, portions and budget, then tap **Plan with AI** or **I'll choose**.
3. **Shop and cook:** Open **Grocery** for the merged shopping list, check **Budget** for the cost, and open any recipe and tap **Start cooking**.

The steps below explain each part in more detail.

<p align="center">
  <img src="docs/screenshots/home.png" alt="HapagPlan Home" width="200">
  <img src="docs/screenshots/plan-setup.png" alt="Plan your week" width="200">
  <img src="docs/screenshots/grocery.png" alt="Grocery list" width="200">
  <img src="docs/screenshots/cooking-mode.png" alt="Cooking mode" width="200">
</p>

<p align="center"><i>Home, Plan your week, Grocery list and Cooking mode.</i></p>

### First launch

1. The splash screen opens. If your build has Supabase settings, you see **Continue with Google**. Otherwise HapagPlan skips sign-in and uses sample data.
2. **Who's cooking?** Enter your name and your **household size** (1 to 10). This sets the default number of portions.
3. **Any food rules?** Pick any diet tags (Vegan, Vegetarian, Gluten-free, Keto, Halal) and any allergies (Milk, Eggs, Peanuts, Nuts, Sesame, Soy, Shellfish).
4. **What's your weekly budget?** Set a minimum and maximum in pesos, between ₱500 and ₱10,000. Tap **Finish**.

> **Important:** Allergies are a hard filter. A recipe with any of your allergens is never suggested or shown. HapagPlan's cost figures are estimates only, always labelled "approx. ₱".

### Plan your week

1. Open the **Planner** tab and tap **New plan**.
2. Choose your **Cooking days** (there are quick-pick shortcuts), the **Meals** you cook (breakfast, lunch, dinner), the **Portions** per meal, and your weekly budget range.
3. Choose how to fill the plan:
   - **Plan with AI** — HapagPlan picks a meal for every slot that fits your budget, diet and allergies, with a one-line reason for each pick.
   - **I'll choose** — you pick each meal yourself. The picker shows how well each recipe fits the per-meal budget.
4. On **Review your plan**, **lock** the meals you love and **swap** or **remove** the rest. Removing a meal shows an **Undo** option.
5. Your week appears day by day in **Planner**, with the number of meals, the estimated cost and the portions per meal.

You can also add a single meal from any recipe: open it and tap **Add to plan**.

### Find a recipe

1. Open the **Recipes** tab. Search by name, or browse with the chips (All, Breakfast, Lunch, Dinner, Merienda, Ulam, Sabaw, Gulay).
2. Tap the filter button to filter by diet, maximum cost and maximum time.
3. Open a recipe to see its photo, prep and cook time, number served, approx. cost, ingredients, allergens and steps.
4. Use **Portions** to change the servings. The ingredient amounts and cost scale automatically.
5. Tap the **heart** on a recipe card, or the **bookmark** icon on the recipe page, to save it as a **favourite**. Your favourites are listed in **Settings**.

### Cook

1. On a recipe, tap **Start cooking**.
2. Tick off each ingredient on the checklist, then tap **Start**.
3. Swipe through the steps one at a time. Steps that need waiting have a **timer**; HapagPlan tells you when it is done. The screen stays on while you cook.
4. At the end, tap **Back to Home**. Leaving early asks "Stop cooking?" and stops running timers.

### Grocery list

1. Open the **Grocery** tab. It lists every ingredient for the week's plan, already merged: the same ingredient is added up across recipes and rounded up to an amount you can buy.
2. Items are grouped by section: **Gulay** (vegetables), **Karne** (meat), **Isda** (fish), **Pantry** and **Dairy**.
3. Tick items as **bought** or mark them **already have**. The screen shows how many items are left and the estimated cost.
4. Tap **Add item** to add your own, and use **Undo** if you remove one by mistake.
5. Copy or share the list as plain text to send it to someone or take it to the palengke.

### Budget

1. On **Home**, tap the **Weekly budget** tile to open **Budget**. A bar shows the week's estimated cost against your budget range.
2. **Meals by cost** lists your meals, most expensive first.
3. **Last 4 weeks** is a bar chart of estimated weekly totals. Tap a bar to see its amount.
4. If the plan is above your budget, tap **Ask AI for cheaper swaps** to see cheaper meals for the expensive slots. Swap them one at a time or tap **Swap all**.

### Ask the assistant

Open the **Assistant** tab and type a question, or tap a suggestion such as "Cheap ulam for 4", "What can I cook with chicken?" or "Make my week Halal". Answers come with up to three recipe cards you can open (up to two when the built-in assistant answers instead of the AI). The assistant only suggests recipes that are safe for your allergies.

### Settings

| Section | What you can do |
|---|---|
| **Profile** | Change your name and household size. |
| **Diet and allergies** | Change your diet preferences and allergies. Meals that are no longer safe are removed from your plan. |
| **Favourites** | See your saved recipes. |
| **About and disclaimers** | Read the app version, allergy safety notes, how AI suggestions work, how costs are estimated, and the recipe photo credits. |
| **Account** | See which Google account you use, and **Sign out**. |
| **Reset app data** | Clear everything you entered and start fresh. |

---

## 3. What HapagPlan Does

| Feature | What it means for you |
|---|---|
| **Weekly planner** | Choose cooking days, meals, portions and a weekly budget. Fill the week with AI picks or by hand, lock the meals you like, and swap the rest. |
| **AI week planning** | Google Gemini picks a meal for each slot from the catalog, with a reason for each pick. If the AI is unavailable, HapagPlan's built-in picks are used instead. |
| **AI assistant** | Chat for meal ideas that fit your diet, allergies, budget and household size. |
| **Filipino recipe catalog** | Ten Filipino dishes with photos, step-by-step instructions, calories and estimated cost. Search, category chips and filters by diet, cost and time. |
| **Portion scaling** | Change the servings of any recipe and every ingredient amount and cost updates. |
| **Cooking mode** | A hands-free checklist and step-by-step guide with built-in timers, and the screen stays awake. |
| **Merged grocery list** | One list for the whole week. Duplicates are combined, units are added (g with kg, ml with L) and amounts are rounded up to what you can buy. Grouped into Gulay, Karne, Isda, Pantry and Dairy. |
| **Budget tracker** | Weekly cost against your range, cost per meal, a 4-week chart and cheaper swaps. |
| **Diet tags and allergies** | Vegan, Vegetarian, Gluten-free, Keto, Halal. Allergens: Milk, Eggs, Peanuts, Nuts, Sesame, Soy, Shellfish. Allergens always exclude a recipe. |
| **Favourites** | Save recipes you want to cook again. |
| **Share and copy** | Send your grocery list as plain text. |
| **Google sign-in** | Sign in with your Google account through Supabase. |

---

## 4. Technology Stack

| Layer | Technology |
|---|---|
| Mobile App | Flutter, Material 3, Dart 3.13.5 or newer, Android |
| State Management | Riverpod (`flutter_riverpod`) |
| Navigation | `go_router` |
| Charts | `fl_chart` |
| Sign-in | Google Sign-In (`google_sign_in`) with Supabase Auth |
| Backend | Supabase (Postgres with row-level security, Edge Functions) |
| Edge Function | TypeScript on Deno |
| AI | Google Gemini, called from the Edge Function only |
| Fonts | Urbanist, bundled with the app |
| Sharing and Screen | `share_plus`, `wakelock_plus` |
| Testing | `flutter_test` (app), Deno `@std/assert` (Edge Function) |
| Linting | `flutter_lints` |
| Architecture | Feature-first folders with Riverpod providers and swappable service interfaces |

---

## 5. Architecture Overview

HapagPlan is organised **feature-first**: each feature (planner, recipes, grocery, budget, assistant and so on) has its own folder with its screens (`presentation`) and its state and logic (`application`). Shared code lives in `core`, and models and data sources live in `data`. Screens read and change state through **Riverpod providers**, and the parts that talk to the outside world are hidden behind small interfaces (`AuthRepository` and `AiService`), so the app can run on local sample data or on the real services and the tests can swap either one.

| Location | Responsibility |
|---|---|
| `lib/app/` | App shell with the bottom bar, router, routes, start-route and reset logic, AI provider |
| `lib/core/` | Theme and colours, shared widgets, utilities (portion scaler, grocery merger, budget range), settings |
| `lib/data/models/` | Recipe, meal plan, planned meal, grocery item, user profile and enums |
| `lib/data/mock/` | Bundled sample recipes, plan, budget history and photo credits |
| `lib/data/ai/` | `AiService` interface and the Gemini-backed client |
| `lib/features/<feature>/` | `presentation/` for screens and widgets, `application/` for providers and logic, `data/` for repositories |
| `supabase/` | Database schema, recipe seed data and the `ai` Edge Function |

```mermaid
flowchart LR
    UI["Screens and widgets"] --> P["Riverpod providers"]
    P --> M["Models and rules<br/>(allergen filter, portion scaler,<br/>grocery merger, budget)"]
    P --> Auth["AuthRepository"]
    P --> AI["AiService"]
    Auth --> SB["Supabase Auth<br/>(Google sign-in)"]
    AI --> EF["Supabase Edge Function: ai"]
    EF --> G["Google Gemini"]
```

For example, when you tap **Plan with AI**, the planner builds a request from your cooking slots, budget, diet, allergens and the allergen-safe recipes. `AiService` sends it to the `ai` Edge Function, which filters the recipes again, asks Gemini, and checks that every pick is a real recipe for a real slot. The app then checks the picks once more before showing the plan. If anything goes wrong, the planner uses its built-in picks and tells you so.

Allergens are a hard rule everywhere: recipe lists, planner suggestions, the assistant, cooking mode and the AI function all exclude recipes with a selected allergen.

Run `flutter analyze` and `flutter test` to check the code and the logic tests. See [Commands and Testing](#7-commands-and-testing).

---

## 6. Dependencies

All of these are installed for you by `flutter pub get`. You do not need to install them one by one. Versions below are the ones locked in `pubspec.lock`.

> Tip: commit `pubspec.lock` so everyone on the team gets the same versions.

### App dependencies (used by the app)

| Package | Version | What it does |
|---|---|---|
| `flutter_riverpod` | 3.5.0 | State management. |
| `go_router` | 18.1.4 | Screens and navigation. |
| `supabase_flutter` | 2.18.3 | Connects to Supabase for sign-in and the AI function. |
| `google_sign_in` | 7.2.0 | The Google account picker for sign-in. |
| `crypto` | 3.0.8 | Hashes the one-time value (nonce) that secures Google sign-in. |
| `fl_chart` | 1.3.1 | The 4-week budget chart. |
| `google_fonts` | 9.0.0 | Loads the bundled Urbanist font (no download at runtime). |
| `share_plus` | 13.3.1 | Shares the grocery list. |
| `wakelock_plus` | 1.8.2 | Keeps the screen on in cooking mode. |
| `cupertino_icons` | 1.0.9 | Extra icons. |

### Developer dependencies (used only to build and test)

| Package | Version | What it does |
|---|---|---|
| `flutter_test` | from the Flutter SDK | Unit and widget tests. |
| `flutter_lints` | 6.0.0 | Code-style checks used by `flutter analyze`. |

### Backend services (not installed with `flutter pub get`)

| Service | Used for | Where it is set up |
|---|---|---|
| Supabase project | Sign-in, database, Edge Function | `config/supabase.json`, `supabase/` |
| Google OAuth clients | "Continue with Google" | Google Cloud Console and the Supabase Google provider |
| Google Gemini API | AI week planning and chat | `GEMINI_API_KEY` secret on the Edge Function. Optional `GEMINI_MODEL` secret to choose the model. |
| Deno | Running the Edge Function tests | <https://deno.com> |

---

## 7. Commands and Testing

| Command | What it does |
|---|---|
| `flutter pub get` | Installs all dependencies. |
| `flutter run` | Runs the app on sample data with sign-in off. |
| `flutter run --dart-define-from-file=config/supabase.json` | Runs the app with Google sign-in and AI. |
| `flutter analyze` | Checks the code for errors and style problems. Keep it clean. |
| `flutter test` | Runs all app tests. They run on sample data and need no internet. |
| `flutter test test/grocery_merger_test.dart` | Runs one test file (swap in any file name from `test/`). |
| `flutter test tool/export_seed_test.dart` | Regenerates `supabase/seed.sql` from the app's recipes. |
| `flutter build apk --release` | Builds an installable APK. |
| `deno test supabase/functions/ai/logic_test.ts` | Runs the AI function's logic tests. |

**To check that the project works, run:**

```bash
flutter analyze
flutter test
deno test supabase/functions/ai/logic_test.ts
```

- **`flutter analyze`** reports errors and warnings in the Dart code.
- **`flutter test`** covers the app's core logic and screens: sign-in, onboarding and settings, the planner and plan setup, recipes and portion scaling, cooking mode, the grocery list and merger, the budget, the AI assistant and the shared widgets.
- **`deno test`** covers the AI function's request checks, prompt building and reply checks, including the allergen rules.

---

## 8. Troubleshooting

| Problem | Fix |
|---|---|
| `flutter pub get` or `flutter run` says the Dart SDK version is too old | Your Flutter is too old. Run `flutter upgrade` and check that `flutter --version` shows Dart 3.13.5 or newer. |
| The Android build fails with a Java error | The Android project needs **JDK 17**. Install it and run `flutter doctor -v` to check which JDK Flutter uses. |
| The app opens straight to Home with no sign-in screen | No Supabase settings were passed, so the app is on sample data. Run it with `flutter run --dart-define-from-file=config/supabase.json`. |
| "Google sign-in isn't set up for this version of the app yet." | The build has no Supabase or Google settings. Check that `config/supabase.json` exists and has all three values, and that you ran the app with `--dart-define-from-file`. |
| "Couldn't sign in. Please try again." | Check that `GOOGLE_WEB_CLIENT_ID` is a **Web application** client ID that is also set in Supabase's Google provider, and that an **Android** OAuth client exists for `com.hapagplan.hapag_plan` with the SHA-1 of the key you build with. |
| "Can't reach the internet." | Connect to Wi-Fi or mobile data and try again. Sign-in and AI need an internet connection. |
| "Couldn't reach the AI, so these are HapagPlan's built-in picks." | The AI function could not answer. Check that you are signed in, that the `ai` function is deployed (`supabase functions deploy ai`), that the `GEMINI_API_KEY` secret is set, and that you have not hit your Gemini quota. The built-in picks still work. |
| My plan, profile and favourites are gone after restarting the app | Expected for now. User data is kept in memory only and is not saved yet. See [Known Limitations](#11-known-limitations-and-future-improvements). |
| A recipe I expect is missing | It probably contains one of your allergens. Check **Settings → Allergies**. Recipes with a selected allergen are always hidden. |
| A recipe photo is missing after adding a recipe | The photo file must be in `assets/images/recipes/` and named after the recipe id, like `chicken_adobo.jpg`. Stop and run the app again (a hot reload does not pick up new assets). |
| `flutter test tool/export_seed_test.dart` changed `supabase/seed.sql` | That is what it should do. Run the new file in Supabase to update the catalog. The seed is safe to run again. |
| `deno test` says Deno is not found | Install Deno from <https://deno.com>, then open a new terminal. |

---

## 9. Privacy and Internet Use

HapagPlan asks Android for one permission: **internet access**. It does not use your camera, microphone, contacts or location.

**Stays on your phone:**
- Your profile, meal plan, grocery ticks, favourites and chat. These are kept in the app's memory only for now and are cleared when the app closes, when you sign out, or when you tap **Reset app data**.
- The recipes, photos and fonts. They are bundled inside the app.

**Needs the internet:**
- **Google sign-in** through Supabase Auth. Supabase receives your Google account's basic profile (name, email and photo) to create your account. Your sign-in session is kept on the phone so you stay signed in.
- **AI planning and chat.** When you use them, the app sends only what the AI needs: the recipes it may choose from, your slots and budget, your diet tags, allergens and portions, and the text of your chat messages. It **never sends your name or email**. The request goes to HapagPlan's own Edge Function, which calls Google Gemini. The Gemini API key lives only on the server, and requests are sent with Gemini's storage turned off.

**Safety notes:**
- Allergen filtering is a helper, not a medical guarantee. Always check ingredient labels if you have a serious allergy.
- Costs are rough estimates and are always shown as "approx. ₱".
- Recipe photos come from Wikimedia Commons and are credited in the app under **Settings → About and disclaimers → Photo credits**.

---

## 10. Project Structure

```
HapagPlan/
├── lib/
│   ├── main.dart                   # App entry: fonts, optional Supabase setup, router
│   ├── app/                        # Router, routes, bottom-bar shell, AI provider, reset
│   ├── core/
│   │   ├── config/                 # Build-time settings (Env)
│   │   ├── constants/              # App version, grocery sections
│   │   ├── theme/                  # Colours, spacing, Material 3 theme
│   │   ├── utils/                  # Portion scaler, grocery merger, budget range, formatters
│   │   ├── services/               # Share and keep-screen-on helpers
│   │   └── widgets/                # Shared widgets (cards, chips, steppers, logo...)
│   ├── data/
│   │   ├── models/                 # Recipe, meal plan, grocery item, user profile, enums
│   │   ├── mock/                   # Sample recipes, plan, budget history, photo credits
│   │   └── ai/                     # AiService interface and Gemini-backed client
│   └── features/                   # One folder per feature
│       ├── onboarding/  auth/  home/  planner/  recipes/
│       └── cooking/  grocery/  budget/  assistant/  settings/
├── supabase/
│   ├── migrations/                 # Database schema and row-level security
│   ├── seed.sql                    # Recipe catalog (generated, do not edit)
│   └── functions/ai/               # Gemini Edge Function, its logic and tests
├── test/                           # App tests (flutter test)
├── tool/                           # export_seed_test.dart (writes supabase/seed.sql)
├── config/                         # supabase.example.json (copy to supabase.json)
├── assets/images/                  # App logo and recipe photos
├── google_fonts/                   # Urbanist font files and licence
├── design/                         # UI reference design and app icon
├── android/                        # Generated Android project
├── pubspec.yaml                    # Dependencies and assets
└── analysis_options.yaml           # Lint rules
```

All colours come from `lib/core/theme/app_colors.dart`, not from values hard-coded in widgets. The route `/gallery` is a temporary developer page that shows the shared widgets.

---

## 11. Known Limitations and Future Improvements

### Known Limitations

- **User data is not saved yet:** Your profile, plan, grocery ticks, favourites and chat history live in memory and reset when the app restarts. The database schema and sync rules are written (`supabase/migrations`), but the app does not read or write those tables yet.
- **Small, bundled recipe catalog:** There are 10 Filipino recipes, built into the app. The app does not load recipes from Supabase yet.
- **Sample budget history:** The "Last 4 weeks" chart uses sample numbers for the three earlier weeks. Only the current week comes from your plan.
- **Estimates only:** Costs are rough per-serving estimates, not live market prices, so they will differ from your real grocery bill.
- **AI needs the internet and a signed-in account:** Without them, HapagPlan uses its built-in picks, which are simpler. AI answers depend on Google Gemini's availability and quota.
- **Android only, test builds only:** There is no iOS version, and release builds are signed with the debug key, so they are not ready for the Play Store.
- **Placeholder features:** The Home notification bell has no notifications yet.

### Future Improvements

- **Save and sync data:** Keep plans, grocery ticks and favourites on the phone and sync them with Supabase, using the rules already in the schema.
- **A bigger catalog from the server:** Load many more recipes from Supabase, including regional dishes and more dietary options.
- **Better cost estimates:** Use regularly updated local prices, or let users set their own prices for ingredients.
- **Real budget history:** Record each week's actual plan so the chart shows your own history.
- **Proper release setup:** Add a release signing key and publish to the Play Store, and consider an iOS version.

---

## 12. Academic Context

HapagPlan was developed for academic use in **Application Development and Emerging Technologies (IT 331)** at **Batangas State University, The National Engineering University – Alangilan Campus**.

- **Professor:** Prof. Jhon Glenn Manalo
- **Term:** 1st Semester, Academic Year 2026–2027

### Credits

- Recipe photos are from Wikimedia Commons, each credited to its author under its own licence. See **Settings → About and disclaimers → Photo credits** in the app, or `lib/data/mock/recipe_photo_credits.dart`.
- The [Urbanist](https://github.com/coreyhu/Urbanist) font is licensed under the SIL Open Font License (`google_fonts/OFL.txt`).
