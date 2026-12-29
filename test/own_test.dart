
import 'package:flutter_test/flutter_test.dart';
import 'package:lab10_study_buddy/chat/cost_meter.dart';
import 'package:lab10_study_buddy/chat/chat_backend.dart';

void main() {
  test('empty meter costs nothing', () {
    final meter = CostMeter(
      usdPerMillionInput: 1,
      usdPerMillionOutput: 1,
    );

    expect(meter.costUsd, 0);
  });

  test('add counts input and output tokens and calculates cost', () {
    final meter = CostMeter(
      usdPerMillionInput: 2,
      usdPerMillionOutput: 4,
    );

    meter.add(const Usage(1000, 500));
    expect(meter.inputTokens, 1000);
    expect(meter.outputTokens, 500);
    expect(meter.costUsd, 0.004);
  });
}
