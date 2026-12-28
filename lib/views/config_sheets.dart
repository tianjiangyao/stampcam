import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';

import '../core/app_state.dart';
import '../core/reverse_geocoder.dart';
import '../core/weather_fetcher.dart';
import '../models/watermark_settings.dart';

/// 腾讯位置服务 key（逆地理编码用）。留空则不请求地名，仅显示经纬度。
const String tencentMapKey = 'Q2ABZ-47RKI-KDSGL-UGN4T-L44JZ-OGBRL';

/// 弹出底部配置面板（时间 / 定位 / 模板 / 样式 / 格式）
void showConfigSheet(BuildContext context, String type) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _ConfigSheet(type: type),
  );
}

class _ConfigSheet extends StatefulWidget {
  final String type;
  const _ConfigSheet({required this.type});

  @override
  State<_ConfigSheet> createState() => _ConfigSheetState();
}

class _ConfigSheetState extends State<_ConfigSheet> {
  final _placeCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _weatherCtrl = TextEditingController();
  bool _locating = false;
  ReverseGeoResult? _geoResult;
  List<PoiCandidate> _poiCandidates = const [];

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>().settings;
    _placeCtrl.text = s.place;
    _latCtrl.text = s.latitude;
    _lngCtrl.text = s.longitude;
    _noteCtrl.text = s.note;
    _weatherCtrl.text = s.weather;
  }

  @override
  void dispose() {
    _placeCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _noteCtrl.dispose();
    _weatherCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.settings;
    final title = switch (widget.type) {
      'time' => '设置时间',
      'loc' => '设置定位',
      'tpl' => '选择水印模板',
      'style' => '水印样式',
      'fmt' => '时间显示格式',
      _ => '',
    };

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Column(
            children: [
              Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('完成')),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(18),
                  children: _body(context, state, s),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _body(BuildContext context, AppState state, WatermarkSettings s) {
    switch (widget.type) {
      case 'time':
        return _timeBody(context, state, s);
      case 'loc':
        return _locBody(context, state, s);
      case 'tpl':
        return _tplBody(context, state, s);
      case 'style':
        return _styleBody(context, state, s);
      case 'fmt':
        return _fmtBody(context, state, s);
      default:
        return const [];
    }
  }

  List<Widget> _timeBody(
      BuildContext context, AppState state, WatermarkSettings s) {
    return [
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('此刻')),
          ButtonSegment(value: true, label: Text('自定义时间')),
        ],
        selected: {s.customTimeEnabled},
        onSelectionChanged: (sel) =>
            state.update(() => s.customTimeEnabled = sel.first),
      ),
      if (s.customTimeEnabled) ...[
        const SizedBox(height: 16),
        ListTile(
          leading: const Icon(Icons.calendar_today),
          title: const Text('日期'),
          trailing: Text(s.dateOnly()),
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: s.customDate,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (d != null) {
              state.update(() {
                s.customDate = DateTime(d.year, d.month, d.day,
                    s.customDate.hour, s.customDate.minute, s.customDate.second);
              });
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.access_time),
          title: const Text('时间（时分）'),
          trailing: Text(s.timeOnly()),
          onTap: () async {
            final t = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.fromDateTime(s.customDate),
            );
            if (t != null) {
              state.update(() {
                s.customDate = DateTime(s.customDate.year, s.customDate.month,
                    s.customDate.day, t.hour, t.minute, s.customDate.second);
              });
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.timer),
          title: Text('秒：${s.secondsOnly()}'),
          trailing: SizedBox(
            width: 140,
            child: Slider(
              value: s.customDate.second.toDouble(),
              min: 0,
              max: 59,
              divisions: 59,
              label: s.secondsOnly(),
              onChanged: (v) => state.update(() {
                s.customDate = DateTime(s.customDate.year, s.customDate.month,
                    s.customDate.day, s.customDate.hour, s.customDate.minute, v.round());
              }),
            ),
          ),
        ),
      ],
      const SizedBox(height: 8),
      Text('自定义时间仅作用于画面水印，不会修改手机系统时间。',
          style: TextStyle(fontSize: 11, color: Colors.grey[600])),
    ];
  }

  List<Widget> _locBody(
      BuildContext context, AppState state, WatermarkSettings s) {
    return [
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('自定义定位')),
          ButtonSegment(value: false, label: Text('系统定位')),
        ],
        selected: {s.customLocationEnabled},
        onSelectionChanged: (sel) =>
            state.update(() => s.customLocationEnabled = sel.first),
      ),
      const SizedBox(height: 14),
      if (s.customLocationEnabled) ...[
        TextField(
          controller: _placeCtrl,
          decoration: const InputDecoration(
            labelText: '详细地址 / 地点名称',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => state.update(() => s.place = v),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _latCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: '纬度', border: OutlineInputBorder(), isDense: true),
                onChanged: (v) => state.update(() => s.latitude = v),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _lngCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: '经度', border: OutlineInputBorder(), isDense: true),
                onChanged: (v) => state.update(() => s.longitude = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SegmentedButton<LocationDisplayMode>(
          segments: const [
            ButtonSegment(
                value: LocationDisplayMode.full, label: Text('详细地址')),
            ButtonSegment(value: LocationDisplayMode.city, label: Text('城市')),
            ButtonSegment(
                value: LocationDisplayMode.coordinate, label: Text('经纬度')),
          ],
          selected: {s.locationDisplayMode},
          onSelectionChanged: (sel) =>
              state.update(() => s.locationDisplayMode = sel.first),
        ),
        const SizedBox(height: 14),
        const Text('常用地点',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        for (final p in s.savedPlaces)
          ListTile(
            leading: const Icon(Icons.location_on, color: Colors.red),
            title: Text(p.name, style: const TextStyle(fontSize: 13)),
            subtitle: Text('${p.latitude}°N, ${p.longitude}°E',
                style: const TextStyle(fontSize: 11)),
            dense: true,
            onTap: () {
              state.update(() {
                s.place = p.name;
                s.shortPlace = p.shortName;
                s.latitude = p.latitude;
                s.longitude = p.longitude;
              });
              _placeCtrl.text = p.name;
              _latCtrl.text = p.latitude;
              _lngCtrl.text = p.longitude;
            },
          ),
      ] else ...[
        FilledButton.icon(
          onPressed: _locating ? null : () => _getLocation(context, state, s),
          icon: _locating
              ? const SizedBox(
                  width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.location_searching),
          label: Text(_locating ? '定位中…' : '获取当前位置'),
        ),
        const SizedBox(height: 10),
        Text('系统定位会调用手机 GPS 并反查附近具体地点（园区 / 楼宇 / 公司）；若不想暴露真实位置，请切回「自定义定位」。',
            style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        if (_poiCandidates.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text('附近具体地点 · 点选可校正',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          for (final p in _poiCandidates.take(6))
            ListTile(
              dense: true,
              leading: const Icon(Icons.place_outlined,
                  color: Color(0xFFFFD60A), size: 18),
              title: Text(p.title,
                  style: const TextStyle(fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              subtitle: Text('${p.distanceText}${p.category.isNotEmpty ? ' · ${p.category}' : ''}',
                  style: const TextStyle(fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              trailing: s.place == _geoResult?.addressForPoi(p)
                  ? const Icon(Icons.check,
                      color: Color(0xFFFFD60A), size: 18)
                  : null,
              onTap: () {
                final r = _geoResult;
                state.update(() {
                  s.place = r != null ? r.addressForPoi(p) : p.title;
                });
                _placeCtrl.text = s.place;
              },
            ),
        ],
      ],
    ];
  }

  Future<void> _getLocation(
      BuildContext context, AppState state, WatermarkSettings s) async {
    setState(() => _locating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _snack('请先开启系统定位服务');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _snack('定位权限未开启，可继续手动填写地点');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final lat = pos.latitude;
      final lng = pos.longitude;
      final latStr = lat.toStringAsFixed(6);
      final lngStr = lng.toStringAsFixed(6);

      // 并行：逆地理编码（含附近 POI） + 天气
      final geo = ReverseGeocoder(apiKey: tencentMapKey);
      final results = await Future.wait<dynamic>([
        if (tencentMapKey.isNotEmpty) geo.reverse(lat, lng),
        WeatherFetcher.fetch(lat, lng),
      ]);
      final r = results[0] as ReverseGeoResult?;
      final weather = results[1] as String?;

      _geoResult = r;
      _poiCandidates = r?.pois ?? const [];

      state.update(() {
        s.latitude = latStr;
        s.longitude = lngStr;
        s.place = r?.address ?? '纬度 $latStr, 经度 $lngStr';
        s.shortPlace = r?.displayName ?? '当前位置';
        if (weather != null) {
          s.weather = weather;
          s.showWeather = true;
        }
        s.showCoordinate = true;
      });
      _latCtrl.text = s.latitude;
      _lngCtrl.text = s.longitude;
      _placeCtrl.text = s.place;
      _snack(r != null
          ? '已获取具体位置${r.poiName.isNotEmpty ? '：${r.poiName}' : ''}'
          : '已定位（未获取到地名，可手动填写）');
    } catch (e) {
      _snack('定位失败：$e');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  List<Widget> _tplBody(
      BuildContext context, AppState state, WatermarkSettings s) {
    return [
      for (final t in WatermarkTemplate.values)
        ListTile(
          leading: const Icon(Icons.edit, color: const Color(0xFFFFD60A)),
          title: Text(t.name,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: Text(t.desc, style: const TextStyle(fontSize: 11)),
          trailing: s.template == t
              ? const Icon(Icons.check_circle, color: const Color(0xFFFFD60A))
              : null,
          onTap: () {
            state.update(() => s.template = t);
            Navigator.of(context).pop();
          },
        ),
    ];
  }

  List<Widget> _styleBody(
      BuildContext context, AppState state, WatermarkSettings s) {
    const colors = [
      Colors.white, Colors.black, Color(0xFFFFD60A),
      Color(0xFFFF4D3D), Color(0xFF34C759), Color(0xFF007AFF),
    ];
    return [
      const Text('字体颜色', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 10),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final c in colors)
            GestureDetector(
              onTap: () => state.update(() => s.color = c),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black26, width: 1),
                ),
                child: s.color == c
                    ? const Icon(Icons.check,
                        size: 16, color: Colors.black54)
                    : null,
              ),
            ),
        ],
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Text('字号：${s.fontSize.toInt()}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          Expanded(
            child: Slider(
              value: s.fontSize,
              min: 10,
              max: 22,
              divisions: 12,
              onChanged: (v) => state.update(() => s.fontSize = v),
            ),
          ),
        ],
      ),
      Row(
        children: [
          Text('不透明度：${(s.opacity * 100).toInt()}%',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          Expanded(
            child: Slider(
              value: s.opacity,
              min: 0.4,
              max: 1.0,
              divisions: 12,
              onChanged: (v) => state.update(() => s.opacity = v),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _noteCtrl,
        decoration: const InputDecoration(
          labelText: '自定义备注（防盗/工牌模板使用）',
          border: OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (v) => state.update(() => s.note = v),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _weatherCtrl,
        decoration: const InputDecoration(
          labelText: '天气文字（如：晴 6°C）',
          border: OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (v) => state.update(() => s.weather = v),
      ),
      const SizedBox(height: 8),
      Text('提示：按住水印可拖动到任意角落。',
          style: TextStyle(fontSize: 11, color: Colors.grey[600])),
    ];
  }

  List<Widget> _fmtBody(
      BuildContext context, AppState state, WatermarkSettings s) {
    return [
      for (final f in DateFormatMode.values)
        ListTile(
          title: Text(f.label, style: const TextStyle(fontSize: 14)),
          subtitle: Text(f.raw, style: const TextStyle(fontSize: 11)),
          trailing: s.dateFormat == f
              ? const Icon(Icons.check, color: const Color(0xFFFFD60A))
              : null,
          onTap: () {
            state.update(() => s.dateFormat = f);
            Navigator.of(context).pop();
          },
        ),
    ];
  }
}
