import 'package:flutter/services.dart';

/// 应用版本与外部链接配置。
class AppInfo {
  const AppInfo._();

  static const String appName = '记账鸭';
  static const String appEnglishName = 'DuckCount';
  static const String version = '1.1.0';
  static const String versionLabel = 'v1.1.0';
  static const String githubUrl = 'https://github.com/Project-Yi';
  static const String iconAssetPath = 'assets/icon/app_icon.png';

  static const MethodChannel _browserChannel = MethodChannel(
    'com.duckcount.duck_count/browser',
  );

  /// 通过原生 Intent 拉起系统浏览器打开指定链接。
  static Future<bool> openExternalUrl(String url) async {
    try {
      final result = await _browserChannel.invokeMethod<bool>(
        'openUrl',
        <String, dynamic>{'url': url},
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
