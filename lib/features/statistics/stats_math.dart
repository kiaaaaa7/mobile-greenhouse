import 'dart:math' as math;

import '../../core/sensors.dart';
import '../../data/models.dart';

class ChartSample {
  const ChartSample({required this.time, required this.value});

  final DateTime time;
  final double value;
}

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

abstract final class StatsMath {
  static MetricSummary? summarize(
    List<SensorReading> readings,
    SensorSpec spec,
  ) {
    if (readings.isEmpty) return null;
    var min = double.infinity;
    var max = double.negativeInfinity;
    var total = 0.0;
    for (final reading in readings) {
      final value = reading.valueOf(spec.kind);
      if (value < min) min = value;
      if (value > max) max = value;
      total += value;
    }
    return MetricSummary(
      min: min,
      max: max,
      average: total / readings.length,
      count: readings.length,
    );
  }

  /// Buckets the series so the chart never draws hundreds of jittery points.
  /// Each bucket keeps its time midpoint and mean value.
  static List<ChartSample> samples(
    List<SensorReading> readings,
    SensorSpec spec, {
    int maxPoints = 72,
  }) {
    if (readings.isEmpty) return const [];
    final bucket = math.max(1, (readings.length / maxPoints).ceil());
    if (bucket == 1) {
      return [
        for (final reading in readings)
          ChartSample(
            time: reading.timestamp,
            value: reading.valueOf(spec.kind),
          ),
      ];
    }

    final result = <ChartSample>[];
    for (var start = 0; start < readings.length; start += bucket) {
      final end = math.min(start + bucket, readings.length);
      var total = 0.0;
      for (var index = start; index < end; index++) {
        total += readings[index].valueOf(spec.kind);
      }
      final first = readings[start].timestamp;
      final last = readings[end - 1].timestamp;
      result.add(
        ChartSample(
          time: first.add(
            Duration(milliseconds: last.difference(first).inMilliseconds ~/ 2),
          ),
          value: total / (end - start),
        ),
      );
    }
    return result;
  }
}
