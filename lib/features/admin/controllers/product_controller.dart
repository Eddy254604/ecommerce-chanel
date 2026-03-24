import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:ecommerce_eddy/services/cloudinary_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';

class ProductController extends GetxController {
  final RxList<Product> _products = <Product>[].obs;
  final RxBool _isLoading = false.obs;
  final RxString _error = ''.obs;
  List<Product> get products => _products;
  bool get isLoading => _isLoading.value;
  String get error => _error.value;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();
  final ImagePicker _picker = ImagePicker();

  @override
  void onInit() {
    fetchProducts();
    super.onInit();
  }

  // Fetch products from Firebase
  Future<void> fetchProducts() async {
    try {
      _isLoading.value = true;
      _error.value = '';
      final QuerySnapshot snapshot = await _firestore
          .collection('products')
          .orderBy('createdAt', descending: true)
          .get();

      final List<Product> fetchedProducts = snapshot.docs.map((doc) {
        return Product.fromMap(doc.data() as Map<String, dynamic>);
      }).toList();

      _products.assignAll(fetchedProducts);
    } catch (e) {
      final localizations = AppLocalizations.of(Get.context!);
      _error.value = '${localizations?.translate('error_fetching_products') ?? 'Error fetching products'}: $e';
      print('Error fetching products: $e');
    } finally {
      _isLoading.value = false;
    }
  }

  // Pick and upload image to Cloudinary
  Future<String?> pickAndUploadImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );

      if (image != null) {
        _isLoading.value = true;
        final imageUrl = await CloudinaryService.uploadImage(image);
        _isLoading.value = false;
        return imageUrl;
      }
      return null;
    } catch (e) {
      _isLoading.value = false;
      final localizations = AppLocalizations.of(Get.context!);
      Get.snackbar(
        localizations?.translate('error') ?? 'Error',
        '${localizations?.translate('failed_to_upload_image') ?? 'Failed to upload image'}: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    }
  }

  // Add new product
  Future<bool> addProduct({
    required String name,
    required String description,
    required double price,
    required String imageUrl,
    required String category,
    required int stock,
    List<String> tags = const [],
  }) async {
    try {
      _isLoading.value = true;
      _error.value = '';
      final String productId = _uuid.v4();
      final Product newProduct = Product(
        id: productId,
        name: name,
        description: description,
        price: price,
        imageUrl: imageUrl,
        category: category,
        stock: stock,
        createdAt: DateTime.now(),
        isActive: true,
        tags: tags,
      );

      // Add to Firebase
      await _firestore
          .collection('products')
          .doc(productId)
          .set(newProduct.toMap());

      // Add to local list
      _products.insert(0, newProduct);

      final localizations = AppLocalizations.of(Get.context!);
      Get.snackbar(
        localizations?.translate('success') ?? 'Success',
        localizations?.translate('product_added_successfully') ?? 'Product added successfully!',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } catch (e) {
      final localizations = AppLocalizations.of(Get.context!);
      _error.value = '${localizations?.translate('error_adding_product') ?? 'Error adding product'}: $e';
      Get.snackbar(
        localizations?.translate('error') ?? 'Error',
        '${localizations?.translate('failed_to_add_product') ?? 'Failed to add product'}: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  // Update product
  Future<bool> updateProduct(Product updatedProduct) async {
    try {
      _isLoading.value = true;
      _error.value = '';

      // Update in Firebase
      await _firestore
          .collection('products')
          .doc(updatedProduct.id)
          .update(updatedProduct.toMap());

      // Update in local list
      final index = _products.indexWhere((p) => p.id == updatedProduct.id);
      if (index != -1) {
        _products[index] = updatedProduct;
      }

      final localizations = AppLocalizations.of(Get.context!);
      Get.snackbar(
        localizations?.translate('success') ?? 'Success',
        localizations?.translate('product_updated_successfully') ?? 'Product updated successfully!',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } catch (e) {
      final localizations = AppLocalizations.of(Get.context!);
      _error.value = '${localizations?.translate('error_updating_product') ?? 'Error updating product'}: $e';
      Get.snackbar(
        localizations?.translate('error') ?? 'Error',
        '${localizations?.translate('failed_to_update_product') ?? 'Failed to update product'}: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  // Delete product
  Future<bool> deleteProduct(String productId) async {
    try {
      _isLoading.value = true;
      _error.value = '';

      // Delete from Firebase
      await _firestore.collection('products').doc(productId).delete();

      // Remove from local list
      _products.removeWhere((p) => p.id == productId);

      final localizations = AppLocalizations.of(Get.context!);
      Get.snackbar(
        localizations?.translate('success') ?? 'Success',
        localizations?.translate('product_deleted_successfully') ?? 'Product deleted successfully!',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } catch (e) {
      final localizations = AppLocalizations.of(Get.context!);
      _error.value = '${localizations?.translate('error_deleting_product') ?? 'Error deleting product'}: $e';
      Get.snackbar(
        localizations?.translate('error') ?? 'Error',
        '${localizations?.translate('failed_to_delete_product') ?? 'Failed to delete product'}: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  // Toggle product active status
  Future<bool> toggleProductStatus(String productId) async {
    try {
      final product = _products.firstWhere((p) => p.id == productId);
      final updatedProduct = product.copyWith(isActive: !product.isActive);
      return await updateProduct(updatedProduct);
    } catch (e) {
      final localizations = AppLocalizations.of(Get.context!);
      Get.snackbar(
        localizations?.translate('error') ?? 'Error',
        '${localizations?.translate('failed_to_update_product_status') ?? 'Failed to update product status'}: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  // Search products
  List<Product> searchProducts(String query) {
    if (query.isEmpty) return _products;
    return _products.where((product) {
      return product.name.toLowerCase().contains(query.toLowerCase()) ||
          product.description.toLowerCase().contains(query.toLowerCase()) ||
          product.category.toLowerCase().contains(query.toLowerCase()) ||
          product.tags.any((tag) => tag.toLowerCase().contains(query.toLowerCase()));
    }).toList();
  }

  // Filter products by category
  List<Product> getProductsByCategory(String category) {
    return _products.where((product) => product.category == category).toList();
  }

  // Get low stock products
  List<Product> getLowStockProducts({int threshold = 10}) {
    return _products.where((product) => product.stock <= threshold).toList();
  }

  // Get total products count
  int get totalProducts => _products.length;

  // Get active products count
  int get activeProducts => _products.where((p) => p.isActive).length;

  // Get total inventory value
  double get totalInventoryValue {
    return _products.fold(0.0, (sum, product) => sum + (product.price * product.stock));
  }
}