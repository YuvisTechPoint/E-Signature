import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<bool> requestCameraPermission() async {
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      status = await Permission.camera.request();
    }
    return status.isGranted;
  }

  static Future<bool> requestStoragePermission() async {
    var status = await Permission.storage.status;
    if (!status.isGranted) {
      status = await Permission.storage.request();
    }
    
    // For Android 13+
    if (!status.isGranted) {
      var mediaStatus = await Permission.photos.status;
      if (!mediaStatus.isGranted) {
        mediaStatus = await Permission.photos.request();
      }
      return mediaStatus.isGranted;
    }
    
    return status.isGranted;
  }

  static Future<bool> requestManageStoragePermission() async {
    var status = await Permission.manageExternalStorage.status;
    if (!status.isGranted) {
      status = await Permission.manageExternalStorage.request();
    }
    return status.isGranted;
  }

  static Future<bool> requestAllPermissions() async {
    final camera = await requestCameraPermission();
    final storage = await requestStoragePermission();
    await requestManageStoragePermission();
    return camera && storage;
  }
}
