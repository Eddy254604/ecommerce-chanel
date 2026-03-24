import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';

class CloudinaryService {
  static const String cloudName = 'dt6a3uzym';
  static const String uploadPreset = 'flutter_upload';

  // Upload image to Cloudinary with detailed debugging
  static Future<String> uploadImage(XFile imageFile) async {
    try {
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      
      print('=== CLOUDINARY UPLOAD DEBUG ===');
      print('Cloud Name: $cloudName');
      print('Upload Preset: $uploadPreset');
      print('Endpoint: $uri');
      print('File Name: ${imageFile.name}');
      
      var request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = uploadPreset;

      // Handle web vs mobile file upload
      if (kIsWeb) {
        print('Platform: Web');
        // For web, convert XFile to bytes
        final bytes = await imageFile.readAsBytes();
        print('File Size: ${bytes.length} bytes');
        
        request.files.add(http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: imageFile.name,
        ));
      } else {
        print('Platform: Mobile');
        // For mobile, use file path
        print('File Path: ${imageFile.path}');
        
        // Check if file exists
        final file = File(imageFile.path);
        final exists = await file.exists();
        if (!exists) {
          throw Exception('File does not exist at path: ${imageFile.path}');
        }
        
        final fileSize = await file.length();
        print('File Size: $fileSize bytes');
        
        request.files.add(await http.MultipartFile.fromPath(
          'file',
          imageFile.path,
        ));
      }

      print('Sending request to Cloudinary...');
      
      // Capture the request details before sending
      final requestDetails = {
        'url': uri.toString(),
        'headers': request.headers,
        'fields': request.fields,
        'files': request.files.map((f) => f.filename).toList(),
      };
      
      print('Request Details: ${jsonEncode(requestDetails)}');
      
      var response = await request.send();
      var responseData = await response.stream.toBytes();
      var responseString = String.fromCharCodes(responseData);
      
      print('Response Status: ${response.statusCode}');
      print('Response Body: $responseString');
      
      var jsonResponse = jsonDecode(responseString);

      if (response.statusCode == 200) {
        print('Upload successful! URL: ${jsonResponse['secure_url']}');
        print('=== UPLOAD COMPLETE ===');
        return jsonResponse['secure_url'];
      } else {
        final errorMsg = jsonResponse['error']?['message'] ?? 'Unknown error';
        print('Upload failed with status ${response.statusCode}: $errorMsg');
        print('=== UPLOAD FAILED ===');
        throw Exception('Failed to upload image: $errorMsg (Status: ${response.statusCode})');
      }
    } catch (e) {
      print('Exception during upload: $e');
      print('=== UPLOAD ERROR ===');
      throw Exception('Failed to upload image: $e');
    }
  }

  // Upload multiple images
  static Future<List<String>> uploadImages(List<XFile> imageFiles) async {
    List<String> imageUrls = [];
    for (var imageFile in imageFiles) {
      try {
        final imageUrl = await uploadImage(imageFile);
        imageUrls.add(imageUrl);
      } catch (e) {
        throw Exception('Failed to upload images: $e');
      }
    }
    return imageUrls;
  }
  
  // Test method to validate Cloudinary configuration
  static Future<void> testConfiguration() async {
    print('=== CLOUDINARY CONFIGURATION TEST ===');
    print('Cloud Name: $cloudName');
    print('Upload Preset: $uploadPreset');
    
    // Test if upload preset exists by making a simple request
    try {
      final testUri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/upload_presets/$uploadPreset');
      final response = await http.get(testUri);
      
      print('Upload Preset Check - Status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        print('Upload preset exists and is accessible');
      } else if (response.statusCode == 404) {
        print('ERROR: Upload preset does not exist');
        print('Please create the upload preset in your Cloudinary dashboard');
      } else {
        print('Unexpected response: ${response.body}');
      }
    } catch (e) {
      print('Error testing configuration: $e');
    }
    
    print('=== CONFIGURATION TEST COMPLETE ===');
  }
}