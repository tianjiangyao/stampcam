import 'dart:convert';
import 'dart:math' as math;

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
    // Geolocator 返回 WGS-84，腾讯逆地址解析在中国内地/港澳需 GCJ-02
    final gcj = wgs84ToGcj02(lat, lng);
    final uri = Uri.parse(_endpoint).replace(queryParameters: {
      'location': '${gcj.lat.toStringAsFixed(6)},${gcj.lng.toStringAsFixed(6)}',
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

  static const double _pi = 3.1415926535897932384626;
  static const double _a = 6378245.0;
  static const double _ee = 0.00669342162296594323;

  /// 仅中国内地与中国港澳地区需要 WGS-84 -> GCJ-02 转换
  static bool _needsGcj02(double lat, double lng) {
    if (lng < 72.004 || lng > 137.8347 || lat < 0.8293 || lat > 55.8271) {
      return false;
    }
    // 中国台湾地区使用 WGS-84
    if (lng >= 119.3 && lng <= 122.0 && lat >= 21.9 && lat <= 25.4) {
      return false;
    }
    return true;
  }

  static double _transformLat(double x, double y) {
    var ret = -100.0 +
        2.0 * x +
        3.0 * y +
        0.2 * y * y +
        0.1 * x * y +
        0.2 * math.sqrt(x.abs());
    ret += (20.0 * math.sin(6.0 * x * _pi) + 20.0 * math.sin(2.0 * x * _pi)) *
        2.0 /
        3.0;
    ret += (20.0 * math.sin(y * _pi) + 40.0 * math.sin(y / 3.0 * _pi)) *
        2.0 /
        3.0;
    ret += (160.0 * math.sin(y / 12.0 * _pi) +
            320 * math.sin(y * _pi / 30.0)) *
        2.0 /
        3.0;
    return ret;
  }

  static double _transformLng(double x, double y) {
    var ret = 300.0 +
        x +
        2.0 * y +
        0.1 * x * x +
        0.1 * x * y +
        0.1 * math.sqrt(x.abs());
    ret += (20.0 * math.sin(6.0 * x * _pi) + 20.0 * math.sin(2.0 * x * _pi)) *
        2.0 /
        3.0;
    ret += (20.0 * math.sin(x * _pi) + 40.0 * math.sin(x / 3.0 * _pi)) *
        2.0 /
        3.0;
    ret += (150.0 * math.sin(x / 12.0 * _pi) +
            300.0 * math.sin(x / 30.0 * _pi)) *
        2.0 /
        3.0;
    return ret;
  }

  static ({double lat, double lng}) wgs84ToGcj02(double lat, double lng) {
    if (!_needsGcj02(lat, lng)) return (lat: lat, lng: lng);
    var dLat = _transformLat(lng - 105.0, lat - 35.0);
    var dLng = _transformLng(lng - 105.0, lat - 35.0);
    final radLat = lat / 180.0 * _pi;
    var magic = math.sin(radLat);
    magic = 1 - _ee * magic * magic;
    final sqrtMagic = math.sqrt(magic);
    dLat = (dLat * 180.0) /
        ((_a * (1 - _ee)) / (magic * sqrtMagic) * _pi);
    dLng = (dLng * 180.0) / (_a / sqrtMagic * math.cos(radLat) * _pi);
    return (lat: lat + dLat, lng: lng + dLng);
  }
}
