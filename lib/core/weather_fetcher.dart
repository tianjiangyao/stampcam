import 'dart:convert';

import 'package:http/http.dart' as http;

/// 免费天气查询（Open-Meteo，无需 key），失败时静默返回 null，不阻塞定位。
class WeatherFetcher {
  static Future<String?> fetch(double lat, double lng) async {
    try {
      final uri = Uri.parse('https://api.open-meteo.com/v1/forecast')
          .replace(queryParameters: {
        'latitude': lat.toStringAsFixed(4),
        'longitude': lng.toStringAsFixed(4),
        'current': 'temperature_2m,weather_code',
        'timezone': 'auto',
      });
      final resp = await http
          .get(uri, headers: const {'User-Agent': 'StampCam/1.0'})
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode != 200) return null;
      final data = json.decode(utf8.decode(resp.bodyBytes)) as Map;
      final cur = data['current'] as Map?;
      if (cur == null || cur['temperature_2m'] == null || cur['weather_code'] is! num) {
        return null;
      }
      final temp = (cur['temperature_2m'] as num).round();
      final code = (cur['weather_code'] as num).toInt();
      return '${_codeToText(code)} $temp°C';
    } catch (_) {
      return null;
    }
  }

  static String _codeToText(int code) => switch (code) {
        0 => '晴',
        1 => '晴间多云',
        2 => '多云',
        3 => '阴',
        45 || 48 => '雾',
        51 || 53 || 55 => '毛毛雨',
        56 || 57 => '冻雨',
        61 => '小雨',
        63 => '中雨',
        65 => '大雨',
        66 || 67 => '冻雨',
        71 => '小雪',
        73 => '中雪',
        75 => '大雪',
        77 => '雪粒',
        80 => '阵雨',
        81 => '强阵雨',
        82 => '暴雨',
        85 || 86 => '阵雪',
        95 => '雷阵雨',
        96 || 99 => '雷暴冰雹',
        _ => '多云',
      };
}
