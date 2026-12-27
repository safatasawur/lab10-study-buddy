import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../chat/chat_view_model.dart';

/// The chat screen. Given - it uses your ChatViewModel (Part 3) and CostMeter (Part 1).
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.offlineDemo});

  /// True when the app runs with the FakeBackend (no Firebase / no network).
  final bool offlineDemo;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final vm = context.read<ChatViewModel>();
    vm.send(_input.text);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChatViewModel>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Study Buddy')),
      body: Column(
        children: [
          if (widget.offlineDemo)
            MaterialBanner(
              content: const Text('Offline demo - answers come from a mock, not from Gemini'),
              actions: [const SizedBox.shrink()],
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final m in vm.messages)
                  Align(
                    alignment: m.role == Role.user ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(10),
                      constraints: const BoxConstraints(maxWidth: 320),
                      decoration: BoxDecoration(
                        color: switch (m.role) {
                          Role.user => scheme.primaryContainer,
                          Role.assistant => scheme.surfaceContainerHighest,
                          Role.tool => scheme.tertiaryContainer,
                        },
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(m.text.isEmpty ? '…' : m.text,
                          style: m.role == Role.tool ? const TextStyle(fontStyle: FontStyle.italic) : null),
                    ),
                  ),
                if (vm.error != null) Text(vm.error!, style: TextStyle(color: scheme.error)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('Tokens ${vm.meter.summary()} at paid prices',
                style: Theme.of(context).textTheme.bodySmall),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    decoration: const InputDecoration(hintText: 'Ask about a course, e.g. "When is COMP 205?"'),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                IconButton(
                  tooltip: 'Send',
                  onPressed: vm.busy ? null : _send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
