import 'dart:async';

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
        settings = WatermarkSettings.fromJson(
            Map<String, dynamic>.from(_decode(raw)));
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

  /// 简单的 JSON 编码（避免引入额外依赖）
  static String _encode(Map<String, dynamic> m) {
    final parts = m.entries
        .map((e) => '"${e.key}":${_encVal(e.value)}')
        .join(',');
    return '{$parts}';
  }

  static String _encVal(Object? v) {
    if (v is num) return '$v';
    if (v is bool) return '$v';
    if (v is String) return '"${v.replaceAll('"', '\\"')}"';
    return 'null';
  }

  static Map<String, dynamic> _decode(String s) {
    // 极简解析：仅处理本模型输出的扁平结构
    final m = <String, dynamic>{};
    final body = s.substring(1, s.length - 1);
    for (final kv in body.split(',')) {
      final i = kv.indexOf(':');
      if (i <= 0) continue;
      final key = kv.substring(0, i).trim().replaceAll('"', '');
      var val = kv.substring(i + 1).trim();
      if (val.startsWith('"')) {
        val = val.substring(1, val.length - 1);
      } else if (val == 'true') {
        m[key] = true;
        continue;
      } else if (val == 'false') {
        m[key] = false;
        continue;
      } else if (val == 'null') {
        continue;
      } else if (val.contains('.')) {
        m[key] = double.parse(val);
        continue;
      } else {
        m[key] = int.parse(val);
        continue;
      }
      m[key] = val;
    }
    return m;
  }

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
