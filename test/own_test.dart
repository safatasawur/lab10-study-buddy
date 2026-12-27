// Your own tests (at least 2, besides the example). They must test real code.
// Ideas: the offline demo (FakeBackend.demo()) answers with the tool; two messages keep both answers;
// a Usage event without text; findCourse with lower-case letters and spaces inside the code.
import 'package:flutter_test/flutter_test.dart';
import 'package:lab10_study_buddy/chat/cost_meter.dart';

void main() {
  test('example: an empty meter costs nothing', () {
    expect(CostMeter(usdPerMillionInput: 1, usdPerMillionOutput: 1).costUsd, 0);
  });

  // TODO: your tests
}
