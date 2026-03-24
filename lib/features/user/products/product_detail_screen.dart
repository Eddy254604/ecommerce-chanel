import 'package:ecommerce_eddy/features/admin/controllers/wishlist_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:ecommerce_eddy/features/user/cart/cart_controller.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final cartController = Get.find<CartController>();
    final wishlistController = Get.find<WishlistController>();
    final theme = Theme.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context);
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations?.translate('product_details') ?? 'Product Details'),
        actions: [
          Obx(
            () => IconButton(
              icon: Icon(
                wishlistController.isProductInWishlist(product)
                    ? Icons.favorite
                    : Icons.favorite_border,
                color: wishlistController.isProductInWishlist(product)
                    ? Colors.red
                    : null,
              ),
              onPressed: () => wishlistController.toggleWishlist(product),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Hero(
              tag: 'product-image-${product.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  product.imageUrl,
                  height: 300,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 300,
                      color: Colors.grey[200],
                      child: Icon(Icons.image_not_supported, size: 50),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Product Name and Price
            Row(
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${localizations?.translate('currency_symbol') ?? 'Ksh'} ${product.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Category and Stock
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    product.category,
                    style: TextStyle(
                      color: Colors.blue[800],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.inventory,
                  size: 16,
                  color: product.stock > 0 ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 4),
                Text(
                  product.stock > 0 
                    ? localizations?.translate('in_stock') ?? 'In Stock' 
                    : localizations?.translate('out_of_stock') ?? 'Out of Stock',
                  style: TextStyle(
                    color: product.stock > 0 ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Description
            Text(
              localizations?.translate('description') ?? 'Description',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              product.description,
              style: TextStyle(
                fontSize: 16,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),

            const SizedBox(height: 16),

            // Tags
            if (product.tags.isNotEmpty) ...[
              Text(
                localizations?.translate('tags') ?? 'Tags',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: product.tags.map((tag) {
                  return Chip(
                    label: Text(tag),
                    backgroundColor: Colors.grey[200],
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],

            // Add to Cart Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: product.stock > 0
                    ? () {
                        cartController.addToCart(product);
                        Get.snackbar(
                          localizations?.translate('added_to_cart') ?? 'Added to Cart',
                          '${product.name} ${localizations?.translate('has_been_added_to_cart') ?? 'has been added to your cart'}',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                ),
                child: Text(localizations?.translate('add_to_cart') ?? 'Add to Cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}