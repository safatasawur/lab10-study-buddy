
import 'package:flutter/foundation.dart';

import 'chat_backend.dart';
import 'cost_meter.dart';

// Defines the three types of chat messages.
enum Role { user, assistant, tool }

// Represents one message in the conversation.
class ChatMessage {
  ChatMessage(this.role, this.text);

  final Role role;
  String text;
}

// Defines the function type used by our tools.
typedef ToolFunction = Map<String, Object?> Function(
  Map<String, Object?> args,
);

// Manages the chat conversation and AI responses.
class ChatViewModel extends ChangeNotifier {
  // Constructor: receives the backend, cost meter and available tools.
  ChatViewModel({
    required this.backend,
    required this.meter,
    required this.tools,
  });

  // Backend used to communicate with the AI.
  final ChatBackend backend;

  // Tracks the number of tokens and estimated cost.
  final CostMeter meter;

  // Stores the available tools.
  final Map<String, ToolFunction> tools;

  // Maximum number of tools allowed in one message.
  static const maxToolCalls = 3;

  // Stores all chat messages.
  final List<ChatMessage> messages = [];

  // Indicates whether the assistant is processing a request.
  bool busy = false;

  // Stores an error message when something goes wrong.
  String? error;

  // Sends a message and processes the AI response.
  Future<void> send(String text) async {

    // Ignore empty messages and requests while already busy.
    if (text.trim().isEmpty || busy) {
      return;
    }

    // Remove unnecessary spaces from the user's message.
    final userText = text.trim();

    // Add the user's message to the conversation.
    messages.add(ChatMessage(Role.user, userText));

    // Add an empty assistant message for streaming.
    final assistantMessage = ChatMessage(Role.assistant, '');

    messages.add(assistantMessage);

    // Set the application to busy state.
    busy = true;

    // Clear any previous error.
    error = null;

    // Update the user interface.
    notifyListeners();

    // Count how many tool calls have occurred.
    var toolCalls = 0;

    // Tracks whether the tool-limit error was already sent.
    var toolLimitSent = false;

    // Processes the stream of events from the backend.
    Future<void> consume(Stream<ChatEvent> events) async {

      // Listen to each event as it arrives.
      await for (final event in events) {

        // Check the type of event received.
        switch (event) {

          // Handle a piece of streamed assistant text.
          case TextChunk(:final text):

            // Append the new text to the same assistant message.
            assistantMessage.text += text;

            // Update the interface with the new text.
            notifyListeners();

          // Handle token usage information.
          case Usage(:final promptTokens, :final outputTokens):

            // Add the reported token usage to the cost meter.
            meter.add(Usage(promptTokens, outputTokens));

            // Update the interface to show the latest cost.
            notifyListeners();

          // Handle a request from the AI to use a tool.
          case ToolCall(:final name, :final args):

            // If the tool limit was already reached and reported,
            // another tool request is treated as an error.
            if (toolLimitSent) {
              throw StateError('Tool limit exceeded');
            }

            // Increase the number of tool calls.
            toolCalls++;

            // Add a tool message immediately before the assistant message.
            messages.insert(
              messages.length - 1,
              ChatMessage(Role.tool, 'Using $name…'),
            );

            // Update the interface to display the tool message.
            notifyListeners();

            // Prepare the result of the tool call.
            Map<String, Object?> result;

            // Check whether the maximum number of tool calls was reached.
            if (toolCalls > maxToolCalls) {

              // Do not execute any more tools.
              result = {'error': 'tool limit reached'};

              // Remember that the limit error has been sent.
              toolLimitSent = true;

            } else {

              // Find the requested tool.
              final tool = tools[name];

              // Execute the tool if it exists.
              if (tool == null) {

                // Return an error for an unknown tool.
                result = {'error': 'unknown tool'};

              } else {

                // Run the tool with the arguments supplied by the AI.
                result = tool(args);
              }
            }

            // Send the tool result back to the AI and continue streaming.
            await consume(backend.sendToolResult(name, result));
        }
      }
    }

    try {

      // Send the user's message to the backend and process its response.
      await consume(backend.send(userText));

    } catch (e) {

      // Display a friendly error instead of exposing technical details.
      error = 'The assistant is not available. Try again.';

    } finally {

      // Reset the busy state even if an error occurs.
      busy = false;

      // Notify the interface that processing has finished.
      notifyListeners();
    }
  }
}
