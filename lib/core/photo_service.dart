import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';

/// 相册写入与图片选择封装
class PhotoService {
  /// 保存图片字节到相册（Android 需存储权限）
  static Future<bool> saveToGallery(Uint8List bytes) async {
    if (await Permission.photos.request().isDenied &&
        await Permission.storage.request().isDenied) {
      // 尝试最后一次申请
    }
    final result = await ImageGallerySaver.saveImage(bytes,
        quality: 100, name: 'stampcam_${DateTime.now().millisecondsSinceEpoch}');
    return result != null && result['isSuccess'] == true;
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
