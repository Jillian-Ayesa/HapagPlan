import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'ai_service.dart';

/// Calls the `ai` Supabase Edge Function, which asks Google Gemini. The
/// Gemini key lives only in the function's secrets.
class GeminiAiService implements AiService {
  GeminiAiService(this._functions);

  final FunctionsClient _functions;

  static const _functionName = 'ai';
  static const _timeout = Duration(seconds: 30);
  static const _maxRecipes = 200;

  @override
  Future<List<AiPick>> planWeek(AiPlanRequest request) async {
    final data = await _invoke({
      'task': 'plan_week',
      'slots': [
        for (final s in request.slots)
          {'day': s.day.name, 'meal_type': s.mealType.name},
      ],
      'budget_min': request.budgetMin,
      'budget_max': request.budgetMax,
      'portions': request.portions,
      'diet_tags': _names(request.dietTags),
      'allergens': _names(request.allergens),
      'recipes': _catalog(request.recipes),
    });
    final picks = data['picks'];
    if (picks is! List) throw const AiUnavailable('bad_reply');
    return [for (final p in picks) ?_pickFrom(p)];
  }

  @override
  Future<AiChatReply> chat(AiChatRequest request) async {
    final data = await _invoke({
      'task': 'chat',
      'message': request.message,
      'history': [
        for (final t in request.history)
          {'role': t.fromUser ? 'user' : 'assistant', 'text': t.text},
      ],
      'portions': request.portions,
      'diet_tags': _names(request.dietTags),
      'allergens': _names(request.allergens),
      'recipes': _catalog(request.recipes),
    });
    final text = data['text'];
    final ids = data['recipe_ids'];
    if (text is! String || text.trim().isEmpty) {
      throw const AiUnavailable('bad_reply');
    }
    return (
      text: text.trim(),
      recipeIds: [
        if (ids is List)
          for (final id in ids)
            if (id is String) id,
      ],
    );
  }

  Future<Map<String, dynamic>> _invoke(Map<String, Object?> body) async {
    try {
      final res = await _functions
          .invoke(_functionName, body: body)
          .timeout(_timeout);
      final data = res.data;
      if (data is Map<String, dynamic>) return data;
      throw const AiUnavailable('bad_reply');
    } on FunctionException catch (e) {
      debugPrint('AI function failed: ${e.status} ${e.details}');
      throw AiUnavailable(e.status == 429 ? 'quota' : 'error_${e.status}');
    } on AiUnavailable {
      rethrow;
    } catch (e) {
      debugPrint('AI function failed: $e');
      throw const AiUnavailable('offline');
    }
  }

  static List<String> _names(Iterable<Enum> values) => [
    for (final v in values) v.name.toLowerCase(),
  ];

  static List<Map<String, Object>> _catalog(List<Recipe> recipes) => [
    for (final r in recipes.take(_maxRecipes))
      {
        'id': r.id,
        'title': r.title,
        'meal_types': _names(r.mealTypes),
        'diet_tags': _names(r.dietTags),
        'allergens': _names(r.allergens),
        'cost_per_serving': r.estCostPerServing,
      },
  ];

  static AiPick? _pickFrom(Object? p) {
    if (p is! Map) return null;
    final day = DayOfWeek.values.asNameMap()[p['day']];
    final mealType = MealType.values.asNameMap()[p['meal_type']];
    final id = p['recipe_id'];
    final reason = p['reason'];
    if (day == null || mealType == null || id is! String) return null;
    return (
      day: day,
      mealType: mealType,
      recipeId: id,
      reason: reason is String ? reason.trim() : '',
    );
  }
}
