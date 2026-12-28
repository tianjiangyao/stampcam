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
          brightness: Brightness.dark,
          colorSchemeSeed: const Color(0xFFF5C518),
          scaffoldBackgroundColor: const Color(0xFF0A0A0C),
          cardColor: const Color(0xFF17181C),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF0A0A0C),
            foregroundColor: Color(0xFFF2F2F5),
            elevation: 0,
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: const Color(0xFF0B0C0F),
            indicatorColor: const Color(0xFFFFD60A).withOpacity(0.16),
            labelTextStyle: WidgetStateProperty.resolveWith((states) =>
                TextStyle(
                    fontSize: 11,
                    color: states.contains(WidgetState.selected)
                        ? const Color(0xFFFFD60A)
                        : const Color(0xFF8E8E96))),
            iconTheme: WidgetStateProperty.resolveWith((states) =>
                IconThemeData(
                    color: states.contains(WidgetState.selected)
                        ? const Color(0xFFFFD60A)
                        : const Color(0xFF8E8E96))),
          ),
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
