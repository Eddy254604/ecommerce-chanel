import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/features/admin/controllers/product_controller.dart';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final ProductController _productController = Get.find<ProductController>();
  final TextEditingController _searchController = TextEditingController();
  
  String _searchQuery = '';
  bool _isScreenLoading = true;

  @override
  void initState() {
    super.initState();
    // Simulate loading delay
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _isScreenLoading = false;
        });
      }
    });
  }

  // Get all unique categories
  List<String> get _allCategories {
    final Set<String> categories = {};
    for (var product in _productController.products) {
      categories.add(product.category);
    }
    return categories.toList()..sort();
  }

  // Get products for a specific category
  List<Product> _getProductsForCategory(String category) {
    return _productController.products
        .where((product) => product.category == category)
        .toList();
  }

  // Get filtered products based on search query
  List<Product> get _filteredProducts {
    if (_searchQuery.isEmpty) {
      return _productController.products;
    }
    return _productController.products.where((product) {
      return product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          product.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          product.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          product.tags.any((tag) => tag.toLowerCase().contains(_searchQuery.toLowerCase()));
    }).toList();
  }

  // Get filtered categories based on search (only show categories that have matching products)
  List<String> get _filteredCategories {
    if (_searchQuery.isEmpty) {
      return _allCategories;
    }
    
    final Set<String> matchingCategories = {};
    for (var product in _filteredProducts) {
      matchingCategories.add(product.category);
    }
    return matchingCategories.toList()..sort();
  }

  void _showProductDetails(Product product, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return Dialog(
          backgroundColor: theme.dialogBackgroundColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      product.imageUrl,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 200,
                          color: Colors.grey[200],
                          child: const Icon(Icons.image_not_supported, size: 50),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Product Name and Status
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: product.isActive ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          product.isActive 
                            ? localizations?.translate('active') ?? 'Active' 
                            : localizations?.translate('inactive') ?? 'Inactive',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  
                  // Category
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
                  const SizedBox(height: 12),
                  
                  // Price and Stock
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              localizations?.translate('price') ?? 'Price',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                            ),
                            Text(
                              'Ksh ${product.price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              localizations?.translate('stock') ?? 'Stock',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                            ),
                            Text(
                              '${product.stock} ${localizations?.translate('units') ?? 'units'}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: product.stock <= 10 ? Colors.red : theme.textTheme.bodyLarge?.color ?? Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  // Description
                  Text(
                    localizations?.translate('description') ?? 'Description',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.description,
                    style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                  ),
                  const SizedBox(height: 12),
                  
                  // Tags
                  if (product.tags.isNotEmpty) ...[
                    Text(
                      localizations?.translate('tags') ?? 'Tags',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: product.tags.map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            tag,
                            style: const TextStyle(fontSize: 12),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  
                  // Created Date
                  Text(
                    '${localizations?.translate('created') ?? 'Created'}: ${product.createdAt.day}/${product.createdAt.month}/${product.createdAt.year}',
                    style: TextStyle(
                      color: theme.textTheme.bodyMedium?.color,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Close Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(localizations?.translate('close') ?? 'Close'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context, listen: true);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(localizations?.translate('Product Categories') ?? 'Product Categories'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _productController.fetchProducts(),
          ),
        ],
      ),
      body: _isScreenLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Search Section
                Container(
                  padding: const EdgeInsets.all(16),
                  color: theme.cardColor,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                    decoration: InputDecoration(
                      hintText: localizations?.translate('search_products') ?? 'Search products...',
                      hintStyle: TextStyle(color: theme.textTheme.bodyMedium?.color),
                      prefixIcon: Icon(
                        Icons.search,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: const OutlineInputBorder(),
                      filled: theme.brightness == Brightness.dark,
                      fillColor: theme.brightness == Brightness.dark 
                          ? Colors.grey[800] 
                          : null,
                    ),
                  ),
                ),

                // Products List
                Expanded(
                  child: Obx(() {
                    if (_productController.isLoading) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (_productController.error.isNotEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.red[300],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              localizations?.translate('error_loading_products') ?? 'Error loading products',
                              style: TextStyle(
                                fontSize: 18,
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _productController.error,
                              style: TextStyle(
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => _productController.fetchProducts(),
                              child: Text(localizations?.translate('retry') ?? 'Retry'),
                            ),
                          ],
                        ),
                      );
                    }

                    if (_filteredProducts.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 64,
                              color: theme.textTheme.bodyMedium?.color,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? localizations?.translate('no_products_found') ?? 'No products found'
                                  : localizations?.translate('no_products_match_search') ?? 'No products match your search',
                              style: TextStyle(
                                fontSize: 18,
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _searchQuery.isEmpty 
                          ? _filteredCategories.length 
                          : 1,
                      itemBuilder: (context, categoryIndex) {
                        if (_searchQuery.isNotEmpty) {
                          // Show all matching products in one section when searching
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                localizations?.translate('search_results') ?? 'Search Results',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 250,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _filteredProducts.length,
                                  itemBuilder: (context, index) {
                                    final product = _filteredProducts[index];
                                    return Container(
                                      width: 180,
                                      margin: const EdgeInsets.only(right: 16),
                                      child: _buildProductCard(product, theme, context),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 32),
                            ],
                          );
                        } else {
                          // Show products organized by category when not searching
                          final category = _filteredCategories[categoryIndex];
                          final categoryProducts = _getProductsForCategory(category);
                          
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 250,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: categoryProducts.length,
                                  itemBuilder: (context, index) {
                                    final product = categoryProducts[index];
                                    return Container(
                                      width: 180,
                                      margin: const EdgeInsets.only(right: 16),
                                      child: _buildProductCard(product, theme, context),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 32),
                            ],
                          );
                        }
                      },
                    );
                  }),
                ),
              ],
            ),
    );
  }

  Widget _buildProductCard(Product product, ThemeData theme, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showProductDetails(product, context),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image - Made responsive
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                child: Image.network(
                  product.imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[200],
                      child: const Center(
                        child: Icon(Icons.image_not_supported, size: 40),
                      ),
                    );
                  },
                ),
              ),
            ),
            
            // Product Details
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.category,
                    style: TextStyle(
                      color: Colors.blue,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ksh ${product.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.inventory,
                        size: 14,
                        color: product.stock <= 10 
                            ? Colors.red 
                            : theme.textTheme.bodyMedium?.color,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${product.stock} ${localizations?.translate('in_stock') ?? 'in stock'}',
                        style: TextStyle(
                          fontSize: 12,
                          color: product.stock <= 10 
                              ? Colors.red 
                              : theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}