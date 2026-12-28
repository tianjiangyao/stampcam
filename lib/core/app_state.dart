import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/watermark_settings.dart';

/// 全局状态容器：ChangeNotifier + SharedPreferences 本地持久化
class AppState extends ChangeNotifier {
  static const _key = 'stampcam.settings.v1';
  WatermarkSettings settings = WatermarkSettings();
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        settings = WatermarkSettings.fromJson(_decode(raw));
        // 旧版本默认模板为 classic，升级后自动切到新的「时间打卡卡片」
        if (settings.template == WatermarkTemplate.classic) {
          settings.template = WatermarkTemplate.punchCard;
          settings.showCoordinate = true;
          settings.showWeather = true;
        }
      } catch (_) {
        settings = WatermarkSettings();
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _encode(settings.toJson()));
  }

  static String _encode(Map<String, dynamic> m) => jsonEncode(m);

  static Map<String, dynamic> _decode(String s) =>
      Map<String, dynamic>.from(jsonDecode(s) as Map);

  /// 修改后调用，触发刷新并持久化
  void update(VoidCallback mutate) {
    mutate();
    notifyListeners();
    _save();
  }

  void resetPosition({required bool isEditor}) {
    update(() {
      if (isEditor) {
        settings.editorWmX = 0.055;
        settings.editorWmY = 0.74;
      } else {
        settings.cameraWmX = 0.055;
        settings.cameraWmY = 0.66;
      }
    });
  }
}
