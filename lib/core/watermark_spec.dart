import 'package:flutter/material.dart';

import '../models/watermark_settings.dart';

/// 水印行（预览视图与图片导出共用，保证所见即所得）
class WMLine {
  final String text;
  final double size;
  final bool bold;
  final bool light; // 细体（极简风用）
  final Color color;
  final double gap;
  final bool pinIcon;
  final bool logo; // 品牌 logo 行（图标 + 印刻）
  final bool divider; // 该行下方画一条细分隔线
  const WMLine({
    required this.text,
    required this.size,
    this.bold = false,
    this.light = false,
    required this.color,
    this.gap = 0,
    this.pinIcon = false,
    this.logo = false,
    this.divider = false,
  });

  FontWeight get weight =>
      bold ? FontWeight.w600 : (light ? FontWeight.w300 : FontWeight.w400);
}

class WMSpec {
  final List<WMLine> lines;
  final Color? background;
  final Color? border;
  final double borderWidth;
  final double cornerRadius;
  final double padding;
  final double rotation;
  final bool shadow;
  final double alpha;
  final double minWidth;
  final double letterSpacing; // 字间距（细体风高级感）
  const WMSpec({
    required this.lines,
    this.background,
    this.border,
    this.borderWidth = 0,
    this.cornerRadius = 10,
    this.padding = 12,
    this.rotation = 0,
    this.shadow = false,
    this.alpha = 1,
    this.minWidth = 0,
    this.letterSpacing = 0,
  });
}

/// 根据设置生成水印规格
WMSpec makeWMSpec(WatermarkSettings s) {
  final t = s.formattedTime();
  final loc = s.locationText();
  const white = Colors.white;
  const ink = Color(0xFF17171A);
  const inkSoft = Color(0xFF6E6E76); // 次级灰字
  const stamp = Color(0xFFE04B3F); // 更沉稳的红（印章）
  const gold = Color(0xFFF5C518); // 曜石强调色（米金）
  final c = s.color;

  switch (s.template) {
    case WatermarkTemplate.classic:
      // 高级打卡：大号细体时间 + 细分隔线 + 小字地点
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(WMLine(
            text: t,
            size: s.fontSize + 4,
            light: true,
            color: white,
            gap: 6,
            divider: s.showLocation || s.showLogo));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc,
            size: s.fontSize - 2,
            color: white.withOpacity(0.78),
            gap: 2,
            pinIcon: true));
      }
      if (s.showNote) {
        lines.add(WMLine(
            text: s.note,
            size: s.fontSize - 3,
            color: white.withOpacity(0.6),
            gap: 0));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻',
            size: s.fontSize - 2,
            light: true,
            color: gold,
            gap: 2,
            logo: true));
      }
      return WMSpec(
          lines: lines,
          background: Colors.black.withOpacity(0.55),
          cornerRadius: 12,
          padding: 14,
          shadow: true,
          letterSpacing: 1.2,
          alpha: s.opacity);

    case WatermarkTemplate.minimal:
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(WMLine(
            text: t, size: s.fontSize + 5, light: true, color: c, gap: 4));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc, size: s.fontSize - 1, light: true, color: c.withOpacity(0.75), gap: 2));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻',
            size: s.fontSize - 2,
            light: true,
            color: gold,
            gap: 2,
            logo: true));
      }
      return WMSpec(
          lines: lines,
          padding: 4,
          shadow: true,
          letterSpacing: 1.5,
          alpha: s.opacity);

    case WatermarkTemplate.seal:
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(WMLine(
            text: t, size: s.fontSize, bold: true, color: stamp, gap: 3));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc, size: s.fontSize - 2, light: true, color: stamp));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻', size: s.fontSize - 2, color: stamp, logo: true));
      }
      return WMSpec(
          lines: lines,
          background: Colors.white.withOpacity(0.9),
          border: stamp,
          borderWidth: 1.5,
          cornerRadius: 6,
          padding: 12,
          rotation: -4,
          alpha: s.opacity);

    case WatermarkTemplate.badge:
      final lines = <WMLine>[];
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻',
            size: s.fontSize + 2,
            light: true,
            color: ink,
            gap: 6,
            divider: true,
            logo: true));
      }
      if (s.showDate) {
        lines.add(WMLine(
            text: t, size: s.fontSize - 1, color: ink, gap: 4));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc, size: s.fontSize - 2, color: inkSoft, gap: 4, pinIcon: true));
      }
      if (s.showCoordinate) {
        lines.add(WMLine(
            text: '${s.latitude}, ${s.longitude}',
            size: s.fontSize - 3,
            color: inkSoft,
            gap: 4));
      }
      if (s.showNote) {
        lines.add(WMLine(
            text: s.note, size: s.fontSize - 3, color: inkSoft));
      }
      return WMSpec(
          lines: lines,
          background: Colors.white.withOpacity(0.95),
          cornerRadius: 12,
          padding: 14,
          minWidth: 200,
          letterSpacing: 0.5,
          alpha: s.opacity);

    case WatermarkTemplate.bigTime:
      final lines = <WMLine>[
        WMLine(
            text: s.timeOnly(),
            size: s.fontSize + 20,
            light: true,
            color: c,
            gap: 4),
        WMLine(
            text: '${s.dateOnly()} ${s.secondsOnly()}',
            size: s.fontSize - 2,
            light: true,
            color: c.withOpacity(0.7),
            gap: s.showLocation ? 6 : 0),
      ];
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc,
            size: s.fontSize - 3,
            color: c.withOpacity(0.7),
            pinIcon: true));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻',
            size: s.fontSize - 2,
            light: true,
            color: gold,
            gap: 2,
            logo: true));
      }
      return WMSpec(
          lines: lines,
          padding: 4,
          shadow: true,
          letterSpacing: 2,
          alpha: s.opacity);

    case WatermarkTemplate.antiTheft:
      final text =
          '仅限 ${s.note.isEmpty ? '内部' : s.note} 使用 · ${s.formattedTime()} · ${s.shortPlace}${s.showLogo ? ' · 印刻' : ''}';
      return WMSpec(
          lines: [
            WMLine(text: text, size: s.fontSize + 1, light: true, color: c)
          ],
          padding: 4,
          shadow: true,
          rotation: -18,
          alpha: s.opacity < 0.55 ? s.opacity : 0.55);

    case WatermarkTemplate.cornerBar:
      final lines = <WMLine>[
        WMLine(
            text: s.formattedTime(),
            size: s.fontSize + 1,
            light: true,
            color: white,
            gap: 0,
            divider: s.showLocation || s.showLogo),
      ];
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc,
            size: s.fontSize - 3,
            color: white.withOpacity(0.72),
            gap: 0,
            pinIcon: true));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻',
            size: s.fontSize - 2,
            light: true,
            color: gold,
            gap: 0,
            logo: true));
      }
      return WMSpec(
          lines: lines,
          background: Colors.black.withOpacity(0.5),
          cornerRadius: 8,
          padding: 12,
          shadow: false,
          letterSpacing: 1.2,
          alpha: s.opacity);

    case WatermarkTemplate.stampRound:
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(WMLine(
            text: s.formattedTime(),
            size: s.fontSize,
            bold: true,
            color: stamp,
            gap: 2));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc, size: s.fontSize - 2, light: true, color: stamp, gap: 2));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻', size: s.fontSize - 2, color: stamp, gap: 0, logo: true));
      }
      return WMSpec(
          lines: lines,
          background: Colors.white.withOpacity(0.88),
          border: stamp,
          borderWidth: 1.5,
          cornerRadius: 999,
          padding: 18,
          rotation: -6,
          shadow: false,
          alpha: s.opacity);

    case WatermarkTemplate.frame:
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(WMLine(
            text: s.formattedTime(),
            size: s.fontSize + 1,
            light: true,
            color: c,
            gap: 3));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc, size: s.fontSize - 2, light: true, color: c.withOpacity(0.75), gap: 2, pinIcon: true));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻',
            size: s.fontSize - 2,
            light: true,
            color: gold,
            gap: 0,
            logo: true));
      }
      return WMSpec(
          lines: lines,
          background: null,
          border: c,
          borderWidth: 1,
          cornerRadius: 4,
          padding: 8,
          shadow: true,
          letterSpacing: 1,
          alpha: s.opacity);

    case WatermarkTemplate.split:
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(WMLine(
            text: s.formattedTime(),
            size: s.fontSize + 3,
            light: true,
            color: c,
            gap: 2));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc, size: s.fontSize - 1, light: true, color: c.withOpacity(0.75), gap: 2, pinIcon: true));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻',
            size: s.fontSize - 2,
            light: true,
            color: gold,
            gap: 0,
            logo: true));
      }
      return WMSpec(
          lines: lines,
          padding: 2,
          shadow: true,
          letterSpacing: 1.5,
          alpha: s.opacity);
  }
}
