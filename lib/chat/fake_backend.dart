import 'chat_backend.dart';

/// A scripted backend: for tests, and as the offline "mock LLM" of the app. Given.
///
/// Each call to send / sendToolResult plays the next script (a list of events).
/// Every received message and tool result is recorded, so tests can check them.
class FakeBackend implements ChatBackend {
  FakeBackend(this.scripts);

  /// The demo answers when the app runs without Firebase.
  factory FakeBackend.demo() => FakeBackend([
        [const ToolCall('find_course', {'code': 'COMP205'})],
        [
          const TextChunk('COMP 205 has its lecture on '),
          const TextChunk('Monday 10:00 in B238 (offline demo answer).'),
          const Usage(120, 18),
        ],
      ]);

  final List<List<ChatEvent>> scripts;
  final List<String> sentMessages = [];
  final List<(String, Map<String, Object?>)> sentToolResults = [];
  int _next = 0;

  /// If set, the next stream fails with this error.
  Object? failWith;

  Stream<ChatEvent> _play() async* {
    final error = failWith;
    if (error != null) {
      failWith = null;
      throw error;
    }
    final script = _next < scripts.length ? scripts[_next++] : const <ChatEvent>[TextChunk('(no more demo answers)')];
    for (final e in script) {
      await Future<void>.delayed(Duration.zero); // like a network: one event at a time
      yield e;
    }
  }

  @override
  Stream<ChatEvent> send(String text) {
    sentMessages.add(text);
    return _play();
  }

  @override
  Stream<ChatEvent> sendToolResult(String name, Map<String, Object?> result) {
    sentToolResults.add((name, result));
    return _play();
  }
}
