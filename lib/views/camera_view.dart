import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/app_state.dart';
import '../core/photo_service.dart';
import '../core/watermark_renderer.dart';
import 'watermark_overlay.dart';
import 'import_view.dart';
import 'config_sheets.dart';

class CameraView extends StatefulWidget {
  const CameraView({super.key});

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> {
  List<CameraDescription>? _cameras;
  CameraController? _controller;
  bool _ready = false;
  bool _gridOn = false;
  bool _torchOn = false;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        setState(() => _error = '相机权限未开启，请到系统设置中允许，或使用「导入」功能');
        return;
      }
      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        setState(() => _error = '未检测到可用相机');
        return;
      }
      _controller = CameraController(_cameras!.first, ResolutionPreset.high,
          enableAudio: false);
      await _controller!.initialize();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = '相机启动失败：$e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    if (_controller == null || !_controller!.value.isInitialized || _saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      final file = await _controller!.takePicture();
      final bytes = await file.readAsBytes();
      final state = context.read<AppState>();
      final img = await decodeImage(bytes);
      final out = await WatermarkRenderer.renderToBytes(
          image: img, settings: state.settings, isEditor: false);
      final ok = await PhotoService.saveToGallery(out);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? '已拍摄并添加水印 · 已保存到相册' : '保存失败，请检查存储权限'),
        duration: const Duration(seconds: 2),
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('拍摄失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2 || _controller == null) return;
    final idx = _controller!.description.lensDirection == CameraLensDirection.back
        ? 1
        : 0;
    await _controller!.dispose();
    _controller = CameraController(_cameras![idx], ResolutionPreset.high,
        enableAudio: false);
    await _controller!.initialize();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _error.isNotEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70)),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_ready && _controller != null)
                          CameraPreview(_controller!),
                        if (_gridOn) const _GridOverlay(),
                        LayoutBuilder(
                          builder: (context, c) {
                            return Stack(
                              children: [
                                WatermarkOverlay(
                                  settings: state.settings,
                                  isEditor: false,
                                  wmX: state.settings.cameraWmX,
                                  wmY: state.settings.cameraWmY,
                                  boxWidth: c.maxWidth,
                                  boxHeight: c.maxHeight,
                                  onDrag: (x, y) => state.update(() {
                                    state.settings.cameraWmX = x;
                                    state.settings.cameraWmY = y;
                                  }),
                                ),
                              ],
                            );
                          },
                        ),
                        Positioned(
                          top: 8,
                          left: 12,
                          right: 12,
                          child: Row(
                            children: [
                              _CircleBtn(
                                icon: _torchOn ? Icons.flash_on : Icons.flash_off,
                                active: _torchOn,
                                onTap: () async {
                                  if (_controller == null) return;
                                  _torchOn = !_torchOn;
                                  await _controller!
                                      .setFlashMode(_torchOn
                                          ? FlashMode.torch
                                          : FlashMode.off);
                                  setState(() {});
                                },
                              ),
                              const SizedBox(width: 10),
                              const _CircleBtn(icon: Icons.timer_outlined, active: false),
                              const Spacer(),
                              InkWell(
                                onTap: () => setState(() => _gridOn = !_gridOn),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color: Colors.white24, width: 1),
                                  ),
                                  child: Row(children: [
                                    Icon(Icons.grid_4x4,
                                        size: 15,
                                        color: _gridOn
                                            ? Colors.yellow
                                            : Colors.white),
                                    const SizedBox(width: 5),
                                    Text('构图线',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: _gridOn
                                                ? Colors.yellow
                                                : Colors.white)),
                                  ]),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 10,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _ChipBtn(
                                    icon: Icons.schedule,
                                    title: state.settings.formattedTime(),
                                    highlight: true,
                                    onTap: () => showConfigSheet(context, 'time')),
                                const SizedBox(width: 8),
                                _ChipBtn(
                                    icon: Icons.location_on,
                                    title: state.settings.shortPlace,
                                    highlight: true,
                                    onTap: () => showConfigSheet(context, 'loc')),
                                const SizedBox(width: 8),
                                _ChipBtn(
                                    icon: Icons.edit,
                                    title: state.settings.template.name,
                                    highlight: false,
                                    onTap: () => showConfigSheet(context, 'tpl')),
                                const SizedBox(width: 8),
                                _ChipBtn(
                                    icon: Icons.tune,
                                    title: '样式',
                                    highlight: false,
                                    onTap: () => showConfigSheet(context, 'style')),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    color: const Color(0xFF0B0C0F),
                    padding: const EdgeInsets.only(top: 14, bottom: 10),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('照片',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.yellow)),
                            const SizedBox(width: 22),
                            InkWell(
                              onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => const ImportView())),
                              child: Text('导入加印',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.grey[400])),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            InkWell(
                              onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => const ImportView())),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                      colors: [Colors.orange, Colors.red]),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.photo,
                                    color: Colors.white, size: 22),
                              ),
                            ),
                            GestureDetector(
                              onTap: _capture,
                              child: Container(
                                width: 70,
                                height: 70,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 3),
                                ),
                                child: Container(
                                  decoration: const BoxDecoration(
                                      shape: BoxShape.circle, color: Colors.white),
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: _switchCamera,
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white12,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.cameraswitch,
                                    color: Colors.white, size: 22),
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
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback? onTap;
  const _CircleBtn({required this.icon, required this.active, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.black54,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24, width: 1),
        ),
        child: Icon(icon,
            size: 17,
            color: active ? Colors.yellow : Colors.white),
      ),
    );
  }
}

class _ChipBtn extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool highlight;
  final VoidCallback onTap;
  const _ChipBtn(
      {required this.icon,
      required this.title,
      required this.highlight,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = highlight ? Colors.yellow : Colors.white;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.46),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: highlight
                  ? Colors.yellow.withValues(alpha: 0.7)
                  : Colors.white24,
              width: 1),
        ),
        child: Row(children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: color)),
          ),
        ]),
      ),
    );
  }
}

class _GridOverlay extends StatelessWidget {
  const _GridOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _GridPainter(),
        size: Size.infinite,
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1;
    for (var i = 1; i <= 2; i++) {
      final x = size.width / 3 * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      final y = size.height / 3 * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
