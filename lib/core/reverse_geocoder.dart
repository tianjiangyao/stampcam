import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// 附近兴趣点（POI），用于把地址精确到园区 / 楼宇 / 公司
class PoiCandidate {
  final String title;
  final String address;
  final double distance; // 米
  final String category;

  const PoiCandidate({
    required this.title,
    required this.address,
    required this.distance,
    required this.category,
  });

  String get distanceText =>
      distance < 1000 ? '${distance.round()}m' : '${(distance / 1000).toStringAsFixed(1)}km';
}

/// 腾讯位置服务「逆地址解析」结果
class ReverseGeoResult {
  final String address; // 用于水印显示的具体地址，如 "丽水市莲都区财富公园B区"
  final String roadAddress; // 道路级地址，如 "浙江省丽水市莲都区缙青路"
  final String city; // 省市区简称，如 "浙江省丽水市莲都区"
  final String region; // 市+区，如 "丽水市莲都区"
  final String province;
  final String cityName;
  final String district;
  final String poiName; // 最近 POI 名称
  final List<PoiCandidate> pois; // 附近 POI 候选（按距离排序）

  ReverseGeoResult({
    required this.address,
    required this.roadAddress,
    required this.city,
    required this.region,
    required this.province,
    required this.cityName,
    required this.district,
    required this.poiName,
    required this.pois,
  });

  /// 用于水印显示的地名（优先市辖区 + POI）
  String get displayName => address.isNotEmpty ? address : city;

  /// 组合「市辖区 + 所选 POI」，避免省名过长挤出一行
  String addressForPoi(PoiCandidate p) {
    if (region.isEmpty || p.title.contains(region)) return p.title;
    return '$region${p.title}';
  }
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
      // 必须为 1，否则只返回道路级地址，拿不到园区/楼宇/公司等具体 POI
      'get_poi': '1',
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
      final roadAddr = result['address']?.toString() ?? '';
      final comp = result['address_component'] as Map? ?? const {};
      final province = comp['province']?.toString() ?? '';
      final city = comp['city']?.toString() ?? '';
      final district = comp['district']?.toString() ?? '';
      final cityName = city.isNotEmpty ? city : province;
      final short = [province, cityName, district]
          .where((e) => e.isNotEmpty)
          .toSet()
          .join(' ');
      final region = [cityName, district]
          .where((e) => e.isNotEmpty)
          .toSet()
          .join('');

      // 解析附近 POI 并按距离排序、去重
      final rawPois = result['pois'] as List? ?? const [];
      final pois = <PoiCandidate>[];
      final seen = <String>{};
      for (final p in rawPois) {
        if (p is! Map) continue;
        final title = p['title']?.toString().trim() ?? '';
        if (title.isEmpty || !seen.add(title)) continue;
        double dist = 9999;
        if (p['_distance'] is num) {
          dist = (p['_distance'] as num).toDouble();
        } else if (p['distance'] is num) {
          dist = (p['distance'] as num).toDouble();
        } else if (p['location'] is Map) {
          final loc = p['location'] as Map;
          if (loc['lat'] is num && loc['lng'] is num) {
            final dLat = ((loc['lat'] as num).toDouble() - gcj.lat) * 111000;
            final dLng = ((loc['lng'] as num).toDouble() - gcj.lng) *
                111000 * math.cos(gcj.lat * math.pi / 180);
            dist = math.sqrt(dLat * dLat + dLng * dLng);
          }
        }
        pois.add(PoiCandidate(
          title: title,
          address: p['address']?.toString() ?? '',
          distance: dist,
          category: p['category']?.toString() ?? '',
        ));
      }
      pois.sort((a, b) => a.distance.compareTo(b.distance));
      final near = pois.take(8).toList();

      // 选最具体的 POI：150m 内取最近；否则优先园区/公司/楼宇类
      PoiCandidate? best;
      if (near.isNotEmpty) {
        if (near.first.distance <= 150) {
          best = near.first;
        } else {
          const keywords = [
            '公司', '园区', '大厦', '写字楼', '广场', '公园', '工业', '厂区',
            '学校', '医院', '酒店', '小区', '花园', '中心', '基地', '市场',
          ];
          for (final p in near) {
            if (keywords.any((k) => p.title.contains(k) || p.category.contains(k))) {
              best = p;
              break;
            }
          }
          best ??= near.first;
        }
      }

      final recommend = result['formatted_addresses'] is Map
          ? (result['formatted_addresses'] as Map)['recommend']?.toString() ?? ''
          : '';
      final poiName = best?.title ?? '';
      final detailed = poiName.isNotEmpty
          ? (region.isNotEmpty && !poiName.contains(region)
              ? '$region$poiName'
              : poiName)
          : (recommend.isNotEmpty ? recommend : roadAddr);

      return ReverseGeoResult(
        address: detailed,
        roadAddress: roadAddr,
        city: short,
        region: region,
        province: province,
        cityName: cityName,
        district: district,
        poiName: poiName,
        pois: near,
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
