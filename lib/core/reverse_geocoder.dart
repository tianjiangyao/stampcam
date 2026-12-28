import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// 腾讯位置服务「逆地址解析」结果
class ReverseGeoResult {
  final String address; // 完整地址，如 "北京市朝阳区建国路88号"
  final String city; // 省市区简称，如 "北京市朝阳区"
  final String province;
  final String cityName;
  final String district;

  ReverseGeoResult({
    required this.address,
    required this.city,
    required this.province,
    required this.cityName,
    required this.district,
  });

  /// 用于水印显示的地名（优先省市区）
  String get displayName => city.isNotEmpty ? city : address;
}

/// 逆地理编码：经纬度 -> 中文地名。
/// 使用腾讯位置服务 WebService API（需在调用处注入 key）。
class ReverseGeocoder {
  ReverseGeocoder({required this.apiKey});

  final String apiKey;

  static const String _endpoint = 'https://apis.map.qq.com/ws/geocoder/v1/';

  Future<ReverseGeoResult?> reverse(double lat, double lng) async {
    final uri = Uri.parse(_endpoint).replace(queryParameters: {
      'location': '${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}',
      'key': apiKey,
      'get_poi': '0',
    });
    try {
      final resp = await http
          .get(uri, headers: const {'User-Agent': 'StampCam/1.0'})
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) {
        debugPrint('逆地理编码 HTTP ${resp.statusCode}');
        return null;
      }
      final data = json.decode(utf8.decode(resp.bodyBytes)) as Map;
      if (data['status'] != 0) {
        debugPrint('逆地理编码 status=${data['status']} msg=${data['message']}');
        return null;
      }
      final result = data['result'] as Map;
      final addr = result['address']?.toString() ?? '';
      final comp = result['address_component'] as Map? ?? const {};
      final province = comp['province']?.toString() ?? '';
      final city = comp['city']?.toString() ?? '';
      final district = comp['district']?.toString() ?? '';
      final cityName = city.isNotEmpty ? city : province;
      final short = [province, cityName, district]
          .where((e) => e.isNotEmpty)
          .toSet()
          .join(' ');
      return ReverseGeoResult(
        address: addr,
        city: short,
        province: province,
        cityName: cityName,
        district: district,
      );
    } catch (e) {
      debugPrint('逆地理编码失败: $e');
      return null;
    }
  }
}
