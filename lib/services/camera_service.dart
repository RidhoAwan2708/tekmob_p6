import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class CameraService {
  final ImagePicker _picker = ImagePicker();
  
  // Variabel penampung
  File? imageFile;
  dynamic webImage;

  // Fungsi Ambil Foto
  Future<bool> takePicture() async {
    try {
      final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
      
      if (photo != null) {
        if (kIsWeb) {
          webImage = await photo.readAsBytes();
        } else {
          imageFile = File(photo.path);
        }
        return true; // Berhasil
      }
      return false; // Gagal/Batal
    } catch (e) {
      rethrow;
    }
  }

  // Fungsi untuk mendapatkan path (untuk disimpan ke DB)
  String getImagePath() {
    if (kIsWeb) return 'web_image_${DateTime.now().millisecondsSinceEpoch}';
    return imageFile!.path;
  }
}