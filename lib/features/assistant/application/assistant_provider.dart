import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/ai_provider.dart';
import '../../../data/ai/ai_service.dart';
import '../../../data/mock/mock_providers.dart';
import 'mock_assistant.dart';

enum ChatRole { user, assistant }

/// One chat bubble. Assistant messages may carry recipes to show as cards.
@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    this.recipeIds = const [],
  });

  final int id;
  final ChatRole role;
  final String text;
  final List<String> recipeIds;
}

@immutable
class AssistantState {
  const AssistantState({this.messages = const [], this.isReplying = false});

  final List<ChatMessage> messages;

  /// True while the assistant is thinking.
  final bool isReplying;

  AssistantState copyWith({List<ChatMessage>? messages, bool? isReplying}) {
    return AssistantState(
      messages: messages ?? this.messages,
      isReplying: isReplying ?? this.isReplying,
    );
  }
}

/// How long the built-in assistant takes to answer. Tests can override it.
final assistantReplyDelayProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 1),
);

/// Shown before a built-in reply when the AI couldn't be reached.
const assistantFallbackPrefix =
    'I couldn’t reach the AI just now. Here’s a built-in suggestion: ';

/// The chat, kept while the app runs so switching tabs doesn't lose it.
final assistantProvider = NotifierProvider<AssistantNotifier, AssistantState>(
  AssistantNotifier.new,
);

class AssistantNotifier extends Notifier<AssistantState> {
  static const _historyTurns = 10;

  Timer? _pending;
  int _nextId = 0;

  /// Bumped by [clear], so a late AI reply for an old chat is dropped.
  int _chatVersion = 0;

  @override
  AssistantState build() {
    ref.onDispose(() {
      _pending?.cancel();
      _chatVersion++;
    });
    return const AssistantState();
  }

  /// Adds the user's [text] and starts the reply. Returns false for blank
  /// text or while a reply is pending.
  bool send(String text) {
    final prompt = text.trim();
    if (prompt.isEmpty || state.isReplying) return false;

    final history = [
      for (final m
          in state.messages.reversed.take(_historyTurns).toList().reversed)
        (fromUser: m.role == ChatRole.user, text: m.text),
    ];
    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(id: _nextId++, role: ChatRole.user, text: prompt),
      ],
      isReplying: true,
    );

    final ai = ref.read(aiServiceProvider);
    if (ai == null) {
      _pending = Timer(ref.read(assistantReplyDelayProvider), () {
        final reply = _builtInReply(prompt);
        _addReply(reply.text, reply.recipeIds);
      });
    } else {
      unawaited(_askAi(ai, prompt, history));
    }
    return true;
  }

  Future<void> _askAi(
    AiService ai,
    String prompt,
    List<AiChatTurn> history,
  ) async {
    final version = _chatVersion;
    final profile = ref.read(userProfileProvider);
    AiChatReply reply;
    try {
      reply = await ai.chat(
        AiChatRequest(
          message: prompt,
          history: history,
          portions: profile.householdSize,
          dietTags: profile.dietTags,
          allergens: profile.allergens,
          recipes: ref.read(safeRecipesProvider),
        ),
      );
    } on AiUnavailable {
      if (version != _chatVersion) return;
      final builtIn = _builtInReply(prompt);
      reply = (
        text: '$assistantFallbackPrefix${builtIn.text}',
        recipeIds: builtIn.recipeIds,
      );
    }
    if (version != _chatVersion) return;
    // Cards are only for recipes the user can eat. The chat cards also
    // re-check, in case allergies change later.
    final safeIds = {for (final r in ref.read(safeRecipesProvider)) r.id};
    _addReply(reply.text, [
      for (final id in reply.recipeIds.toSet())
        if (safeIds.contains(id)) id,
    ]);
  }

  AssistantReply _builtInReply(String prompt) => mockAssistantReply(
    prompt: prompt,
    safe: ref.read(safeRecipesProvider),
    profile: ref.read(userProfileProvider),
    plan: ref.read(mealPlanProvider),
    recipeById: (id) => ref.read(recipeByIdProvider(id)),
  );

  void _addReply(String text, List<String> recipeIds) {
    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(
          id: _nextId++,
          role: ChatRole.assistant,
          text: text,
          recipeIds: recipeIds,
        ),
      ],
      isReplying: false,
    );
  }

  /// Starts a new chat.
  void clear() {
    _pending?.cancel();
    _chatVersion++;
    state = const AssistantState();
  }
}
