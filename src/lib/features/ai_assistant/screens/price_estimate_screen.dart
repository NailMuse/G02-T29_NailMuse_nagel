// src/lib/features/ai_assistant/screens/price_estimate_screen.dart
// FR-09: AI Price Estimation. Shows a price range for the chosen service
// and the design choices. If the AI is offline, it shows the base price.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../services/ai_service.dart';
import '../../booking/providers/booking_provider.dart';
import '../../design_preferences/providers/design_preferences_provider.dart';
import '../widgets/price_result.dart';

class PriceEstimateScreen extends StatefulWidget {
  const PriceEstimateScreen({super.key});

  @override
  State<PriceEstimateScreen> createState() => _PriceEstimateScreenState();
}

class _PriceEstimateScreenState extends State<PriceEstimateScreen> {
  static const Color burgundy = Color(0xFF5B0015);
  static const Color cream = Color(0xFFF7F2E0);

  PriceStatus _status = PriceStatus.idle;
  PriceEstimate? _estimate;
  String? _error;

  Future<void> _runEstimate() async {
    final service = context.read<BookingProvider>().selectedService;
    if (service == null) return;
    final design = context.read<DesignPreferencesProvider>();
    final ai = context.read<AiService>();

    setState(() {
      _error = null;
      _status = PriceStatus.loading;
    });
    try {
      final result = await ai.estimatePrice(
        PriceRequest(
          serviceName: service.serviceName,
          basePrice: service.servicePrice,
          style: design.selectedStyle,
          colour: design.colourForBooking,
          shape: design.selectedShape,
          notes: design.designNotes,
        ),
      );
      if (!mounted) return;
      setState(() {
        _estimate = result;
        _status = PriceStatus.done;
      });
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _status = PriceStatus.offline;
      });
    }
  }

  Widget _line(String label, String? value) {
    final text = (value == null || value.isEmpty) ? 'Not chosen' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text('$label: $text'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<BookingProvider>().selectedService;
    final design = context.watch<DesignPreferencesProvider>();

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'Price estimate',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: service == null
          ? const Center(child: Text('Please choose a service first.'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service.serviceName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('Base price: ${PriceResult.rm(service.servicePrice)}'),
                        const Divider(),
                        _line('Style', design.selectedStyle),
                        _line('Colour', design.colourForBooking),
                        _line('Shape', design.selectedShape),
                        _line('Notes', design.designNotes),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: burgundy,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                    ),
                    onPressed:
                        _status == PriceStatus.loading ? null : _runEstimate,
                    child: Text(
                      _status == PriceStatus.offline
                          ? 'Retry'
                          : 'Estimate price with AI',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                PriceResult(
                  status: _status,
                  basePrice: service.servicePrice,
                  estimate: _estimate,
                  message: _error,
                ),
              ],
            ),
    );
  }
}
