import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/widget_gallery_screen.dart';
import '../data/mock/mock_providers.dart';
import '../features/assistant/presentation/assistant_screen.dart';
import '../features/auth/application/auth_provider.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/budget/presentation/budget_screen.dart';
import '../features/cooking/presentation/cooking_mode_screen.dart';
import '../features/grocery/presentation/grocery_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/onboarding/presentation/budget_setup_screen.dart';
import '../features/onboarding/presentation/diet_setup_screen.dart';
import '../features/onboarding/presentation/profile_setup_screen.dart';
import '../features/onboarding/presentation/splash_screen.dart';
import '../features/planner/presentation/generated_plan_screen.dart';
import '../features/planner/presentation/planner_screen.dart';
import '../features/planner/presentation/plan_setup_screen.dart';
import '../features/planner/presentation/meal_picker_screen.dart';
import '../features/recipes/presentation/recipe_detail_screen.dart';
import '../features/recipes/presentation/recipes_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'app_shell.dart';
import 'routes.dart';
import 'start_route.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run the redirect whenever someone signs in or out.
  final authUser = ValueNotifier<AppUser?>(ref.read(authUserProvider));
  ref.listen(authUserProvider, (_, user) => authUser.value = user);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: authUser,
    redirect: (context, state) {
      final location = state.matchedLocation;
      // The splash picks the start route itself when it's done.
      if (location == AppRoutes.splash) return null;
      if (authUser.value == null) {
        return location == AppRoutes.signIn ? null : AppRoutes.signIn;
      }
      if (location == AppRoutes.signIn) {
        // From the notifier itself: this can run while the auth change
        // is still being delivered, before derived providers update.
        return startRouteFor(
          signedIn: true,
          onboarded: ref.read(savedProfileProvider) != null,
        );
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingProfile,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingDiet,
        builder: (context, state) => const DietSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingBudget,
        builder: (context, state) => const BudgetSetupScreen(),
      ),

      // The five bottom-bar tabs. Each branch keeps its own stack.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
              // Opened from Home, so they live in the Home tab's stack.
              GoRoute(
                path: AppRoutes.budget,
                builder: (context, state) => const BudgetScreen(),
              ),
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.planner,
                builder: (context, state) => const PlannerScreen(),
                routes: [
                  GoRoute(
                    path: 'setup',
                    builder: (context, state) => const PlanSetupScreen(),
                  ),
                  GoRoute(
                    path: 'plan/:id',
                    builder: (context, state) => GeneratedPlanScreen(
                      planId: state.pathParameters['id']!,
                    ),
                  ),
                  GoRoute(
                    path: 'slot/:slotId/pick',
                    builder: (context, state) => MealPickerScreen(
                      slotId: state.pathParameters['slotId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.assistant,
                builder: (context, state) => const AssistantScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.recipes,
                builder: (context, state) => const RecipesScreen(),
                routes: [
                  // Full screen above the shell, so the sticky buttons
                  // aren't covered by the floating nav bar.
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => RecipeDetailScreen(
                      recipeId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.grocery,
                builder: (context, state) => const GroceryScreen(),
              ),
            ],
          ),
        ],
      ),

      // TEMPORARY: shared widget gallery, full screen.
      GoRoute(
        path: AppRoutes.gallery,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const WidgetGalleryScreen(),
      ),

      // Full-screen cooking mode, above the shell (no bottom bar).
      GoRoute(
        path: '/cook/:recipeId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => CookingModeScreen(
          recipeId: state.pathParameters['recipeId']!,
          portions: int.tryParse(state.uri.queryParameters['portions'] ?? ''),
        ),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    authUser.dispose();
  });
  return router;
});
