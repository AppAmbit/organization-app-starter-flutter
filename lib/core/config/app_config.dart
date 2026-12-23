import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static String _appKeyIos = '';
  static String _appKeyAndroid = '';

  static Future<void> load() async {
    await dotenv.load(fileName: '.env');
    _appKeyIos = dotenv.env['APPAMBIT_APPKEY_IOS']?.trim() ?? '';
    _appKeyAndroid = dotenv.env['APPAMBIT_APPKEY_ANDROID']?.trim() ?? '';
    if (appKey.isEmpty || appKey.startsWith('your-')) {
      throw StateError(
        'AppAmbit app key missing for ${defaultTargetPlatform.name}. '
        'Copy .env.example to .env and set APPAMBIT_APPKEY_IOS / '
        'APPAMBIT_APPKEY_ANDROID.',
      );
    }
  }

  static String get appKey => defaultTargetPlatform == TargetPlatform.iOS
      ? _appKeyIos
      : _appKeyAndroid;
}
