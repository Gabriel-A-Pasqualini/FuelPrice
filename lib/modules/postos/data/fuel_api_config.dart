import 'package:flutter/foundation.dart';

/// URL do backend FuelPriceApi.
///
/// Defina com `--dart-define=API_BASE_URL=http://192.168.0.10:8080` (celular físico na mesma rede).
/// Padrões: emulador Android -> 10.0.2.2 (localhost da máquina), demais plataformas -> localhost.
class FuelApiConfig {
  static const String _fromEnvironment = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_fromEnvironment.isNotEmpty) return _fromEnvironment;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8080';
    return 'http://localhost:8080';
  }

  static const Duration timeout = Duration(seconds: 20);
}
