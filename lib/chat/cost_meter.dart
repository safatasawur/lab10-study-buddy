
import 'chat_backend.dart';

/// Counts tokens and calculates the estimated AI cost.
class CostMeter {
  // Constructor: receives the prices for input and output tokens.
  CostMeter({
    required this.usdPerMillionInput,
    required this.usdPerMillionOutput,
  });

  // Price of one million input tokens.
  final double usdPerMillionInput;

  // Price of one million output tokens.
  final double usdPerMillionOutput;

  // Total number of input tokens.
  int inputTokens = 0;

  // Total number of output tokens.
  int outputTokens = 0;

  // Adds token usage from an AI response.
  void add(Usage usage) {
    inputTokens += usage.promptTokens;
    outputTokens += usage.outputTokens;
  }

  // Calculates the total estimated cost.
  double get costUsd {
    final inputCost =
        inputTokens * usdPerMillionInput / 1000000;

    final outputCost =
        outputTokens * usdPerMillionOutput / 1000000;

    return inputCost + outputCost;
  }

  // Returns a readable summary of tokens and cost.
  String summary() {
    return 'in $inputTokens · out $outputTokens · ≈ \$${costUsd.toStringAsFixed(4)}';
  }
}
