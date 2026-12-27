import 'package:flutter/foundation.dart';

import 'chat_backend.dart';
import 'cost_meter.dart';

enum Role { user, assistant, tool }

/// One line in the chat. Given.
class ChatMessage {
  ChatMessage(this.role, this.text);
  final Role role;
  String text;
}

/// A tool the model may call: arguments in, result out. Given.
typedef ToolFunction = Map<String, Object?> Function(Map<String, Object?> args);

/// Part 3: the conversation - streaming text, the tool loop, usage, errors.
class ChatViewModel extends ChangeNotifier {
  ChatViewModel({required this.backend, required this.meter, required this.tools});

  final ChatBackend backend;
  final CostMeter meter;
  final Map<String, ToolFunction> tools;

  /// A safety limit against endless tool loops (Week 10: the agent loop).
  static const maxToolCalls = 3;

  final List<ChatMessage> messages = [];
  bool busy = false;
  String? error;

  /// Sends [text]:
  /// - ignore it if it is empty/whitespace or if [busy]
  /// - add a user message (trimmed) and an EMPTY assistant message; busy = true; error = null;
  ///   notify (before the first await)
  /// - stream the answer: every TextChunk is appended to that assistant message (notify each time);
  ///   Usage goes into the meter; a ToolCall runs the tool (see below)
  /// - on any error: error = 'The assistant is not available. Try again.'
  /// - finally busy = false (notify)
  ///
  /// A ToolCall: add a tool message "Using NAME…" (before the assistant message), run tools[name] with the args (an unknown
  /// name gives {'error': 'unknown tool'}), then stream backend.sendToolResult(name, result)
  /// in the same way (its text also goes into the same assistant message).
  /// After [maxToolCalls] tool calls in one send(), do not run more tools: send
  /// {'error': 'tool limit reached'} instead; a further tool call after that ends send() with the error
  /// (throw inside the try, e.g. a StateError).
  Future<void> send(String text) async {
    // TODO(3) - tip: a local async function consume(Stream<ChatEvent> events) that you call
    // for backend.send(...) and again (recursively) for backend.sendToolResult(...);
    // a switch on the sealed ChatEvent: case TextChunk(:final text): ...
    throw UnimplementedError('send');
  }
}
