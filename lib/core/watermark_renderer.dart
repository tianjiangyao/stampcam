import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../models/watermark_settings.dart';
import 'watermark_spec.dart';

/// 把水印渲染到原图（使用离屏 Canvas 保持原始分辨率）
class WatermarkRenderer {
  static Future<Uint8List> renderToBytes({
    required ui.Image image,
    required WatermarkSettings settings,
    required bool isEditor,
  }) async {
    final spec = makeWMSpec(settings);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();
    canvas.drawImage(image, Offset.zero, paint);

    final w = image.width.toDouble();
    final h = image.height.toDouble();
    final scale = w / 390.0;
    final nx = isEditor ? settings.editorWmX : settings.cameraWmX;
    final ny = isEditor ? settings.editorWmY : settings.cameraWmY;

    await _drawSpec(canvas, spec, w, h, scale, nx, ny);

    final picture = recorder.endRecording();
    final out = await picture.toImage(image.width, image.height);
    final bytes = await out.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  static Future<void> _drawSpec(
    Canvas canvas,
    WMSpec spec,
    double w,
    double h,
    double scale,
    double nx,
    double ny,
  ) async {
    if (spec.lines.isEmpty && spec.headerTime == null) return;
    final pad = spec.padding * scale;
    final hasHeader = spec.headerTime != null;
    final bodyPad = hasHeader ? spec.bodyPadding * scale : pad;
    final headerH = hasHeader ? kPunchHeaderHeight * scale : 0.0;
    const labelGap = 4.0;

    double lineHeight = 0;
    double textWidth = 0;
    for (final l in spec.lines) {
      final fs = l.size * scale;
      final tp = TextPainter(
        text: TextSpan(
            text: l.text,
            style: TextStyle(
                fontSize: fs,
                fontWeight: l.weight,
                letterSpacing: spec.letterSpacing * scale)),
        textDirection: TextDirection.ltr,
      )..layout();
      double labelW = 0;
      if (l.label.isNotEmpty) {
        final lp = TextPainter(
          text: TextSpan(
              text: l.label,
              style: TextStyle(fontSize: fs, fontWeight: FontWeight.w500)),
          textDirection: TextDirection.ltr,
        )..layout();
        labelW = lp.width + labelGap * scale;
      }
      final wExtra = (l.pinIcon ? 16 * scale : 0) + (l.logo ? fs * 1.3 : 0);
      final need = labelW + tp.width + wExtra;
      textWidth = textWidth > need ? textWidth : need;
      lineHeight += fs * 1.35 + l.gap * scale + (l.divider ? 9 * scale : 0);
    }
    double headerMinW = 0;
    if (hasHeader) {
      final htp = TextPainter(
        text: TextSpan(
            text: spec.headerTime,
            style: TextStyle(fontSize: 15 * scale, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      headerMinW = bodyPad * 2 +
          (18 * scale + 5 * scale + 44 * scale) +
          (htp.width + 16 * scale) +
          bodyPad;
    }
    final innerMin = spec.minWidth * scale - bodyPad * 2;
    final boxW = math.max(
        math.max(textWidth, innerMin) + bodyPad * 2, headerMinW);
    final boxH = lineHeight + headerH + bodyPad * 2;
    final box = Rect.fromLTWH(nx * w, ny * h, boxW, boxH);

    canvas.save();
    canvas.translate(box.center.dx, box.center.dy);
    canvas.rotate(spec.rotation * 3.1415926 / 180);
    canvas.translate(-box.center.dx, -box.center.dy);

    final rrect = RRect.fromRectAndRadius(box, Radius.circular(spec.cornerRadius * scale));
    if (spec.background != null) {
      final p = Paint()
        ..color = spec.background!.withOpacity(spec.alpha);
      canvas.drawRRect(rrect, p);
    }
    if (spec.border != null && spec.borderWidth > 0) {
      final p = Paint()
        ..color = spec.border!
        ..style = PaintingStyle.stroke
        ..strokeWidth = spec.borderWidth * scale;
      canvas.drawRRect(rrect, p);
    }

    if (hasHeader) {
      _drawPunchHeader(canvas, box, rrect, headerH, bodyPad, spec.headerTime!, scale, spec.alpha);
    }

    double y = box.top + headerH + bodyPad;
    for (final l in spec.lines) {
      final fs = l.size * scale;
      double x = box.left + bodyPad;
      if (l.label.isNotEmpty) {
        final lp = TextPainter(
          text: TextSpan(
              text: l.label,
              style: TextStyle(
                  fontSize: fs,
                  fontWeight: FontWeight.w500,
                  color: (l.labelColor ?? kPunchTeal).withOpacity(spec.alpha))),
          textDirection: TextDirection.ltr,
        )..layout();
        lp.paint(canvas, Offset(x, y));
        x += lp.width + labelGap * scale;
      }
      if (l.logo) {
        // 画品牌 logo：圆形快门图标 + 文字
        _drawLogo(canvas, Offset(x, y + fs * 0.62), fs * 0.9,
            l.color.withOpacity(spec.alpha));
        x += fs * 1.3;
      } else if (l.pinIcon) {
        _drawPin(canvas, Offset(x, y + fs * 0.75), 11 * scale,
            l.color.withOpacity(spec.alpha));
        x += 16 * scale;
      }
      final tp = TextPainter(
        text: TextSpan(
            text: l.text,
            style: TextStyle(
                fontSize: fs,
                fontWeight: l.weight,
                letterSpacing: spec.letterSpacing * scale,
                color: l.color.withOpacity(spec.alpha))),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x, y));
      y += fs * 1.35;
      if (l.divider) {
        final linePaint = Paint()
          ..color = l.color.withOpacity(spec.alpha * 0.32)
          ..strokeWidth = 0.8 * scale;
        canvas.drawLine(
          Offset(box.left + bodyPad, y + 2 * scale),
          Offset(box.right - bodyPad, y + 2 * scale),
          linePaint,
        );
        y += 9 * scale;
      }
      y += l.gap * scale;
    }
    canvas.restore();
  }

  /// 打卡卡片顶部青绿标题条：时钟 + 「时间打卡」 + 右侧白色时间胶囊
  static void _drawPunchHeader(
    Canvas canvas,
    Rect box,
    RRect rrect,
    double headerH,
    double bodyPad,
    String time,
    double scale,
    double alpha,
  ) {
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      Rect.fromLTWH(box.left, box.top, box.width, headerH),
      Paint()..color = kPunchTeal.withOpacity(alpha),
    );

    final white = Colors.white.withOpacity(alpha);
    final iconC = Offset(box.left + bodyPad + 8 * scale, box.top + headerH / 2);
    final clockR = 8 * scale;
    final stroke = Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale;
    canvas.drawCircle(iconC, clockR, stroke);
    canvas.drawLine(iconC, iconC + Offset(0, -clockR * 0.55), stroke);
    canvas.drawLine(iconC, iconC + Offset(clockR * 0.45, 0), stroke);

    final tag = TextPainter(
      text: TextSpan(
          text: '时间打卡',
          style: TextStyle(
              fontSize: 10.5 * scale,
              fontWeight: FontWeight.w600,
              color: white)),
      textDirection: TextDirection.ltr,
    )..layout();
    tag.paint(
      canvas,
      Offset(iconC.dx + clockR + 5 * scale, box.top + (headerH - tag.height) / 2),
    );

    final timeTp = TextPainter(
      text: TextSpan(
          text: time,
          style: TextStyle(
              fontSize: 15 * scale,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F1B1B).withOpacity(alpha))),
      textDirection: TextDirection.ltr,
    )..layout();
    final capW = timeTp.width + 16 * scale;
    final capH = headerH - 10 * scale;
    final capRect = Rect.fromLTWH(
        box.right - bodyPad - capW, box.top + 5 * scale, capW, capH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(capRect, Radius.circular(4 * scale)),
      Paint()..color = white,
    );
    timeTp.paint(
      canvas,
      Offset(capRect.left + 8 * scale, capRect.top + (capH - timeTp.height) / 2),
    );
    canvas.restore();
  }

  /// 画「印刻」品牌 logo：一个空心圆（取景器）+ 中心圆点（快门），象征相机
  static void _drawLogo(
      Canvas canvas, Offset center, double size, Color color) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.16;
    canvas.drawCircle(center, size * 0.5, stroke);
    final dot = Paint()..color = color;
    canvas.drawCircle(center, size * 0.18, dot);
  }

  static void _drawPin(Canvas canvas, Offset p, double size, Color color) {
    final fill = Paint()..color = color;
    canvas.drawCircle(
        Offset(p.dx, p.dy - size * 0.55), size * 0.36, fill);
    final path = Path()
      ..moveTo(p.dx - size * 0.26, p.dy - size * 0.30)
      ..lineTo(p.dx + size * 0.26, p.dy - size * 0.30)
      ..lineTo(p.dx, p.dy + size * 0.08)
      ..close();
    canvas.drawPath(path, fill);
  }
}
