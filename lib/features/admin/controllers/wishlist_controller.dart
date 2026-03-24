import 'package:get/get.dart';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class WishlistController extends GetxController {
  final RxList<Product> _wishlistItems = <Product>[].obs;

  List<Product> get wishlistItems => _wishlistItems;

  @override
  void onInit() {
    super.onInit();
    _loadWishlistItems();
  }

  Future<void> _loadWishlistItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final wishlistJson = prefs.getString('wishlist_items');
      
      if (wishlistJson != null) {
        final List<dynamic> wishlistData = json.decode(wishlistJson);
        _wishlistItems.clear();
        
        for (var item in wishlistData) {
          // Convert each item back to Product object
          final product = Product.fromJson(item);
          _wishlistItems.add(product);
        }
        
        update();
      }
    } catch (e) {
      print('Error loading wishlist items: $e');
    }
  }

  Future<void> _saveWishlistItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<Map<String, dynamic>> wishlistData = [];
      
      for (var product in _wishlistItems) {
        wishlistData.add(product.toJson());
      }
      
      await prefs.setString('wishlist_items', json.encode(wishlistData));
    } catch (e) {
      print('Error saving wishlist items: $e');
    }
  }

  bool isProductInWishlist(Product product) {
    return _wishlistItems.any((item) => item.id == product.id);
  }

  void addToWishlist(Product product) {
    if (!isProductInWishlist(product)) {
      _wishlistItems.add(product);
      _saveWishlistItems();
      Get.snackbar(
        'Added to Wishlist',
        '${product.name} has been added to your wishlist',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void removeFromWishlist(Product product) {
    _wishlistItems.removeWhere((item) => item.id == product.id);
    _saveWishlistItems();
    Get.snackbar(
      'Removed from Wishlist',
      '${product.name} has been removed from your wishlist',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void toggleWishlist(Product product) {
    if (isProductInWishlist(product)) {
      removeFromWishlist(product);
    } else {
      addToWishlist(product);
    }
  }
}