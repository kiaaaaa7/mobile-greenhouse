import 'dart:async';

import 'package:flutter/services.dart';

/// Haptics are optional feedback. Failures are ignored because some devices
/// and desktop targets do not expose a vibration motor.
void tapHaptic() {
  unawaited(HapticFeedback.selectionClick().catchError((_) {}));
}

void toggleHaptic() {
  unawaited(HapticFeedback.lightImpact().catchError((_) {}));
}
