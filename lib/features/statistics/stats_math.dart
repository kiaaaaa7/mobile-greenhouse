
import '../../core/sensors.dart';
import '../../data/models.dart';

// ============================================================
// CHART SAMPLE
// ============================================================

class ChartSample {
  const ChartSample({
    required this.time,
    required this.value,
  });

  final DateTime time;
  final double value;
}

// ============================================================
// METRIC SUMMARY
// ============================================================

class MetricSummary {
  const MetricSummary({
    required this.min,
    required this.max,
    required this.average,
    required this.count,
  });

  final double min;
  final double max;
  final double average;
  final int count;
}

// ============================================================
// STATISTICS MATH
// ============================================================

abstract final class StatsMath {
  // ==========================================================
  // FILTER AND SORT VALID READINGS
  // ==========================================================

  static List<SensorReading> _validReadings(
      List<SensorReading> readings,
      SensorSpec spec,
      ) {
    final result = readings.where((reading) {
      return reading.valueOf(spec.kind).isFinite;
    }).toList();

    // Ensure chronological order:
    // oldest reading first, newest reading last.
    result.sort(
          (a, b) => a.timestamp.compareTo(b.timestamp),
    );

    return result;
  }

  // ==========================================================
  // SUMMARIZE SENSOR DATA
  // ==========================================================

  static MetricSummary? summarize(
      List<SensorReading> readings,
      SensorSpec spec,
      ) {
    if (readings.isEmpty) return null;

    final validReadings = _validReadings(
      readings,
      spec,
    );

    if (validReadings.isEmpty) return null;

    var min = double.infinity;
    var max = double.negativeInfinity;
    var total = 0.0;

    for (final reading in validReadings) {
      final value = reading.valueOf(spec.kind);

      if (value < min) min = value;
      if (value > max) max = value;

      total += value;
    }

    return MetricSummary(
      min: min,
      max: max,
      average: total / validReadings.length,
      count: validReadings.length,
    );
  }

  // ==========================================================
  // GENERATE CHART SAMPLES
  //
  // Buckets the series so the chart does not draw hundreds
  // of unnecessary points.
  //
  // Each bucket keeps:
  // - Midpoint timestamp
  // - Mean sensor value
  // ==========================================================

  static List<ChartSample> samples(
      List<SensorReading> readings,
      SensorSpec spec, {
        int maxPoints = 72,
      }) {
    if (readings.isEmpty) return const [];

    final validReadings = _validReadings(
      readings,
      spec,
    );

    if (validReadings.isEmpty) return const [];

    // maxPoints must always be at least 1.
    final effectiveMaxPoints = maxPoints < 1
        ? 1
        : maxPoints;

    // Determine how many readings belong to each bucket.
    final bucketSize =
    (validReadings.length / effectiveMaxPoints).ceil();

    // --------------------------------------------------------
    // NO AGGREGATION REQUIRED
    // --------------------------------------------------------

    if (bucketSize == 1) {
      return [
        for (final reading in validReadings)
          ChartSample(
            time: reading.timestamp,
            value: reading.valueOf(spec.kind),
          ),
      ];
    }

    // --------------------------------------------------------
    // AGGREGATE READINGS INTO BUCKETS
    // --------------------------------------------------------

    final result = <ChartSample>[];

    for (
    var start = 0;
    start < validReadings.length;
    start += bucketSize
    ) {
      final candidateEnd = start + bucketSize;

      final end = candidateEnd < validReadings.length
          ? candidateEnd
          : validReadings.length;

      var total = 0.0;

      for (var index = start; index < end; index++) {
        total += validReadings[index].valueOf(spec.kind);
      }

      final first = validReadings[start].timestamp;
      final last = validReadings[end - 1].timestamp;

      // Calculate the midpoint of the bucket's time range.
      final midpoint = first.add(
        Duration(
          milliseconds:
          last.difference(first).inMilliseconds ~/ 2,
        ),
      );

      result.add(
        ChartSample(
          time: midpoint,
          value: total / (end - start),
        ),
      );
    }

    return result;
  }
}
