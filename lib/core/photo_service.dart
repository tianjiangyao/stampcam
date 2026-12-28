import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';

/// 相册写入与图片选择封装
class PhotoService {
  static const MethodChannel _gallery = MethodChannel('com.stampcam.app/gallery');

  /// 保存图片字节到相册（调用原生 MediaStore，无需第三方相册插件）
  static Future<bool> saveToGallery(Uint8List bytes) async {
    if (await Permission.photos.request().isDenied &&
        await Permission.storage.request().isDenied) {
      // Android 10+ 通过 MediaStore 写入自己的图片无需存储权限，继续尝试
    }
    try {
      final saved = await _gallery.invokeMethod<String>('saveImage', bytes);
      return saved != null && saved.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// 从相册选择图片，返回原图字节
  static Future<Uint8List?> pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 100);
    if (file == null) return null;
    return file.readAsBytes();
  }

  /// 拍照（用于「导入加印」里的快速拍照入口，主相机用 camera 插件）
  static Future<Uint8List?> takePhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.camera, imageQuality: 100);
    if (file == null) return null;
    return file.readAsBytes();
  }
}
