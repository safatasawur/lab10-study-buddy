// Lab 10 - provided tests. Do not change this file: the TAs grade with the original.
// No real model is called: FakeBackend plays scripted answers.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab10_study_buddy/chat/chat_backend.dart';
import 'package:lab10_study_buddy/chat/chat_view_model.dart';
import 'package:lab10_study_buddy/chat/cost_meter.dart';
import 'package:lab10_study_buddy/chat/fake_backend.dart';
import 'package:lab10_study_buddy/tools/course_tool.dart';

const catalog = [
  Course(code: 'COMP205', title: 'Mobile Programming', time: 'Mon 10:00', room: 'B238'),
  Course(code: 'MATH201', title: 'Statistics', time: 'Wed 14:00', room: 'B110'),
];

ChatViewModel vmWith(FakeBackend b, {Map<String, ToolFunction>? tools}) => ChatViewModel(
      backend: b,
      meter: CostMeter(usdPerMillionInput: 0.30, usdPerMillionOutput: 2.50),
      tools: tools ?? {'find_course': (args) => findCourse(args, catalog)},
    );

void main() {
  group('Part 1 - CostMeter', () {
    test('adds usage events', () {
      final m = CostMeter(usdPerMillionInput: 1, usdPerMillionOutput: 2)
        ..add(const Usage(100, 20))
        ..add(const Usage(50, 5));
      expect((m.inputTokens, m.outputTokens), (150, 25));
    });

    test('cost at paid prices', () {
      final m = CostMeter(usdPerMillionInput: 0.30, usdPerMillionOutput: 2.50)..add(const Usage(1000000, 200000));
      expect(m.costUsd, closeTo(0.30 + 0.50, 1e-12));
    });

    test('summary for the screen', () {
      final m = CostMeter(usdPerMillionInput: 0.30, usdPerMillionOutput: 2.50)..add(const Usage(1200, 300));
      expect(m.summary(), 'in 1200 · out 300 · ≈ \$0.0011');
      expect(CostMeter(usdPerMillionInput: 1, usdPerMillionOutput: 1).summary(), 'in 0 · out 0 · ≈ \$0.0000');
    });
  });

  group('Part 2 - findCourse', () {
    test('finds a course and returns its details', () {
      expect(findCourse({'code': 'COMP205'}, catalog),
          {'found': true, 'code': 'COMP205', 'title': 'Mobile Programming', 'time': 'Mon 10:00', 'room': 'B238'});
    });

    test('normalises spaces and case', () {
      expect(findCourse({'code': ' math 201 '}, catalog)['room'], 'B110');
    });

    test('unknown course', () {
      expect(findCourse({'code': 'PHYS999'}, catalog), {'found': false, 'error': 'unknown course'});
    });

    test('missing, empty or non-text code', () {
      for (final args in [<String, Object?>{}, {'code': ''}, {'code': 205}]) {
        expect(findCourse(args, catalog), {'found': false, 'error': 'missing code'});
      }
    });

    test('the catalogue in assets/courses.json parses and contains COMP205', () {
      final list = [
        for (final c in jsonDecode(File('assets/courses.json').readAsStringSync()) as List)
          Course.fromJson(c as Map<String, dynamic>),
      ];
      expect(list.map((c) => c.code), contains('COMP205'));
    });
  });

  group('Part 3 - ChatViewModel', () {
    test('streams the chunks into ONE assistant message and records usage', () async {
      final b = FakeBackend([
        [const TextChunk('Hel'), const TextChunk('lo!'), const Usage(10, 3)],
      ]);
      final vm = vmWith(b);
      await vm.send('  hi  ');
      expect(b.sentMessages, ['hi']);
      expect(vm.messages.map((m) => (m.role, m.text)), [(Role.user, 'hi'), (Role.assistant, 'Hello!')]);
      expect((vm.meter.inputTokens, vm.meter.outputTokens), (10, 3));
      expect(vm.busy, isFalse);
      expect(vm.error, isNull);
    });

    test('ignores empty input and input while busy', () async {
      final b = FakeBackend([
        [const TextChunk('a')],
        [const TextChunk('b')],
      ]);
      final vm = vmWith(b);
      await vm.send('   ');
      expect(vm.messages, isEmpty);
      final first = vm.send('one');
      expect(vm.busy, isTrue);
      await vm.send('two'); // ignored: busy
      await first;
      expect(b.sentMessages, ['one']);
    });

    test('busy is true while the answer streams', () async {
      final b = FakeBackend([
        [const TextChunk('a'), const TextChunk('b')],
      ]);
      final vm = vmWith(b);
      final seen = <bool>[];
      vm.addListener(() => seen.add(vm.busy));
      await vm.send('x');
      expect(seen.first, isTrue);
      expect(seen.last, isFalse);
    });

    test('a tool call runs the tool, sends the result back, and the answer continues', () async {
      final b = FakeBackend([
        [const ToolCall('find_course', {'code': 'comp205'})],
        [const TextChunk('It is on Mon 10:00 in B238.')],
      ]);
      final vm = vmWith(b);
      await vm.send('When is COMP 205?');
      expect(b.sentToolResults.single.$1, 'find_course');
      expect(b.sentToolResults.single.$2['room'], 'B238');
      expect(vm.messages.last.text, 'It is on Mon 10:00 in B238.');
      expect(vm.messages.where((m) => m.role == Role.tool), hasLength(1));
    });

    test('an unknown tool gets an error result, not a crash', () async {
      final b = FakeBackend([
        [const ToolCall('delete_everything', {})],
        [const TextChunk('Sorry.')],
      ]);
      final vm = vmWith(b);
      await vm.send('x');
      expect(b.sentToolResults.single.$2, {'error': 'unknown tool'});
      expect(vm.error, isNull);
    });

    test('after 3 tool calls in one message, tools are not run any more', () async {
      final b = FakeBackend([
        for (var i = 0; i < 4; i++) [const ToolCall('find_course', {'code': 'COMP205'})],
        [const TextChunk('done')],
      ]);
      var runs = 0;
      final vm = vmWith(b, tools: {
        'find_course': (args) {
          runs++;
          return findCourse(args, catalog);
        },
      });
      await vm.send('loop');
      expect(runs, 3);
      expect(b.sentToolResults.last.$2, {'error': 'tool limit reached'});
    });

    test('a backend error becomes a friendly message and busy ends', () async {
      final b = FakeBackend([])..failWith = Exception('quota');
      final vm = vmWith(b);
      await vm.send('x');
      expect(vm.error, 'The assistant is not available. Try again.');
      expect(vm.busy, isFalse);
    });
  });
}
