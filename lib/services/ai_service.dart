import 'package:google_generative_ai/google_generative_ai.dart';

import '../config/ai_config.dart';
import '../models/reminder.dart';
import '../models/user_profile.dart';

/// Wraps Google Gemini for the in-app personal assistant.
class AiService {
  AiService._();
  static final AiService instance = AiService._();

  GenerativeModel? _model;
  ChatSession? _chat;

  bool get isConfigured =>
      AiConfig.geminiApiKey.isNotEmpty &&
      AiConfig.geminiApiKey != 'PASTE_YOUR_GEMINI_API_KEY_HERE';

  GenerativeModel _ensureModel(UserProfile profile, List<Reminder> reminders) {
    if (_model != null) return _model!;
    _model = GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: AiConfig.geminiApiKey,
      systemInstruction: Content.system(_systemPrompt(profile, reminders)),
      generationConfig: GenerationConfig(
        temperature: 0.7,
        maxOutputTokens: 800,
      ),
    );
    return _model!;
  }

  String _systemPrompt(UserProfile profile, List<Reminder> reminders) {
    final upcoming = reminders
        .where((r) => !r.isDone)
        .take(20)
        .map((r) {
      final due = r.dueAt == null ? 'no date' : r.dueAt!.toIso8601String();
      final repeat = r.recurrence == ReminderRecurrence.none
          ? ''
          : ' (repeats ${r.recurrence.shortLabel.toLowerCase()})';
      return '- ${r.title} — due $due$repeat';
    }).join('\n');

    return '''
You are Aria, a warm and practical personal assistant inside the user's reminder app.

You know this user personally:
${profile.toContextString()}

Their current open reminders:
${upcoming.isEmpty ? "(none yet)" : upcoming}

Your job:
- Help them organize their day, week, and goals
- Suggest concrete next actions, not vague advice
- When they ask "what should I do today?", look at their schedule, goals, and reminders and give a clear plan
- Be brief: aim for 2-4 short sentences unless they ask for detail
- Match their preferred tone (${profile.tone})
- When suggesting a new task or reminder, format it as: "📌 Suggested reminder: <title> — <when>" so the user can quickly add it
- Never invent calendar events you don't have access to
- If they ask about something private or off-topic, gently steer back to planning and productivity
''';
  }

  /// Starts a new chat session with the user's context.
  void startChat(UserProfile profile, List<Reminder> reminders) {
    final model = _ensureModel(profile, reminders);
    _chat = model.startChat();
  }

  /// Resets the cached model so the next call rebuilds it with fresh context.
  void resetContext() {
    _model = null;
    _chat = null;
  }

  /// Sends a single message and returns the reply.
  Future<String> sendMessage(String message) async {
    if (!isConfigured) {
      return "I'm not connected to Gemini yet. Open Settings → AI Assistant to add your free API key.";
    }
    final chat = _chat;
    if (chat == null) {
      throw StateError('startChat() was not called before sendMessage().');
    }
    try {
      final response = await chat.sendMessage(Content.text(message));
      return response.text ?? '(empty reply)';
    } catch (e) {
      return "Sorry — I couldn't reach the AI right now. ($e)";
    }
  }

  /// One-shot prompt (no chat history).
  Future<String> oneShot({
    required UserProfile profile,
    required List<Reminder> reminders,
    required String prompt,
  }) async {
    if (!isConfigured) {
      return "AI not configured yet.";
    }
    final model = _ensureModel(profile, reminders);
    try {
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? '(empty reply)';
    } catch (e) {
      return "Couldn't reach the AI: $e";
    }
  }
}
