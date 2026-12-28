import 'dart:ui';

import 'package:flutter/material.dart';

/// 水印模板枚举（11 套模板，末尾追加以保证旧设置索引兼容）
enum WatermarkTemplate {
  classic, minimal, seal, badge, bigTime, antiTheft,
  cornerBar, stampRound, frame, split, punchCard;

  String get name => switch (this) {
        WatermarkTemplate.classic => '经典打卡',
        WatermarkTemplate.minimal => '简约透明',
        WatermarkTemplate.seal => '红色印章',
        WatermarkTemplate.badge => '工作工牌',
        WatermarkTemplate.bigTime => '大字时间',
        WatermarkTemplate.antiTheft => '防盗斜纹',
        WatermarkTemplate.cornerBar => '底部横条',
        WatermarkTemplate.stampRound => '圆形印章',
        WatermarkTemplate.frame => '四角边框',
        WatermarkTemplate.split => '分置布局',
        WatermarkTemplate.punchCard => '时间打卡卡片',
      };

  String get desc => switch (this) {
        WatermarkTemplate.classic => '黑底白字 · 时间+地点',
        WatermarkTemplate.minimal => '无底投影 · 清爽自然',
        WatermarkTemplate.seal => '斜角印框 · 正式留痕',
        WatermarkTemplate.badge => '白底卡片 · 多字段',
        WatermarkTemplate.bigTime => '醒目时间 · 适合记录',
        WatermarkTemplate.antiTheft => '半透明 · 防盗图声明',
        WatermarkTemplate.cornerBar => '底部通栏 · 简洁大气',
        WatermarkTemplate.stampRound => '圆形印章 · 怀旧留痕',
        WatermarkTemplate.frame => '四角取景框 · 相机风',
        WatermarkTemplate.split => '时间地点分角 · 极简',
        WatermarkTemplate.punchCard => '青绿标题 · 地点/天气/坐标',
      };
}

/// 时间显示格式
enum DateFormatMode {
  ymdHms, ymdHm, cnShort, ymd;

  String get raw => switch (this) {
        DateFormatMode.ymdHms => 'YYYY-MM-DD HH:mm:ss',
        DateFormatMode.ymdHm => 'YYYY/MM/DD HH:mm',
        DateFormatMode.cnShort => 'MM月DD日 HH:mm',
        DateFormatMode.ymd => 'YYYY.MM.DD',
      };

  String get label => switch (this) {
        DateFormatMode.ymdHms => '2026-12-28 14:27:55',
        DateFormatMode.ymdHm => '2026/12/28 14:27',
        DateFormatMode.cnShort => '12月28日 14:27',
        DateFormatMode.ymd => '2026.12.28',
      };
}

/// 定位显示格式
enum LocationDisplayMode {
  full, city, coordinate;

  String get name => switch (this) {
        LocationDisplayMode.full => '详细地址',
        LocationDisplayMode.city => '城市',
        LocationDisplayMode.coordinate => '经纬度',
      };
}

class SavedPlace {
  final String name;
  final String shortName;
  final String latitude;
  final String longitude;
  const SavedPlace({
    required this.name,
    required this.shortName,
    required this.latitude,
    required this.longitude,
  });
}

/// 可持久化的全部设置（纯本地 SharedPreferences，无服务器）
class WatermarkSettings {
  WatermarkTemplate template;
  bool customTimeEnabled;
  DateTime customDate;
  DateFormatMode dateFormat;

  bool customLocationEnabled;
  String place;
  String shortPlace;
  String latitude;
  String longitude;
  LocationDisplayMode locationDisplayMode;

  bool showDate;
  bool showLocation;
  bool showCoordinate;
  bool showWeather;
  bool showNote;
  bool showLogo;
  String note;
  String weather;

  Color color;
  double fontSize;
  double opacity;

  /// 水印归一化坐标（0~1）
  double cameraWmX, cameraWmY, editorWmX, editorWmY;

  List<SavedPlace> savedPlaces;

  WatermarkSettings()
      : template = WatermarkTemplate.punchCard,
        customTimeEnabled = true,
        customDate = DateTime.now(),
        dateFormat = DateFormatMode.ymdHms,
        customLocationEnabled = true,
        place = '北京市 · 朝阳区建国路 88 号',
        shortPlace = '北京市朝阳区',
        latitude = '39.9087',
        longitude = '116.4582',
        locationDisplayMode = LocationDisplayMode.full,
        showDate = true,
        showLocation = true,
        showCoordinate = true,
        showWeather = true,
        showNote = false,
        showLogo = true,
        note = '现场作业记录',
        weather = '晴 6°C',
        color = const Color(0xFFFFFFFF),
        fontSize = 14,
        opacity = 1.0,
        cameraWmX = 0.055,
        cameraWmY = 0.66,
        editorWmX = 0.055,
        editorWmY = 0.74,
        savedPlaces = const [
          SavedPlace(
              name: '北京市 · 朝阳区建国路 88 号',
              shortName: '北京市朝阳区',
              latitude: '39.9087',
              longitude: '116.4582'),
          SavedPlace(
              name: '上海市 · 静安区南京西路 1266 号',
              shortName: '上海市静安区',
              latitude: '31.2234',
              longitude: '121.4459'),
          SavedPlace(
              name: '深圳市 · 南山区科苑南路 2666 号',
              shortName: '深圳市南山区',
              latitude: '22.5278',
              longitude: '113.9430'),
          SavedPlace(
              name: '广州市 · 天河区珠江新城',
              shortName: '广州市天河区',
              latitude: '23.1193',
              longitude: '113.3245'),
        ];

  DateTime effectiveDate() => customTimeEnabled ? customDate : DateTime.now();

  String _p2(int n) => n.toString().padLeft(2, '0');

  String formattedTime() {
    final d = effectiveDate();
    return switch (dateFormat) {
      DateFormatMode.ymdHms =>
        '${d.year}-${_p2(d.month)}-${_p2(d.day)} ${_p2(d.hour)}:${_p2(d.minute)}:${_p2(d.second)}',
      DateFormatMode.ymdHm =>
        '${d.year}/${_p2(d.month)}/${_p2(d.day)} ${_p2(d.hour)}:${_p2(d.minute)}',
      DateFormatMode.cnShort => '${_p2(d.month)}月${_p2(d.day)}日 ${_p2(d.hour)}:${_p2(d.minute)}',
      DateFormatMode.ymd => '${d.year}.${_p2(d.month)}.${_p2(d.day)}',
    };
  }

  String timeOnly() {
    final d = effectiveDate();
    return '${_p2(d.hour)}:${_p2(d.minute)}';
  }

  String secondsOnly() => _p2(effectiveDate().second);

  String dateOnly() {
    final d = effectiveDate();
    return '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
  }

  String locationText() => switch (locationDisplayMode) {
        LocationDisplayMode.full => place,
        LocationDisplayMode.city => shortPlace,
        LocationDisplayMode.coordinate => '$latitude°N, $longitude°E',
      };

  Map<String, dynamic> toJson() => {
        'template': template.index,
        'customTimeEnabled': customTimeEnabled,
        'customDate': customDate.millisecondsSinceEpoch,
        'dateFormat': dateFormat.index,
        'customLocationEnabled': customLocationEnabled,
        'place': place,
        'shortPlace': shortPlace,
        'latitude': latitude,
        'longitude': longitude,
        'locationDisplayMode': locationDisplayMode.index,
        'showDate': showDate,
        'showLocation': showLocation,
        'showCoordinate': showCoordinate,
        'showWeather': showWeather,
        'showNote': showNote,
        'showLogo': showLogo,
        'note': note,
        'weather': weather,
        'color': color.value,
        'fontSize': fontSize,
        'opacity': opacity,
        'cameraWmX': cameraWmX,
        'cameraWmY': cameraWmY,
        'editorWmX': editorWmX,
        'editorWmY': editorWmY,
      };

  factory WatermarkSettings.fromJson(Map<String, dynamic> j) {
    final s = WatermarkSettings();
    s.template = WatermarkTemplate.values[j['template'] ?? 0];
    s.customTimeEnabled = j['customTimeEnabled'] ?? true;
    s.customDate = DateTime.fromMillisecondsSinceEpoch(j['customDate'] ?? 0);
    s.dateFormat = DateFormatMode.values[j['dateFormat'] ?? 0];
    s.customLocationEnabled = j['customLocationEnabled'] ?? true;
    s.place = j['place'] ?? s.place;
    s.shortPlace = j['shortPlace'] ?? s.shortPlace;
    s.latitude = j['latitude'] ?? s.latitude;
    s.longitude = j['longitude'] ?? s.longitude;
    s.locationDisplayMode =
        LocationDisplayMode.values[j['locationDisplayMode'] ?? 0];
    s.showDate = j['showDate'] ?? true;
    s.showLocation = j['showLocation'] ?? true;
    s.showCoordinate = j['showCoordinate'] ?? false;
    s.showWeather = j['showWeather'] ?? false;
    s.showNote = j['showNote'] ?? false;
    s.showLogo = j['showLogo'] ?? true;
    s.note = j['note'] ?? s.note;
    s.weather = j['weather'] ?? s.weather;
    s.color = Color(j['color'] ?? 0xFFFFFFFF);
    s.fontSize = (j['fontSize'] ?? 14).toDouble();
    s.opacity = (j['opacity'] ?? 1.0).toDouble();
    s.cameraWmX = (j['cameraWmX'] ?? 0.055).toDouble();
    s.cameraWmY = (j['cameraWmY'] ?? 0.66).toDouble();
    s.editorWmX = (j['editorWmX'] ?? 0.055).toDouble();
    s.editorWmY = (j['editorWmY'] ?? 0.74).toDouble();
    return s;
  }
}
