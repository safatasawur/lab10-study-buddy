/// What a chat backend can emit while it answers. Given.
sealed class ChatEvent {
  const ChatEvent();
}

/// A piece of the answer text (streaming: many small chunks).
class TextChunk extends ChatEvent {
  const TextChunk(this.text);
  final String text;
}

/// The model wants the app to run a tool (function calling).
class ToolCall extends ChatEvent {
  const ToolCall(this.name, this.args);
  final String name;
  final Map<String, Object?> args;
}

/// Token usage of one model response (the backend reports it once per response,
/// even if the API repeats cumulative numbers on every streamed chunk).
class Usage extends ChatEvent {
  const Usage(this.promptTokens, this.outputTokens);
  final int promptTokens;
  final int outputTokens;
}

/// A language-model chat, hidden behind an interface so that the app can be tested
/// (and can run offline) with a fake. Given.
abstract interface class ChatBackend {
  /// Sends a user message; the answer arrives as a stream of events.
  Stream<ChatEvent> send(String text);

  /// Sends the result of a tool call back to the model; the answer continues.
  Stream<ChatEvent> sendToolResult(String name, Map<String, Object?> result);
}
