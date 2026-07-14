import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CloudinaryService {
  // Replace these with your actual Cloudinary details
  static const String cloudName = 'sf8xdqq6';
  static const String uploadPreset = 'fiber_receipts'; // Must be an unsigned preset

  /// Uploads an image to Cloudinary and returns the secure URL
  static Future<String?> uploadImage(Uint8List imageBytes, String fileName) async {
    final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
    
    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(http.MultipartFile.fromBytes('file', imageBytes, filename: fileName));

    try {
      final response = await request.send();
      final responseData = await response.stream.toBytes();
      final responseString = String.fromCharCodes(responseData);
      final jsonMap = jsonDecode(responseString);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonMap['secure_url'];
      } else {
        debugPrint('Cloudinary upload error: ${jsonMap['error']['message']}');
        return null;
      }
    } catch (e) {
      debugPrint('Cloudinary upload exception: $e');
      return null;
    }
  }
}
