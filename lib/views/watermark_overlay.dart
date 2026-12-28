import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/watermark_settings.dart';
import '../core/watermark_spec.dart';

/// 水印实时预览组件（可拖动，基于与导出相同的 WMSpec）
class WatermarkOverlay extends StatefulWidget {
  final WatermarkSettings settings;
  final bool isEditor;
  final double wmX;
  final double wmY;
  final void Function(double x, double y) onDrag;
  final double boxWidth; // 容器宽度（用于缩放基准）
  final double boxHeight;

  const WatermarkOverlay({
    super.key,
    required this.settings,
    required this.isEditor,
    required this.wmX,
    required this.wmY,
    required this.onDrag,
    required this.boxWidth,
    required this.boxHeight,
  });

  @override
  State<WatermarkOverlay> createState() => _WatermarkOverlayState();
}

class _WatermarkOverlayState extends State<WatermarkOverlay> {
  double? _baseX, _baseY;

  @override
  Widget build(BuildContext context) {
    final spec = makeWMSpec(widget.settings);
    final scale = widget.boxWidth / 390.0;
    final x = widget.boxWidth * widget.wmX;
    final y = widget.boxHeight * widget.wmY;

    final hasHeader = spec.headerTime != null;
    return Positioned(
      left: x,
      top: y,
      child: GestureDetector(
        onPanStart: (_) {
          _baseX = widget.wmX;
          _baseY = widget.wmY;
        },
        onPanUpdate: (d) {
          if (_baseX == null || _baseY == null) return;
          final nx = _baseX! + d.delta.dx / widget.boxWidth;
          final ny = _baseY! + d.delta.dy / widget.boxHeight;
          widget.onDrag(
            nx.clamp(0.02, 0.82),
            ny.clamp(0.04, 0.88),
          );
        },
        onPanEnd: (_) {
          _baseX = null;
          _baseY = null;
        },
        child: Opacity(
          opacity: spec.alpha,
          child: Transform.rotate(
            angle: spec.rotation * 3.1415926 / 180,
            child: Container(
              constraints: BoxConstraints(minWidth: spec.minWidth * scale),
              padding: hasHeader
                  ? EdgeInsets.zero
                  : EdgeInsets.all(spec.padding * scale),
              decoration: BoxDecoration(
                color: spec.background,
                border: spec.border != null
                    ? Border.all(
                        color: spec.border!, width: spec.borderWidth * scale)
                    : null,
                borderRadius:
                    BorderRadius.circular(spec.cornerRadius * scale),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (spec.headerTime != null)
                    _PunchHeader(time: spec.headerTime!, scale: scale),
                  Padding(
                    padding: hasHeader
                        ? EdgeInsets.symmetric(
                            horizontal: spec.bodyPadding * scale)
                        : EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final line in spec.lines)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding:
                                    EdgeInsets.only(bottom: line.gap * scale),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                  children: [
                                    if (line.label.isNotEmpty) ...[
                                      Text(
                                        line.label,
                                        style: TextStyle(
                                          fontSize: line.size * scale,
                                          fontWeight: FontWeight.w500,
                                          color: line.labelColor ?? kPunchTeal,
                                        ),
                                      ),
                                      SizedBox(width: 4 * scale),
                                    ],
                                    if (line.logo)
                                      Padding(
                                        padding:
                                            EdgeInsets.only(right: 3 * scale),
                                        child: _LogoMark(
                                            size: line.size * 0.9 * scale,
                                            color: line.color),
                                      ),
                                    if (line.pinIcon)
                                      Padding(
                                        padding:
                                            EdgeInsets.only(right: 3 * scale),
                                        child: Icon(Icons.location_on,
                                            size: line.size * 0.85 * scale,
                                            color: line.color),
                                      ),
                                    Text(
                                      line.text,
                                      style: TextStyle(
                                        fontSize: line.size * scale,
                                        fontWeight: line.weight,
                                        letterSpacing: spec.letterSpacing * scale,
                                        color: line.color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (line.divider)
                                Padding(
                                  padding: EdgeInsets.only(bottom: 9 * scale),
                                  child: Container(
                                    height: 0.8 * scale,
                                    width: double.infinity,
                                    color: line.color.withOpacity(0.32),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 打卡卡片顶部青绿标题条（与导出 Canvas 绘制一致）
class _PunchHeader extends StatelessWidget {
  final String time;
  final double scale;
  const _PunchHeader({required this.time, required this.scale});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: kPunchHeaderHeight * scale,
      padding: EdgeInsets.symmetric(horizontal: 10 * scale),
      color: kPunchTeal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.schedule, size: 17 * scale, color: Colors.white),
              SizedBox(width: 4 * scale),
              Text('时间打卡',
                  style: TextStyle(
                      fontSize: 10.5 * scale,
                      fontWeight: FontWeight.w600,
                      color: Colors.white)),
            ],
          ),
          Container(
            padding:
                EdgeInsets.symmetric(horizontal: 8 * scale, vertical: 2 * scale),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4 * scale),
            ),
            child: Text(time,
                style: TextStyle(
                    fontSize: 15 * scale,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F1B1B))),
          ),
        ],
      ),
    );
  }
}

/// 品牌 Logo 图标：空心圆（取景器）+ 中心圆点（快门），与导出 Canvas 绘制一致
class _LogoMark extends StatelessWidget {
  final double size;
  final Color color;
  const _LogoMark({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LogoPainter(color)),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final Color color;
  _LogoPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.5;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.16,
    );
    canvas.drawCircle(c, size.width * 0.18, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.color != color;
}

/// 解码图片字节为 ui.Image
Future<ui.Image> decodeImage(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}
