import 'package:flutter_dotenv/flutter_dotenv.dart';

class Environment {
  static bool get production => dotenv.env['PRODUCTION'] == 'true';

  static String get sablepayApiKey => dotenv.env['SABLEPAY_API_KEY'] ?? '';

  static String get sablepayMerchantId =>
      dotenv.env['SABLEPAY_MERCHANT_ID'] ?? '';

  static String get sablepayBaseUrl =>
      dotenv.env['SABLEPAY_BASE_URL'] ?? 'https://sandbox-api.sablepay.io/api/v1/';
}
