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
    if (spec.lines.isEmpty) return;
    final pad = spec.padding * scale;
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
      final wExtra = (l.pinIcon ? 16 * scale : 0) + (l.logo ? fs * 1.3 : 0);
      textWidth = textWidth > tp.width + wExtra ? textWidth : tp.width + wExtra;
      lineHeight += fs * 1.35 + l.gap * scale + (l.divider ? 9 * scale : 0);
    }
    final boxW = (textWidth > spec.minWidth * scale
            ? textWidth
            : spec.minWidth * scale) +
        pad * 2;
    final boxH = lineHeight + pad * 2;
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

    double y = box.top + pad;
    for (final l in spec.lines) {
      final fs = l.size * scale;
      double x = box.left + pad;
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
          Offset(box.left + pad, y + 2 * scale),
          Offset(box.right - pad, y + 2 * scale),
          linePaint,
        );
        y += 9 * scale;
      }
      y += l.gap * scale;
    }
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
