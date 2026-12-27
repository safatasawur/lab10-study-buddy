import 'package:firebase_ai/firebase_ai.dart';

import '../tools/course_tool.dart';
import 'chat_backend.dart';

/// The model name. Check the current list in the Firebase AI Logic docs - names change.
const kModel = 'gemini-2.5-flash';

const kSystemPrompt = '''
You are Study Buddy, a helper for COMP 205 students at Abdullah Gul University.
Answer briefly and in plain English. Use the find_course tool for any question about
the time or room of a course; never guess them. If you do not know, say so.
Never ask for personal data such as student numbers or passwords.''';

/// The real backend: Gemini through Firebase AI Logic (Gemini Developer API, free Spark plan). Given.
/// The API key stays in Firebase - it is not in the app.
class GeminiBackend implements ChatBackend {
  GeminiBackend()
      : _chat = FirebaseAI.googleAI()
            .generativeModel(
              model: kModel,
              systemInstruction: Content.system(kSystemPrompt),
              tools: [Tool.functionDeclarations([courseToolDeclaration])],
              generationConfig: GenerationConfig(
                maxOutputTokens: 400,
                temperature: 0.3,
                // No hidden "thinking" tokens: they would count against maxOutputTokens and cost.
                thinkingConfig: ThinkingConfig.withThinkingBudget(0),
              ),
            )
            .startChat();

  final ChatSession _chat;

  /// Tool calls the model asked for in its last turn, and the results collected so far.
  /// The API expects ALL results of one turn together.
  int _pendingCalls = 0;
  final List<FunctionResponse> _results = [];

  @override
  Stream<ChatEvent> send(String text) => _events(_chat.sendMessageStream(Content.text(text)));

  @override
  Stream<ChatEvent> sendToolResult(String name, Map<String, Object?> result) {
    _results.add(FunctionResponse(name, result));
    if (_results.length < _pendingCalls) return const Stream.empty(); // wait for the other results
    final parts = List<FunctionResponse>.of(_results);
    _results.clear();
    _pendingCalls = 0;
    return _events(_chat.sendMessageStream(Content.functionResponses(parts)));
  }

  Stream<ChatEvent> _events(Stream<GenerateContentResponse> responses) async* {
    UsageMetadata? last; // usage often comes on every chunk, cumulative: keep the LAST one
    final calls = <FunctionCall>[];
    await for (final r in responses) {
      final text = r.text;
      if (text != null && text.isNotEmpty) yield TextChunk(text);
      calls.addAll(r.functionCalls);
      last = r.usageMetadata ?? last;
    }
    if (last != null) {
      yield Usage(last.promptTokenCount ?? 0, (last.candidatesTokenCount ?? 0) + (last.thoughtsTokenCount ?? 0));
    }
    _pendingCalls = calls.length;
    for (final call in calls) {
      yield ToolCall(call.name, call.args);
    }
  }
}
