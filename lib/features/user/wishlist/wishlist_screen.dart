import 'package:ecommerce_eddy/features/admin/controllers/wishlist_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/features/user/cart/cart_controller.dart';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:ecommerce_eddy/features/user/products/product_detail_screen.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Simulate loading delay
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final WishlistController wishlistController = Get.find<WishlistController>();
    final CartController cartController = Get.find<CartController>();
    final localizations = AppLocalizations.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context, listen: true);

    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.deepPurple,
        title: Text(localizations?.translate('my_wishlist') ?? 'My Wishlist'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator()) // Same loader as ProfileScreen
          : Obx(() {
              if (wishlistController.wishlistItems.isEmpty) {
                return _buildEmptyWishlist(context, localizations);
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: wishlistController.wishlistItems.length,
                itemBuilder: (context, index) {
                  final product = wishlistController.wishlistItems[index];
                  return _buildWishlistItem(product, wishlistController, cartController, localizations);
                },
              );
            }),
    );
  }

  Widget _buildEmptyWishlist(BuildContext context, AppLocalizations? localizations) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border,
            size: 64,
            color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            localizations?.translate('wishlist_empty') ?? 'Your wishlist is empty',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            localizations?.translate('start_adding_items') ?? 'Start adding items you love!',
            style: TextStyle(
              color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWishlistItem(Product product, WishlistController wishlistController, CartController cartController, AppLocalizations? localizations) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            GestureDetector(
              onTap: () => Get.to(() => ProductDetailScreen(product: product)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  product.imageUrl,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 80,
                      height: 80,
                      color: Colors.grey[200],
                      child: const Icon(Icons.image_not_supported),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Product Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.category,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${localizations?.translate('currency_symbol') ?? 'Ksh'} ${product.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
            // Actions
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => wishlistController.removeFromWishlist(product),
                  tooltip: localizations?.translate('remove_from_wishlist') ?? 'Remove from wishlist',
                ),
                const SizedBox(height: 8),
                IconButton(
                  icon: const Icon(Icons.add_shopping_cart),
                  onPressed: () {
                    cartController.addToCart(product);
                    Get.snackbar(
                      localizations?.translate('added_to_cart') ?? 'Added to Cart',
                      '${product.name} ${localizations?.translate('has_been_added_to_cart') ?? 'has been added to your cart'}',
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  },
                  tooltip: localizations?.translate('add_to_cart') ?? 'Add to cart',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}