import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:ecommerce_eddy/core/models/category_model.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';

class AdminController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  String _translate(String key) {
    final localizations = AppLocalizations.of(Get.context!);
    return localizations?.translate(key) ?? key;
  }

  // Create a new product
  Future<void> createProduct(Product product, List<XFile> imageFiles) async {
    try {
      // Upload images to Firebase Storage
      List<String> imageUrls = [];

      for (int i = 0; i < imageFiles.length; i++) {
        File imageFile = File(imageFiles[i].path);
        String fileName =
            'products/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';

        // Upload to Firebase Storage
        TaskSnapshot snapshot = await _storage.ref(fileName).putFile(imageFile);
        String downloadUrl = await snapshot.ref.getDownloadURL();

        if (i == 0) {}
        imageUrls.add(downloadUrl);
      }

      // Save product to Firestore
      _firestore.collection('products');

      Get.snackbar(
        _translate('success'),
        _translate('product_added_successfully'),
      );
    } catch (e) {
      Get.snackbar(
        _translate('error'),
        '${_translate('error_adding_product')}: $e',
      );
      rethrow;
    }
  }

  // Update a product
  Future<void> updateProduct(Product product, List<XFile>? newImages) async {
    try {
      List<String> imageUrls = List.from(product.imageUrl as Iterable);

      // If new images are provided, upload them
      if (newImages != null && newImages.isNotEmpty) {
        for (int i = 0; i < newImages.length; i++) {
          File imageFile = File(newImages[i].path);
          String fileName =
              'products/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';

          // Upload to Firebase Storage
          TaskSnapshot snapshot = await _storage
              .ref(fileName)
              .putFile(imageFile);
          String downloadUrl = await snapshot.ref.getDownloadURL();

          if (i == 0 && imageUrls.isEmpty) {}
          imageUrls.add(downloadUrl);
        }
      }

      // Update product in Firestore
      _firestore.collection('products');

      Get.snackbar(
        _translate('success'),
        _translate('product_updated_successfully'),
      );
    } catch (e) {
      Get.snackbar(
        _translate('error'),
        '${_translate('error_updating_product')}: $e',
      );
      rethrow;
    }
  }

  // Delete a product
  Future<void> deleteProduct(String productId) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'isActive': false,
        'updatedAt': DateTime.now(),
      });

      Get.snackbar(
        _translate('success'),
        _translate('product_deleted_successfully'),
      );
    } catch (e) {
      Get.snackbar(
        _translate('error'),
        '${_translate('error_deleting_product')}: $e',
      );
      rethrow;
    }
  }

  // Create a new category
  Future<void> createCategory(Category category, XFile imageFile) async {
    try {
      // Upload image to Firebase Storage
      File image = File(imageFile.path);
      String fileName =
          'categories/${DateTime.now().millisecondsSinceEpoch}.jpg';

      // Upload to Firebase Storage
      TaskSnapshot snapshot = await _storage.ref(fileName).putFile(image);
      String imageUrl = await snapshot.ref.getDownloadURL();

      // Update category with image URL
      Category categoryWithImage = category.copyWith(imageUrl: imageUrl);

      // Save category to Firestore
      await _firestore
          .collection('categories')
          .doc(categoryWithImage.id)
          .set(categoryWithImage.toMap());

      Get.snackbar(
        _translate('success'),
        _translate('category_created_successfully') ?? 'Category created successfully',
      );
    } catch (e) {
      Get.snackbar(
        _translate('error'),
        '${_translate('error_creating_category') ?? 'Failed to create category'}: $e',
      );
      rethrow;
    }
  }

  // Pick images from gallery
  Future<List<XFile>> pickImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
      return images;
    } catch (e) {
      Get.snackbar(
        _translate('error'),
        '${_translate('failed_to_upload_image')}: $e',
      );
      return [];
    }
  }

  // Pick a single image from gallery
  Future<XFile?> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
      return image;
    } catch (e) {
      Get.snackbar(
        _translate('error'),
        '${_translate('failed_to_upload_image')}: $e',
      );
      return null;
    }
  }
}