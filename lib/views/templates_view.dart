import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/watermark_spec.dart';
import '../models/watermark_settings.dart';

/// 模板页：6 套水印预览与一键套用
class TemplatesView extends StatelessWidget {
  const TemplatesView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('水印模板'), centerTitle: true),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.82,
        children: [
          for (final t in WatermarkTemplate.values)
            _TemplateCard(
              template: t,
              selected: state.settings.template == t,
              settings: state.settings,
              onTap: () => state.update(() => state.settings.template = t),
            ),
        ],
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final WatermarkTemplate template;
  final bool selected;
  final WatermarkSettings settings;
  final VoidCallback onTap;

  const _TemplateCard({
    required this.template,
    required this.selected,
    required this.settings,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final mock = WatermarkSettings()
      ..template = template
      ..customDate = settings.customDate;
    final spec = makeWMSpec(mock);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF17181C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: selected ? const Color(0xFFFFD60A) : Colors.white12,
              width: selected ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF526D92), Color(0xFFD9A57E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: _MiniPreview(spec: spec, k: 0.55),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(template.name,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? const Color(0xFFFFD60A) : Colors.white)),
                  const SizedBox(height: 2),
                  Text(template.desc,
                      style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPreview extends StatelessWidget {
  final WMSpec spec;
  final double k;
  const _MiniPreview({required this.spec, required this.k});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: spec.alpha,
      child: Transform.rotate(
        angle: spec.rotation * 3.1415926 / 180,
        child: Container(
          constraints: BoxConstraints(minWidth: spec.minWidth * k),
          padding: EdgeInsets.all(spec.padding * k),
          decoration: BoxDecoration(
            color: spec.background,
            border: spec.border != null
                ? Border.all(color: spec.border!, width: spec.borderWidth * k)
                : null,
            borderRadius: BorderRadius.circular(spec.cornerRadius * k),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in spec.lines)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: l.gap * k),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (l.logo)
                            Icon(Icons.camera_alt,
                                size: l.size * 0.95 * k, color: l.color),
                          if (l.pinIcon)
                            Icon(Icons.location_on,
                                size: l.size * 0.85 * k, color: l.color),
                          Text(l.text,
                              style: TextStyle(
                                  fontSize: l.size * k,
                                  fontWeight: l.weight,
                                  letterSpacing: spec.letterSpacing * k,
                                  color: l.color)),
                        ],
                      ),
                    ),
                    if (l.divider)
                      Padding(
                        padding: EdgeInsets.only(bottom: 9 * k),
                        child: Container(
                          height: 0.8 * k,
                          width: double.infinity,
                          color: l.color.withOpacity(0.32),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
