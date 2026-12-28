import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_state.dart';
import '../core/photo_service.dart';
import '../core/watermark_renderer.dart';
import 'watermark_overlay.dart';
import 'config_sheets.dart';

/// 导入页：选图进入水印编辑
class ImportView extends StatefulWidget {
  const ImportView({super.key});

  @override
  State<ImportView> createState() => _ImportViewState();
}

class _ImportViewState extends State<ImportView> {
  Uint8List? _pickedBytes;
  ui.Image? _decoded;

  Future<void> _pick() async {
    final bytes = await PhotoService.pickImage();
    if (bytes == null) return;
    setState(() {
      _pickedBytes = bytes;
      _decoded = null;
    });
  }

  void _openEditor() async {
    if (_pickedBytes == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请先选择一张照片')));
      return;
    }
    final img = _decoded ?? await decodeImage(_pickedBytes!);
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EditorView(imageBytes: _pickedBytes!, image: img),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('导入图片'),
        centerTitle: true,
        actions: [
          TextButton(
              onPressed: _pick, child: const Text('从相册选图', style: TextStyle(fontSize: 13)))
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: _pickedBytes == null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.photo_library_outlined,
                              size: 56, color: Colors.grey[400]),
                          const SizedBox(height: 12),
                          const Text('还没有选择照片'),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _pick,
                            icon: const Icon(Icons.add_photo_alternate),
                            label: const Text('选择照片'),
                          ),
                        ],
                      ),
                    )
                  : FutureBuilder<ui.Image>(
                      future: decodeImage(_pickedBytes!),
                      builder: (context, snap) {
                        if (!snap.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        _decoded = snap.data;
                        return LayoutBuilder(
                          builder: (context, c) {
                            final img = snap.data!;
                            final fit = _aspectFit(
                                Size(img.width.toDouble(),
                                    img.height.toDouble()),
                                Size(c.maxWidth, c.maxHeight));
                            return Center(
                              child: SizedBox(
                                width: fit.width,
                                height: fit.height,
                                child: Stack(
                                  children: [
                                    RawImage(image: img, fit: BoxFit.contain),
                                    WatermarkOverlay(
                                      settings: state.settings,
                                      isEditor: true,
                                      wmX: state.settings.editorWmX,
                                      wmY: state.settings.editorWmY,
                                      boxWidth: fit.width,
                                      boxHeight: fit.height,
                                      onDrag: (x, y) => state.update(() {
                                        state.settings.editorWmX = x;
                                        state.settings.editorWmY = y;
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _pickedBytes == null
                        ? null
                        : () => setState(() => _pickedBytes = null),
                    child: const Text('清空'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _openEditor,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('生成水印'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '选中照片后进入水印编辑页，可调整时间、定位、模板与水印位置，导出后自动保存到相册。',
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Size _aspectFit(Size src, Size box) {
    final scale = (box.width / src.width) < (box.height / src.height)
        ? box.width / src.width
        : box.height / src.height;
    return Size(src.width * scale, src.height * scale);
  }
}

/// 水印编辑页
class EditorView extends StatefulWidget {
  final Uint8List imageBytes;
  final ui.Image image;
  const EditorView({super.key, required this.imageBytes, required this.image});

  @override
  State<EditorView> createState() => _EditorViewState();
}

class _EditorViewState extends State<EditorView> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: const Color(0xFF111215),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111215),
        foregroundColor: Colors.white,
        title: const Text('水印编辑', style: TextStyle(fontSize: 16)),
        centerTitle: true,
        leading: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消', style: TextStyle(color: Colors.white))),
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, c) {
                  final fit = _aspectFit(
                      Size(widget.image.width.toDouble(),
                          widget.image.height.toDouble()),
                      Size(c.maxWidth, c.maxHeight));
                  return Center(
                    child: SizedBox(
                      width: fit.width,
                      height: fit.height,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          children: [
                            RawImage(image: widget.image, fit: BoxFit.contain),
                            WatermarkOverlay(
                              settings: state.settings,
                              isEditor: true,
                              wmX: state.settings.editorWmX,
                              wmY: state.settings.editorWmY,
                              boxWidth: fit.width,
                              boxHeight: fit.height,
                              onDrag: (x, y) => state.update(() {
                                state.settings.editorWmX = x;
                                state.settings.editorWmY = y;
                              }),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Container(
            color: const Color(0xFF17181C),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _EditorChip(
                          icon: Icons.schedule,
                          title: state.settings.formattedTime(),
                          onTap: () => showConfigSheet(context, 'time')),
                      const SizedBox(width: 8),
                      _EditorChip(
                          icon: Icons.location_on,
                          title: state.settings.shortPlace,
                          onTap: () => showConfigSheet(context, 'loc')),
                      const SizedBox(width: 8),
                      _EditorChip(
                          icon: Icons.edit,
                          title: state.settings.template.name,
                          onTap: () => showConfigSheet(context, 'tpl')),
                      const SizedBox(width: 8),
                      _EditorChip(
                          icon: Icons.tune,
                          title: '样式',
                          onTap: () => showConfigSheet(context, 'style')),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _buildSliders(state),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => state.resetPosition(isEditor: true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          minimumSize: const Size(0, 44),
                        ),
                        child: const Text('重置位置'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD60A),
                          foregroundColor: const Color(0xFF1D1D1F),
                          minimumSize: const Size(0, 44),
                        ),
                        icon: const Icon(Icons.download),
                        label: Text(_saving ? '保存中…' : '保存图片'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliders(AppState state) {
    final s = state.settings;
    return Column(
      children: [
        Row(
          children: [
            const Icon(Icons.format_size, size: 14, color: Colors.white54),
            const SizedBox(width: 8),
            const Text('大小', style: TextStyle(fontSize: 12, color: Colors.white)),
            Expanded(
              child: Slider(
                value: s.fontSize.clamp(10, 32),
                min: 10,
                max: 32,
                onChanged: (v) => state.update(() => s.fontSize = v),
              ),
            ),
            SizedBox(
              width: 34,
              child: Text(s.fontSize.round().toString(),
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 12, color: Colors.white70)),
            ),
          ],
        ),
        Row(
          children: [
            const Icon(Icons.opacity, size: 14, color: Colors.white54),
            const SizedBox(width: 8),
            const Text('透明度', style: TextStyle(fontSize: 12, color: Colors.white)),
            Expanded(
              child: Slider(
                value: s.opacity.clamp(0.2, 1.0),
                min: 0.2,
                max: 1.0,
                onChanged: (v) => state.update(() => s.opacity = v),
              ),
            ),
            SizedBox(
              width: 34,
              child: Text('${(s.opacity * 100).round()}%',
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 12, color: Colors.white70)),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final state = context.read<AppState>();
    final out = await WatermarkRenderer.renderToBytes(
        image: widget.image, settings: state.settings, isEditor: true);
    final ok = await PhotoService.saveToGallery(out);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? '水印图片已保存到相册' : '保存失败，请检查存储权限'),
    ));
    Navigator.of(context).pop();
  }

  Size _aspectFit(Size src, Size box) {
    final scale = (box.width / src.width) < (box.height / src.height)
        ? box.width / src.width
        : box.height / src.height;
    return Size(src.width * scale, src.height * scale);
  }
}

class _EditorChip extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _EditorChip(
      {required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white12,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white12, width: 1),
        ),
        child: Row(children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 130),
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 12, color: Colors.white)),
          ),
        ]),
      ),
    );
  }
}
