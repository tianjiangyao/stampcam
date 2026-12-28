import 'package:flutter/material.dart';

import '../models/watermark_settings.dart';

/// 水印行（预览视图与图片导出共用，保证所见即所得）
class WMLine {
  final String text;
  final double size;
  final bool bold;
  final Color color;
  final double gap;
  final bool pinIcon;
  final bool logo; // 品牌 logo 行（图标 + 印刻）
  const WMLine({
    required this.text,
    required this.size,
    this.bold = false,
    required this.color,
    this.gap = 0,
    this.pinIcon = false,
    this.logo = false,
  });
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
  });
}

/// 根据设置生成水印规格
WMSpec makeWMSpec(WatermarkSettings s) {
  final t = s.formattedTime();
  final loc = s.locationText();
  const white = Colors.white;
  const ink = Color(0xFF1D1D1F);
  const stamp = Color(0xFFFF4D3D);
  const accent = Color(0xFF007AFF);
  final c = s.color;

  switch (s.template) {
    case WatermarkTemplate.classic:
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(WMLine(
            text: t, size: s.fontSize + 1, bold: true, color: white, gap: 3));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc,
            size: s.fontSize - 1,
            color: white,
            gap: 2,
            pinIcon: true));
      }
      if (s.showCoordinate) {
        lines.add(WMLine(
            text: '${s.latitude}°N, ${s.longitude}°E',
            size: s.fontSize - 2,
            color: white,
            gap: 2));
      }
      if (s.showNote) {
        lines.add(
            WMLine(text: s.note, size: s.fontSize - 2, color: white, gap: 0));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻', size: s.fontSize - 1, bold: true, color: white, gap: 2, logo: true));
      }
      return WMSpec(
          lines: lines,
          background: Colors.black.withOpacity(0.62),
          cornerRadius: 10,
          padding: 12,
          shadow: true,
          alpha: s.opacity);

    case WatermarkTemplate.minimal:
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(
            WMLine(text: t, size: s.fontSize + 3, bold: true, color: c, gap: 3));
      }
      if (s.showLocation) {
        lines.add(WMLine(text: loc, size: s.fontSize - 1, color: c, gap: 2));
      }
      if (s.showWeather) {
        lines.add(WMLine(text: s.weather, size: s.fontSize - 2, color: c));
      }
      return WMSpec(
          lines: lines, padding: 4, shadow: true, alpha: s.opacity);

    case WatermarkTemplate.seal:
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(
            WMLine(text: t, size: s.fontSize, bold: true, color: stamp, gap: 3));
      }
      if (s.showLocation) {
        lines.add(
            WMLine(text: loc, size: s.fontSize - 1, bold: true, color: stamp));
      }
      return WMSpec(
          lines: lines,
          background: Colors.white.withOpacity(0.88),
          border: stamp,
          borderWidth: 2,
          cornerRadius: 6,
          padding: 11,
          rotation: -4,
          alpha: s.opacity);

    case WatermarkTemplate.badge:
      final lines = <WMLine>[];
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻',
            size: s.fontSize,
            bold: true,
            color: accent,
            gap: 7,
            logo: true));
      }
      if (s.showDate) {
        lines.add(
            WMLine(text: '时间  $t', size: s.fontSize - 2, color: ink, gap: 4));
      }
      if (s.showLocation) {
        lines.add(
            WMLine(text: '地点  $loc', size: s.fontSize - 2, color: ink, gap: 4));
      }
      if (s.showCoordinate) {
        lines.add(WMLine(
            text: '坐标  ${s.latitude}, ${s.longitude}',
            size: s.fontSize - 3,
            color: ink,
            gap: 4));
      }
      if (s.showNote) {
        lines.add(WMLine(
            text: '备注  ${s.note}', size: s.fontSize - 3, color: ink, gap: 4));
      }
      if (s.showWeather) {
        lines.add(
            WMLine(text: '天气  ${s.weather}', size: s.fontSize - 3, color: ink));
      }
      return WMSpec(
          lines: lines,
          background: Colors.white.withOpacity(0.94),
          cornerRadius: 10,
          padding: 12,
          minWidth: 196,
          alpha: s.opacity);

    case WatermarkTemplate.bigTime:
      final d = s.effectiveDate();
      final lines = <WMLine>[
        WMLine(
            text: s.timeOnly(),
            size: s.fontSize + 16,
            bold: true,
            color: c,
            gap: 2),
        WMLine(
            text: '${s.dateOnly()} ${s.secondsOnly()}',
            size: s.fontSize - 2,
            color: c,
            gap: s.showLocation ? 6 : 0),
      ];
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc,
            size: s.fontSize - 3,
            color: c,
            pinIcon: true));
      }
      return WMSpec(lines: lines, padding: 4, shadow: true, alpha: s.opacity);

    case WatermarkTemplate.antiTheft:
      final text =
          '仅限 ${s.note.isEmpty ? '内部' : s.note} 使用 · ${s.formattedTime()} · ${s.shortPlace}';
      return WMSpec(
          lines: [
            WMLine(
                text: text, size: s.fontSize + 1, bold: true, color: c)
          ],
          padding: 4,
          shadow: true,
          rotation: -18,
          alpha: s.opacity < 0.6 ? s.opacity : 0.6);

    case WatermarkTemplate.cornerBar:
      // 底部通栏：半透明黑底横条，时间在左、地点在右
      final lines = <WMLine>[
        WMLine(
            text: s.formattedTime(),
            size: s.fontSize,
            bold: true,
            color: white,
            gap: 0),
      ];
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc,
            size: s.fontSize - 2,
            color: white,
            gap: 0,
            pinIcon: true));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻', size: s.fontSize - 2, bold: true, color: accent, gap: 0, logo: true));
      }
      return WMSpec(
          lines: lines,
          background: Colors.black.withOpacity(0.55),
          cornerRadius: 6,
          padding: 10,
          shadow: false,
          alpha: s.opacity);

    case WatermarkTemplate.stampRound:
      // 圆形印章：外圈红框，中间时间+地点，轻微旋转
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
            text: loc, size: s.fontSize - 2, bold: true, color: stamp, gap: 2));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻', size: s.fontSize - 2, color: stamp, gap: 0, logo: true));
      }
      return WMSpec(
          lines: lines,
          background: Colors.white.withOpacity(0.85),
          border: stamp,
          borderWidth: 2.5,
          cornerRadius: 999,
          padding: 16,
          rotation: -6,
          shadow: false,
          alpha: s.opacity);

    case WatermarkTemplate.frame:
      // 四角取景框：细边框 + 左上时间 + 右下地点（用经典黑底样式呈现取景框感）
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(WMLine(
            text: s.formattedTime(), size: s.fontSize, bold: true, color: c, gap: 3));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc, size: s.fontSize - 1, color: c, gap: 2, pinIcon: true));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻', size: s.fontSize - 2, bold: true, color: c, gap: 0, logo: true));
      }
      return WMSpec(
          lines: lines,
          background: null,
          border: c,
          borderWidth: 1.5,
          cornerRadius: 4,
          padding: 8,
          shadow: true,
          alpha: s.opacity);

    case WatermarkTemplate.split:
      // 分置布局：仅时间+地点，无底色，左上角显示
      final lines = <WMLine>[];
      if (s.showDate) {
        lines.add(WMLine(
            text: s.formattedTime(), size: s.fontSize + 2, bold: true, color: c, gap: 2));
      }
      if (s.showLocation) {
        lines.add(WMLine(
            text: loc, size: s.fontSize - 1, color: c, gap: 2, pinIcon: true));
      }
      if (s.showLogo) {
        lines.add(WMLine(
            text: '印刻', size: s.fontSize - 2, bold: true, color: accent, gap: 0, logo: true));
      }
      return WMSpec(
          lines: lines, padding: 2, shadow: true, alpha: s.opacity);
  }
}
