import 'package:ecommerce_eddy/features/admin/controllers/product_controller.dart';
import 'package:ecommerce_eddy/features/admin/controllers/wishlist_controller.dart';
import 'package:ecommerce_eddy/features/user/cart/cart_controller.dart';
import 'package:ecommerce_eddy/features/user/cart/cart_screen.dart';
import 'package:ecommerce_eddy/features/user/wishlist/wishlist_screen.dart';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController searchController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  String selectedCategory = 'All';
  String searchQuery = '';
  bool _isContentLoading = true;

  @override
  void initState() {
    super.initState();
    // Fetch products when the screen initializes
    final ProductController productController = Get.find<ProductController>();
    
    // Always show content loader for 1 second when screen first loads
    // or if products are empty, fetch them
    if (productController.products.isEmpty) {
      productController.fetchProducts().then((_) {
        // Hide loader after products are loaded
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            setState(() {
              _isContentLoading = false;
            });
          }
        });
      });
    } else {
      // Products are already loaded, but still show brief loader
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) {
          setState(() {
            _isContentLoading = false;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  List<Product> getFilteredProducts(ProductController productController) {
    List<Product> products = List.from(productController.products);

    if (searchQuery.isNotEmpty) {
      products = products
          .where(
            (product) =>
                product.name.toLowerCase().contains(
                  searchQuery.toLowerCase(),
                ) ||
                product.description.toLowerCase().contains(
                  searchQuery.toLowerCase(),
                ),
          )
          .toList();
    }

    if (selectedCategory != 'All') {
      products = products.where((product) => product.category == selectedCategory).toList();
    }

    return products;
  }

  @override
  Widget build(BuildContext context) {
    final ProductController productController = Get.find<ProductController>();
    final CartController cartController = Get.find<CartController>();
    final WishlistController wishlistController = Get.find<WishlistController>();
    final localizations = AppLocalizations.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context, listen: true);

    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.deepPurple,
        title: Text(localizations?.translate('app_name') ?? 'UniStore'),
        actions: [
          Obx(
            () => IconButton(
              icon: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.favorite_border,
                    size: 26,
                    color: Colors.deepPurple,
                  ),
                  if (wishlistController.wishlistItems.isNotEmpty)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Text(
                          wishlistController.wishlistItems.length.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              onPressed: () => Get.to(() => const WishlistScreen()),
            ),
          ),
          Obx(
            () => IconButton(
              icon: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.shopping_bag_outlined,
                    size: 26,
                    color: Colors.deepPurple,
                  ),
                  if (cartController.itemCount > 0)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Text(
                          cartController.itemCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              onPressed: () => Get.to(() => const CartScreen()),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: _isContentLoading
          ? const Center(child: CircularProgressIndicator())
          : Obx(() {
              if (productController.isLoading) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (productController.error.isNotEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        localizations?.translate('error_loading_products') ?? 'Error loading products',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        productController.error,
                        style: TextStyle(
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => productController.fetchProducts(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(localizations?.translate('try_again') ?? 'Try Again'),
                      ),
                    ],
                  ),
                );
              }

              return SingleChildScrollView(
                controller: scrollController,
                child: Column(
                  children: [
                    // Welcome Banner
                    Container(
                      height: 200,
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Colors.deepPurple, Colors.purple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -50,
                            top: -50,
                            child: Container(
                              width: 150,
                              height: 150,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(75),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  localizations?.translate('welcome_to_app') ?? 'Welcome to UniStore!',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  localizations?.translate('discover_products') ?? 'Discover amazing products at great prices',
                                  style: TextStyle(color: Colors.white70, fontSize: 16),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () {
                                    scrollController.animateTo(
                                      400,
                                      duration: const Duration(milliseconds: 500),
                                      curve: Curves.easeInOut,
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.deepPurple,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(25),
                                    ),
                                  ),
                                  child: Text(localizations?.translate('shop_now') ?? 'Shop Now'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Categories Section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            localizations?.translate('categories') ?? 'Categories',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 40,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children:
                                  [
                                    'All',
                                    'Electronics',
                                    'Clothing',
                                    'Footwear',
                                    'Accessories',
                                    'Bags',
                                    'Laptopsleeves',
                                  ].map((category) {
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 10),
                                      child: FilterChip(
                                        label: Text(category),
                                        selected: selectedCategory == category,
                                        onSelected: (selected) {
                                          setState(() {
                                            selectedCategory = category;
                                          });
                                        },
                                        selectedColor: Colors.deepPurple.withOpacity(
                                          0.2,
                                        ),
                                        labelStyle: TextStyle(
                                          color: selectedCategory == category
                                              ? Colors.deepPurple
                                              : Colors.grey[700],
                                          fontWeight: selectedCategory == category
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Stats Cards
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.inventory_2_outlined,
                                    color: Colors.blue[600],
                                    size: 30,
                                  ),
                                  const SizedBox(height: 8),
                                  Obx(
                                    () => Text(
                                      '${productController.products.length}',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    localizations?.translate('products') ?? 'Products',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.green[50],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.shopping_cart_outlined,
                                    color: Colors.green[600],
                                    size: 30,
                                  ),
                                  const SizedBox(height: 8),
                                  Obx(
                                    () => Text(
                                      '${cartController.itemCount}',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    localizations?.translate('in_cart') ?? 'In Cart',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.purple[50],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.star_outline,
                                    color: Colors.purple[600],
                                    size: 30,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    '4.8',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    localizations?.translate('rating') ?? 'Rating',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Products Section Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            localizations?.translate('all_products') ?? 'All Products',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),

                    // Products Grid
                    Obx(() {
                      final crossAxisCount = MediaQuery.of(context).size.width > 600
                          ? 3
                          : 2;
                      final filteredProducts = getFilteredProducts(productController);

                      if (filteredProducts.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                searchQuery.isNotEmpty || selectedCategory != 'All'
                                    ? localizations?.translate('no_products_match') ?? 'No products found matching your criteria'
                                    : localizations?.translate('no_products_available') ?? 'No products available',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        );
                      }

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(10),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.7,
                        ),
                        itemCount: filteredProducts.length,
                        itemBuilder: (context, index) {
                          return ProductCard(
                            product: filteredProducts[index],
                            cartController: cartController,
                            wishlistController: wishlistController,
                          );
                        },
                      );
                    }),
                  ],
                ),
              );
            }),
      floatingActionButton: Obx(() {
        if (!productController.isLoading && productController.error.isEmpty && !_isContentLoading) {
          return FloatingActionButton(
            onPressed: () {
              scrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
              );
            },
            backgroundColor: Colors.deepPurple,
            child: const Icon(Icons.keyboard_arrow_up, color: Colors.white),
          );
        }
        return const SizedBox.shrink();
      }),
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  final CartController cartController;
  final WishlistController wishlistController;

  const ProductCard({
    super.key,
    required this.product,
    required this.cartController,
    required this.wishlistController,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: Container(
                    decoration: BoxDecoration(color: Colors.grey[100]),
                    child: Image.network(
                      product.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[200],
                          child: const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              size: 40,
                              color: Colors.grey,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Text(
                            product.description,
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${localizations?.translate('currency_symbol') ?? 'Ksh'} ${product.price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepPurple,
                              ),
                            ),
                            InkWell(
                              onTap: () => cartController.addToCart(product),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.deepPurple,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.add_shopping_cart,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Obx(
                () => InkWell(
                  onTap: () => wishlistController.toggleWishlist(product),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      wishlistController.isProductInWishlist(product)
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: wishlistController.isProductInWishlist(product)
                          ? Colors.red
                          : Colors.grey,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}