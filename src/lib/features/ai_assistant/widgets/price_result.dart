// src/lib/features/ai_assistant/widgets/price_result.dart
// The result area of the FR-09 price estimate screen.
// It shows nothing, a loading spinner, the price range, or the offline text.

import 'package:flutter/material.dart';

import '../../../services/ai_service.dart';

enum PriceStatus { idle, loading, done, offline }

class PriceResult extends StatelessWidget {
  const PriceResult({
    super.key,
    required this.status,
    required this.basePrice,
    this.estimate,
    this.message,
  });

  final PriceStatus status;
  final double basePrice;
  final PriceEstimate? estimate;

  /// Why the AI failed (shown in small text when offline).
  final String? message;

  static String rm(double v) => 'RM ${v.toStringAsFixed(2)}';

  static const TextStyle _big =
      TextStyle(fontSize: 22, fontWeight: FontWeight.bold);

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case PriceStatus.idle:
        return const SizedBox.shrink();
      case PriceStatus.loading:
        return const Center(
          child: Column(
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 8),
              Text('Asking the AI...'),
            ],
          ),
        );
      case PriceStatus.done:
        final e = estimate!;
        return _card([
          const Text('Estimated price'),
          Text('${rm(e.min)} - ${rm(e.max)}', style: _big),
          const SizedBox(height: 8),
          const Text(
            'This is an estimate. The owner confirms the final price.',
            textAlign: TextAlign.center,
          ),
        ]);
      case PriceStatus.offline:
        return _card([
          const Text(
            'AI is offline. Showing the base price.',
            style: TextStyle(color: Colors.orange),
          ),
          Text(rm(basePrice), style: _big),
          const SizedBox(height: 8),
          const Text(
            'You can still book. The owner confirms the final price.',
            textAlign: TextAlign.center,
          ),
          if (message != null && message!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Reason: $message',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ),
        ]);
    }
  }

  Widget _card(List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: children),
      ),
    );
  }
}
