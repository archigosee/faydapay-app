import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';
import '../models/credit_profile.dart';
import '../utils/format.dart';

/// A radial gauge visualization for the FaydaScore.
/// Color-coded arc: Red (high risk) → Orange (moderate) → Green (prime).
class CreditScoreGauge extends StatelessWidget {
  final CreditProfile profile;

  const CreditScoreGauge({super.key, required this.profile});

  Color _getRecommendationColor() {
    switch (profile.recommendation) {
      case 'PRIME_BORROWER':
        return const Color(0xFF2ECC71);
      case 'STANDARD_BORROWER':
        return const Color(0xFFFF9800);
      default:
        return const Color(0xFFE74C3C);
    }
  }

  String _getRecommendationLabel() {
    switch (profile.recommendation) {
      case 'PRIME_BORROWER':
        return '✅ Prime Borrower';
      case 'STANDARD_BORROWER':
        return '⚠️ Standard Borrower';
      default:
        return '❌ High Risk';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SfRadialGauge(
          axes: <RadialAxis>[
            RadialAxis(
              minimum: 300,
              maximum: 850,
              ranges: <GaugeRange>[
                GaugeRange(
                  startValue: 300,
                  endValue: 500,
                  color: Colors.redAccent,
                  startWidth: 10,
                  endWidth: 10,
                ),
                GaugeRange(
                  startValue: 500,
                  endValue: 700,
                  color: Colors.orangeAccent,
                  startWidth: 10,
                  endWidth: 10,
                ),
                GaugeRange(
                  startValue: 700,
                  endValue: 850,
                  color: const Color(0xFF2ECC71),
                  startWidth: 10,
                  endWidth: 10,
                ),
              ],
              pointers: <GaugePointer>[
                NeedlePointer(
                  value: profile.score.toDouble(),
                  enableAnimation: true,
                  needleColor: const Color(0xFF1A4A8E),
                  knobStyle: const KnobStyle(color: Color(0xFF1A4A8E)),
                ),
              ],
              annotations: <GaugeAnnotation>[
                GaugeAnnotation(
                  widget: Text(
                    '${profile.score}',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A4A8E),
                    ),
                  ),
                  angle: 90,
                  positionFactor: 0.5,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Recommendation Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: _getRecommendationColor().withAlpha(30),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _getRecommendationLabel(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _getRecommendationColor(),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Credit Limit Display
        Text(
          'Available Credit Limit',
          style: TextStyle(color: Colors.grey[600], fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text(
          formatEtb(profile.limit),
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: Color(0xFF2ECC71),
          ),
        ),
      ],
    );
  }
}
