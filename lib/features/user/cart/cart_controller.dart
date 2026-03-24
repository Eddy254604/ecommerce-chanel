import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';

class CartController extends GetxController {
  final _cartItems = <Product, int>{}.obs;
  
  Map<Product, int> get cartItems => _cartItems;
  int get itemCount => _cartItems.values.fold(0, (sum, quantity) => sum + quantity);
  double get totalAmount => _cartItems.entries.fold(
    0, 
    (sum, entry) => sum + (entry.key.price * entry.value)
  );

  @override
  void onInit() {
    super.onInit();
    _loadCartItems();
  }

  Future<void> _loadCartItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartJson = prefs.getString('cart_items');
      
      if (cartJson != null) {
        final List<dynamic> cartData = json.decode(cartJson);
        _cartItems.clear();
        
        for (var item in cartData) {
          final product = Product.fromJson(item['product']);
          final quantity = item['quantity'] as int;
          _cartItems[product] = quantity;
        }
        
        update();
      }
    } catch (e) {
      print('Error loading cart items: $e');
    }
  }

  Future<void> _saveCartItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<Map<String, dynamic>> cartData = [];
      
      _cartItems.forEach((product, quantity) {
        cartData.add({
          'product': product.toJson(),
          'quantity': quantity,
        });
      });
      
      await prefs.setString('cart_items', json.encode(cartData));
    } catch (e) {
      print('Error saving cart items: $e');
    }
  }

  void addToCart(Product product, {bool showSnackBar = true}) {
    final localizations = AppLocalizations.of(Get.context!);
    
    if (_cartItems.containsKey(product)) {
      _cartItems[product] = _cartItems[product]! + 1;
    } else {
      _cartItems[product] = 1;
    }
    
    _saveCartItems();
    update();
    
    if (showSnackBar) {
      Get.snackbar(
        localizations?.translate('added_to_cart') ?? 'Added to Cart',
        '${product.name} ${localizations?.translate('added_to_your_cart') ?? 'added to your cart'}',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  void removeFromCart(Product product) {
    if (_cartItems.containsKey(product)) {
      if (_cartItems[product]! > 1) {
        _cartItems[product] = _cartItems[product]! - 1;
      } else {
        _cartItems.remove(product);
      }
      
      _saveCartItems();
      update();
    }
  }

  void removeProductCompletely(Product product) {
    final localizations = AppLocalizations.of(Get.context!);
    
    if (_cartItems.containsKey(product)) {
      _cartItems.remove(product);
      _saveCartItems();
      update();
      
      Get.snackbar(
        localizations?.translate('removed_from_cart') ?? 'Removed from Cart',
        '${product.name} ${localizations?.translate('removed_from_your_cart') ?? 'removed from your cart'}',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  void clearCart() {
    final localizations = AppLocalizations.of(Get.context!);
    
    _cartItems.clear();
    _saveCartItems();
    update();
    
    Get.snackbar(
      localizations?.translate('cart_cleared') ?? 'Cart Cleared',
      localizations?.translate('all_items_removed') ?? 'All items have been removed from your cart',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  bool isInCart(Product product) {
    return _cartItems.containsKey(product);
  }

  int getProductQuantity(Product product) {
    return _cartItems[product] ?? 0;
  }
}