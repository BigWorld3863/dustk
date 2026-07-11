import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class HomeWidgetPinRequest {
  const HomeWidgetPinRequest();

  static const _channel = MethodChannel('dustk/home_widget_pin');

  Future<bool> requestPin() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }

    try {
      return await _channel.invokeMethod<bool>('requestPinWidget') ?? false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
