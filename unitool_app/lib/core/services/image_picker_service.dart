
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class ImagePickerHelper {
  static final ImagePicker _picker = ImagePicker();

  /// التقاط صورة من المعرض بجودة محسنة ومناسبة لخوادم التخزين
  static Future<File?> pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );
    
    if (pickedFile != null) {
      return File(pickedFile.path);
    }
    return null;
  }
}