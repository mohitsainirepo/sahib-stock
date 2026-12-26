import '../../models/app_models.dart';

class StockCalculator {
  StockCalculator._();

  /// Calculates full containers/bags/drums × unit size + loose remainder.
  static double unitsPlusLoose({
    required double fullUnits,
    required double unitSize,
    required double looseQty,
  }) {
    final total = (fullUnits * unitSize) + looseQty;
    return total < 0 ? 0 : total;
  }

  /// Calculates net weight from gross weight minus tare weight.
  static double grossMinusTare({
    required double grossWeight,
    required double tareWeight,
  }) {
    final net = grossWeight - tareWeight;
    return net < 0 ? 0 : net;
  }

  /// Converts Litres to Kilograms using density (kg/L or g/mL).
  static double litersToKg({
    required double liters,
    required double densityKgPerL,
  }) {
    if (liters <= 0 || densityKgPerL <= 0) return 0;
    return liters * densityKgPerL;
  }

  /// Converts Kilograms to Litres using density (kg/L or g/mL).
  static double kgToLiters({
    required double kg,
    required double densityKgPerL,
  }) {
    if (kg <= 0 || densityKgPerL <= 0) return 0;
    return kg / densityKgPerL;
  }

  /// Calculates bulk tank volume (L) from dip reading (cm) using linear L/cm
  /// or linear interpolation over a calibrated dip chart.
  static double tankDipToLiters({
    required double dipCm,
    required double? litersPerCm,
    required List<DipPoint> dipChart,
    double? maxCapacityL,
  }) {
    if (dipCm <= 0) return 0;

    double result = 0;
    if (dipChart.length >= 2) {
      final sorted = List<DipPoint>.from(dipChart)
        ..sort((a, b) => a.cm.compareTo(b.cm));
      if (dipCm <= sorted.first.cm) {
        final ratio = sorted.first.cm == 0 ? 0.0 : dipCm / sorted.first.cm;
        result = sorted.first.liters * ratio;
      } else if (dipCm >= sorted.last.cm) {
        result = sorted.last.liters;
      } else {
        for (int i = 0; i < sorted.length - 1; i++) {
          final low = sorted[i];
          final high = sorted[i + 1];
          if (dipCm >= low.cm && dipCm <= high.cm) {
            final span = high.cm - low.cm;
            final t = span == 0 ? 0.0 : (dipCm - low.cm) / span;
            result = low.liters + (high.liters - low.liters) * t;
            break;
          }
        }
      }
    } else if (litersPerCm != null && litersPerCm > 0) {
      result = dipCm * litersPerCm;
    }

    if (maxCapacityL != null && maxCapacityL > 0 && result > maxCapacityL) {
      return maxCapacityL;
    }
    return result < 0 ? 0 : result;
  }

  /// Computes variance percentage safely.
  static double variancePercent({
    required double physicalQty,
    required double systemQty,
  }) {
    if (systemQty == 0) {
      return physicalQty == 0 ? 0 : 100;
    }
    return ((physicalQty - systemQty) / systemQty) * 100;
  }
}
