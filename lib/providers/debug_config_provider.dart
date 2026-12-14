import 'package:flutter/foundation.dart';

/// Isolated debug/demo fault-injection state for demonstrating timeout + Retry.
class DebugConfigProvider extends ChangeNotifier {
  bool _simulateTimeout = false;

  bool get simulateTimeout => _simulateTimeout;

  void setSimulateTimeout(bool value) {
    if (_simulateTimeout == value) return;
    _simulateTimeout = value;
    notifyListeners();
  }
}
