import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_state.dart';
import 'views/camera_view.dart';
import 'views/import_view.dart';
import 'views/templates_view.dart';
import 'views/settings_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StampCamApp());
}

class StampCamApp extends StatelessWidget {
  const StampCamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..load(),
      child: MaterialApp(
        title: '印刻 StampCam',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF007AFF),
          scaffoldBackgroundColor: const Color(0xFFF2F3F7),
          fontFamily: 'Roboto',
        ),
        home: const RootView(),
      ),
    );
  }
}

class RootView extends StatefulWidget {
  const RootView({super.key});

  @override
  State<RootView> createState() => _RootViewState();
}

class _RootViewState extends State<RootView> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = const [
      CameraView(),
      ImportView(),
      TemplatesView(),
      SettingsView(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.camera_alt), label: '拍摄'),
          NavigationDestination(icon: Icon(Icons.photo_library), label: '导入'),
          NavigationDestination(icon: Icon(Icons.grid_view), label: '模板'),
          NavigationDestination(icon: Icon(Icons.tune), label: '设置'),
        ],
      ),
    );
  }
}
