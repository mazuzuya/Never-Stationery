// Frame-time log for test builds only: flutter build apk --profile --dart-define=PERF=true
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

const bool perfLog = bool.fromEnvironment('PERF');

void startPerfLog() {
  if (!perfLog) return;
  final frames = <FrameTiming>[];
  SchedulerBinding.instance.addTimingsCallback((batch) {
    frames.addAll(batch);
    if (frames.length < 300) return;
    String stat(int Function(FrameTiming) of) {
      final v = frames.map(of).toList()..sort();
      double at(double q) => v[((v.length - 1) * q).round()] / 1000;
      return 'avg ${(v.reduce((a, b) => a + b) / v.length / 1000).toStringAsFixed(1)} p95 ${at(0.95).toStringAsFixed(1)} p99 ${at(0.99).toStringAsFixed(1)} max ${at(1).toStringAsFixed(1)}';
    }

    final span = frames.last.timestampInMicroseconds(FramePhase.rasterFinish) - frames.first.timestampInMicroseconds(FramePhase.rasterFinish);
    final slow = frames.where((f) => f.buildDuration.inMicroseconds > 16700 || f.rasterDuration.inMicroseconds > 16700).length;
    // Screen refreshes that came and went without a new picture. Raster time
    // alone misleads: it also counts waiting for the screen.
    var missed = 0;
    for (var i = 1; i < frames.length; i++) {
      final gap = frames[i].timestampInMicroseconds(FramePhase.vsyncStart) - frames[i - 1].timestampInMicroseconds(FramePhase.vsyncStart);
      missed += math.max(0, (gap / 16667).round() - 1);
    }
    debugPrint('[perf] missed $missed | fps ${((frames.length - 1) * 1e6 / span).toStringAsFixed(1)} | ui ${stat((f) => f.buildDuration.inMicroseconds)} | raster ${stat((f) => f.rasterDuration.inMicroseconds)} | slow $slow/${frames.length}');
    frames.clear();
  });
}
