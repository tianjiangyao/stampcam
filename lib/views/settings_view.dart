import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../models/watermark_settings.dart';
import 'config_sheets.dart';

/// 设置页：水印元素开关 + 默认行为 + 导出说明
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('设置'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionTitle('水印内容'),
          Card(
            child: Column(
              children: [
                _ToggleRow(
                  icon: Icons.schedule,
                  color: const Color(0xFFF5C518),
                  title: '日期与时间',
                  subtitle: '显示自定义时间',
                  value: s.showDate,
                  onChanged: (v) => state.update(() => s.showDate = v),
                ),
                _ToggleRow(
                  icon: Icons.location_on,
                  color: const Color(0xFFF5C518),
                  title: '地点名称',
                  subtitle: '显示自定义定位地址',
                  value: s.showLocation,
                  onChanged: (v) => state.update(() => s.showLocation = v),
                ),
                _ToggleRow(
                  icon: Icons.public,
                  color: const Color(0xFFF5C518),
                  title: '经纬度坐标',
                  subtitle: '额外显示 GPS 坐标数值',
                  value: s.showCoordinate,
                  onChanged: (v) => state.update(() => s.showCoordinate = v),
                ),
                _ToggleRow(
                  icon: Icons.wb_sunny,
                  color: const Color(0xFFF5C518),
                  title: '天气信息',
                  subtitle: s.weather,
                  value: s.showWeather,
                  onChanged: (v) => state.update(() => s.showWeather = v),
                ),
                _ToggleRow(
                  icon: Icons.text_fields,
                  color: const Color(0xFFF5C518),
                  title: '自定义备注',
                  subtitle: s.note,
                  value: s.showNote,
                  onChanged: (v) => state.update(() => s.showNote = v),
                ),
                _ToggleRow(
                  icon: Icons.camera_alt,
                  color: const Color(0xFFF5C518),
                  title: '品牌 Logo',
                  subtitle: '水印中显示「印刻」图标与名称',
                  value: s.showLogo,
                  onChanged: (v) => state.update(() => s.showLogo = v),
                ),
              ],
            ),
          ),
          const _SectionTitle('默认行为'),
          Card(
            child: Column(
              children: [
                _NavRow(
                  icon: Icons.schedule,
                  color: const Color(0xFFF5C518),
                  title: '默认时间模式',
                  value: s.customTimeEnabled ? '自定义时间' : '使用当前时间',
                  onTap: () => showConfigSheet(context, 'time'),
                ),
                _NavRow(
                  icon: Icons.location_on,
                  color: const Color(0xFFF5C518),
                  title: '默认定位模式',
                  value: s.customLocationEnabled ? '自定义地点' : '系统定位',
                  onTap: () => showConfigSheet(context, 'loc'),
                ),
                _NavRow(
                  icon: Icons.calendar_today,
                  color: const Color(0xFFF5C518),
                  title: '时间显示格式',
                  value: s.dateFormat.label,
                  onTap: () => showConfigSheet(context, 'fmt'),
                ),
                _NavRow(
                  icon: Icons.tune,
                  color: const Color(0xFFF5C518),
                  title: '水印样式',
                  value: '字号 ${s.fontSize.toInt()} / 颜色',
                  onTap: () => showConfigSheet(context, 'style'),
                ),
              ],
            ),
          ),
          const _SectionTitle('导出'),
          const Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.photo, color: const Color(0xFFF5C518)),
                  title: Text('输出画质', style: TextStyle(fontSize: 13)),
                  subtitle: Text('原图分辨率 · 无压缩', style: TextStyle(fontSize: 11)),
                  trailing: Text('原图', style: TextStyle(fontSize: 12)),
                ),
                ListTile(
                  leading: Icon(Icons.download, color: const Color(0xFFF5C518)),
                  title: Text('保存到相册', style: TextStyle(fontSize: 13)),
                  subtitle: Text('生成后写入系统相册', style: TextStyle(fontSize: 11)),
                  trailing: Icon(Icons.check_circle, color: const Color(0xFFF5C518), size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '印刻 StampCam · v1.0 · 所有设置与照片均保存在本机，不上传服务器。',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      secondary: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontSize: 13)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
      activeColor: const Color(0xFFFFD60A),
      dense: true,
    );
  }
}

class _NavRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final VoidCallback onTap;
  const _NavRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontSize: 13)),
      subtitle: Text(value,
          style: const TextStyle(fontSize: 11),
          maxLines: 1,
          overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
      dense: true,
    );
  }
}
