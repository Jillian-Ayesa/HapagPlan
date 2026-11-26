import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/env.dart';
import '../features/auth/application/auth_provider.dart';
import '../data/ai/ai_service.dart';
import '../data/ai/gemini_ai_service.dart';

/// Real AI when Supabase is set up and someone is signed in; null means
/// "use HapagPlan's built-in picks". Tests can override it.
final aiServiceProvider = Provider<AiService?>((ref) {
  if (!Env.hasSupabase) return null;
  if (ref.watch(authUserProvider) == null) return null;
  return GeminiAiService(Supabase.instance.client.functions);
});
