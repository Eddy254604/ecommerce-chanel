import 'package:ecommerce_eddy/features/admin/controllers/product_controller.dart';
import 'package:ecommerce_eddy/features/user/products/add_product_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() => _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  final ProductController _productController = Get.find<ProductController>();
  final TextEditingController _searchController = TextEditingController();
  
  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _showLowStockOnly = false;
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

  List<String> get _categories {
    final Set<String> categories = {'All'};
    categories.addAll(_productController.products.map((p) => p.category));
    return categories.toList();
  }

  List<Product> get _filteredProducts {
    List<Product> filtered = _productController.products;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = _productController.searchProducts(_searchQuery);
    }

    // Apply category filter
    if (_selectedCategory != 'All') {
      filtered = filtered.where((p) => p.category == _selectedCategory).toList();
    }

    // Apply low stock filter
    if (_showLowStockOnly) {
      filtered = filtered.where((p) => p.stock <= 10).toList();
    }

    return filtered;
  }

  // Helper method to get stock status
  String _getStockStatus(Product product) {
    if (product.stock <= 10) {
      return 'Low Stock';
    } else if (product.stock <= 50) {
      return 'Medium Stock';
    } else {
      return 'High Stock';
    }
  }

  // Helper method to get stock status color
  Color _getStockStatusColor(Product product) {
    if (product.stock <= 10) {
      return Colors.red;
    } else if (product.stock <= 50) {
      return Colors.orange;
    } else {
      return Colors.green;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showDeleteDialog(Product product, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.dialogBackgroundColor,
          title: Text(
            localizations?.translate('delete_product') ?? 'Delete Product',
            style: TextStyle(color: theme.textTheme.bodyLarge?.color),
          ),
          content: Text(
            '${localizations?.translate('confirm_delete_product') ?? 'Are you sure you want to delete'} "${product.name}"?',
            style: TextStyle(color: theme.textTheme.bodyMedium?.color),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('cancel') ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _productController.deleteProduct(product.id);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text(localizations?.translate('delete') ?? 'Delete'),
            ),
          ],
        );
      },
    );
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
                  
                  // Product Name and Stock Status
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
                          color: _getStockStatusColor(product),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _getStockStatus(product),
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
                  
                  // Stock Level Indicator
                  Container(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stock Level: ${product.stock} units',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: product.stock / 100, // Assuming 100 is max for visualization
                          backgroundColor: Colors.grey[300],
                          valueColor: AlwaysStoppedAnimation<Color>(_getStockStatusColor(product)),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Low',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              'High',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
                  
                  // Price and Stock Details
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
                                color: _getStockStatusColor(product),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  // Stock Status Information
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getStockStatusColor(product).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: _getStockStatusColor(product).withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: _getStockStatusColor(product),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _getStockStatusMessage(product),
                            style: TextStyle(
                              color: _getStockStatusColor(product),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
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
                  
                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(localizations?.translate('close') ?? 'Close'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            Get.to(() => AddProductScreen(product: product));
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            foregroundColor: Colors.white,
                          ),
                          child: Text(localizations?.translate('edit') ?? 'Edit'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Helper method to get stock status message
  String _getStockStatusMessage(Product product) {
    if (product.stock <= 10) {
      return 'Low stock alert! Consider restocking soon.';
    } else if (product.stock <= 50) {
      return 'Medium stock level. Monitor regularly.';
    } else {
      return 'High stock level. Good inventory position.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context, listen: true);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(localizations?.translate('Product Management') ?? 'Product Management'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _productController.fetchProducts(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.to(() => const AddProductScreen()),
        child: const Icon(Icons.add),
      ),
      body: _isScreenLoading
          ? const Center(child: CircularProgressIndicator()) // Screen loader
          : Column(
              children: [
                // Search and Filter Section
                Container(
                  padding: const EdgeInsets.all(16),
                  color: theme.cardColor,
                  child: Column(
                    children: [
                      // Search Bar
                      TextField(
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
                      const SizedBox(height: 12),
                      
                      // Filters
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedCategory,
                              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                              decoration: InputDecoration(
                                labelText: localizations?.translate('category') ?? 'Category',
                                labelStyle: TextStyle(color: theme.textTheme.bodyMedium?.color),
                                border: const OutlineInputBorder(),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                filled: theme.brightness == Brightness.dark,
                                fillColor: theme.brightness == Brightness.dark 
                                    ? Colors.grey[800] 
                                    : null,
                              ),
                              items: _categories.map((String category) {
                                return DropdownMenuItem<String>(
                                  value: category,
                                  child: Text(
                                    category,
                                    style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                                  ),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                setState(() {
                                  _selectedCategory = newValue!;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CheckboxListTile(
                              title: Text(
                                localizations?.translate('low_stock') ?? 'Low Stock',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: theme.textTheme.bodyLarge?.color,
                                ),
                              ),
                              value: _showLowStockOnly,
                              onChanged: (bool? value) {
                                setState(() {
                                  _showLowStockOnly = value ?? false;
                                });
                              },
                              controlAffinity: ListTileControlAffinity.leading,
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Statistics Row
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: theme.cardColor,
                  child: Row(
                    children: [
                      Expanded(
                        child: Obx(() => _buildStatChip(
                              localizations?.translate('total') ?? 'Total',
                              _productController.totalProducts.toString(),
                              Colors.blue,
                            )),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Obx(() => _buildStatChip(
                              localizations?.translate('high_stock') ?? 'High Stock',
                              _productController.products.where((p) => p.stock > 50).length.toString(),
                              Colors.green,
                            )),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Obx(() => _buildStatChip(
                              localizations?.translate('medium_stock') ?? 'Medium Stock',
                              _productController.products.where((p) => p.stock > 10 && p.stock <= 50).length.toString(),
                              Colors.orange,
                            )),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Obx(() => _buildStatChip(
                              localizations?.translate('low_stock') ?? 'Low Stock',
                              _productController.getLowStockProducts().length.toString(),
                              Colors.red,
                            )),
                      ),
                    ],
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
                              _productController.products.isEmpty
                                  ? localizations?.translate('no_products_found') ?? 'No products found'
                                  : localizations?.translate('no_products_match_filters') ?? 'No products match your filters',
                              style: TextStyle(
                                fontSize: 18,
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _productController.products.isEmpty
                                  ? localizations?.translate('add_first_product') ?? 'Add your first product to get started'
                                  : localizations?.translate('adjust_search_filters') ?? 'Try adjusting your search or filters',
                              style: TextStyle(
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => Get.to(() => const AddProductScreen()),
                              icon: const Icon(Icons.add),
                              label: Text(localizations?.translate('add_product') ?? 'Add Product'),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredProducts.length,
                      itemBuilder: (context, index) {
                        final product = _filteredProducts[index];
                        return _buildProductCard(product, theme, context);
                      },
                    );
                  }),
                ),
              ],
            ),
    );
  }

  Widget _buildStatChip(String label, String value, Color color) {
    Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product, ThemeData theme, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      color: theme.cardColor,
      child: InkWell(
        onTap: () => _showProductDetails(product, context),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Product Image with Stock Status Indicator
              Stack(
                children: [
                  ClipRRect(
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
                  // Stock Status Corner Badge
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getStockStatusColor(product),
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(8),
                          bottomLeft: Radius.circular(8),
                        ),
                      ),
                      child: Text(
                        _getStockStatus(product).split(' ')[0], // Show just "High", "Medium", or "Low"
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              
              // Product Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getStockStatusColor(product),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _getStockStatus(product),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.description,
                      style: TextStyle(
                        color: theme.textTheme.bodyMedium?.color,
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue[100],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            product.category,
                            style: TextStyle(
                              color: Colors.blue[800],
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Ksh ${product.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.inventory,
                          size: 14,
                          color: _getStockStatusColor(product),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${product.stock} ${localizations?.translate('units') ?? 'units'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: _getStockStatusColor(product),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        // Stock Level Indicator (Mini)
                        Container(
                          width: 60,
                          height: 4,
                          child: LinearProgressIndicator(
                            value: product.stock / 100,
                            backgroundColor: Colors.grey[300],
                            valueColor: AlwaysStoppedAnimation<Color>(_getStockStatusColor(product)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Action Buttons (Only Edit and Delete - No activation/deactivation)
              Column(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.edit, 
                      size: 20,
                      color: theme.iconTheme.color,
                    ),
                    onPressed: () => Get.to(() => AddProductScreen(product: product)),
                    tooltip: localizations?.translate('edit') ?? 'Edit',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(height: 8),
                  IconButton(
                    icon: Icon(
                      Icons.info_outline,
                      size: 20,
                      color: _getStockStatusColor(product),
                    ),
                    onPressed: () => _showProductDetails(product, context),
                    tooltip: localizations?.translate('details') ?? 'Details',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(height: 8),
                  IconButton(
                    icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                    onPressed: () => _showDeleteDialog(product, context),
                    tooltip: localizations?.translate('delete') ?? 'Delete',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}