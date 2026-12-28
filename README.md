# 印刻 StampCam - 安卓版（Flutter）

自定义定位 + 自定义时间 + 导入图片加水印的相机 App。

## 目录结构
```
lib/
  main.dart                 入口与底部导航
  models/watermark_settings.dart   数据模型与持久化
  core/app_state.dart              全局状态（ChangeNotifier + SharedPreferences）
  core/watermark_spec.dart         6 套水印模板规格
  core/watermark_renderer.dart     水印渲染到原图（离屏 Canvas）
  core/photo_service.dart          相册写入/图片选择
  views/                          相机、导入、编辑、模板、设置、配置面板
```

## 本地打包（需 Android Studio + Flutter SDK）
```
flutter pub get
flutter build apk --release
# 产物：build/app/outputs/flutter-apk/app-release.apk
```

## 云端打包（推荐，无需本机装环境）
1. 把整个 `stampcam_flutter` 目录推送到 GitHub 仓库。
2. GitHub 仓库 → Actions 标签页会自动出现 `Build Android APK` 工作流。
3. 点击 Run workflow（或推送代码自动触发）。
4. 构建完成后，在 Summary 页下载 `stampcam-apk` 产物即可。

## 安装到手机
1. 把 `app-release.apk` 传到安卓手机（微信/QQ 文件传输/数据线均可）。
2. 手机上点开 APK，按提示允许「安装未知来源应用」。
3. 安装完成即可使用。

## 权限说明
- 相机：拍照加水印
- 存储/相册：导入图片、保存水印图片
- 定位：仅「系统定位」模式时使用，默认「自定义定位」不读取 GPS
