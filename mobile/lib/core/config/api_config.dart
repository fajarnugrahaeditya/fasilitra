import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String _emulatorBaseUrl = 'http://10.0.2.2:8080/api';

  static const String _webBaseUrl = 'http://127.0.0.1:8080/api';

  static String get baseUrl {
    if (kIsWeb) {
      return _webBaseUrl;
    }

    return _emulatorBaseUrl;
  }

  static const Duration connectTimeout = Duration(seconds: 15);

  static const Duration receiveTimeout = Duration(seconds: 15);
}
