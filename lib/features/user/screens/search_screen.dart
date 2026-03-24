import 'package:ecommerce_eddy/features/admin/controllers/wishlist_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/features/admin/controllers/product_controller.dart';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:ecommerce_eddy/features/user/products/product_detail_screen.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final ProductController _productController = Get.find<ProductController>();
  final WishlistController _wishlistController = Get.find<WishlistController>();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _selectedSort = 'Relevance';
  double _minPrice = 0;
  double _maxPrice = 10000;
  bool _showFilters = false;

  List<String> get _categories {
    final Set<String> categories = {'All'};
    categories.addAll(_productController.products.map((p) => p.category));
    return categories.toList();
  }

  List<Product> get _filteredProducts {
    List<Product> filtered = _productController.products;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((product) =>
        product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        product.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        product.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        product.tags.any((tag) => tag.toLowerCase().contains(_searchQuery.toLowerCase()))
      ).toList();
    }

    // Apply category filter
    if (_selectedCategory != 'All') {
      filtered = filtered.where((p) => p.category == _selectedCategory).toList();
    }

    // Apply price filter
    filtered = filtered.where((p) => p.price >= _minPrice && p.price <= _maxPrice).toList();

    // Apply sorting
    filtered = _sortProducts(filtered);

    return filtered;
  }

  List<Product> _sortProducts(List<Product> products) {
    switch (_selectedSort) {
      case 'Price: Low to High':
        products.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'Price: High to Low':
        products.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'Name: A to Z':
        products.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'Name: Z to A':
        products.sort((a, b) => b.name.compareTo(a.name));
        break;
      case 'Newest First':
        products.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'Relevance':
      default:
        // Relevance sorting (products that match search query better come first)
        if (_searchQuery.isNotEmpty) {
          products.sort((a, b) {
            final aMatches = _getMatchScore(a);
            final bMatches = _getMatchScore(b);
            return bMatches.compareTo(aMatches);
          });
        }
        break;
    }
    return products;
  }

  int _getMatchScore(Product product) {
    int score = 0;
    final query = _searchQuery.toLowerCase();
    
    if (product.name.toLowerCase().contains(query)) score += 3;
    if (product.category.toLowerCase().contains(query)) score += 2;
    if (product.description.toLowerCase().contains(query)) score += 1;
    if (product.tags.any((tag) => tag.toLowerCase().contains(query))) score += 2;
    
    return score;
  }

  @override
  void initState() {
    super.initState();
    _productController.fetchProducts();
    // Focus on search field when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).requestFocus(_searchFocusNode);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _clearSearch() {
    setState(() {
      _searchQuery = '';
      _searchController.clear();
    });
  }

  void _showProductDetails(Product product) {
    Get.to(() => ProductDetailScreen(product: product));
  }

  void _applyFilters() {
    setState(() {
      _showFilters = false;
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedCategory = 'All';
      _selectedSort = 'Relevance';
      _minPrice = 0;
      _maxPrice = 10000;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context, listen: true);

    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.deepPurple,
        title: Text(localizations?.translate('Search Products') ?? 'Search Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              setState(() {
                _showFilters = !_showFilters;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: localizations?.translate('search_placeholder') ?? 'Search products, categories, brands...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearSearch,
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),

          // Filters Panel
          if (_showFilters) _buildFiltersPanel(theme, localizations),

          // Results Count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Obx(() => Text(
                  '${_filteredProducts.length} ${localizations?.translate('products_found') ?? 'products found'}',
                  style: TextStyle(
                    color: theme.textTheme.bodyMedium?.color,
                    fontSize: 14,
                  ),
                )),
                if (!_showFilters)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _showFilters = true;
                      });
                    },
                    child: Text(localizations?.translate('filters') ?? 'Filters'),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Products Grid
          Expanded(
            child: Obx(() {
              if (_productController.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (_productController.products.isEmpty) {
                return _buildEmptyState(theme, localizations);
              }

              if (_filteredProducts.isEmpty) {
                return _buildNoResultsState(theme, localizations);
              }

              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.7,
                ),
                itemCount: _filteredProducts.length,
                itemBuilder: (context, index) {
                  final product = _filteredProducts[index];
                  return _buildProductCard(product, theme, localizations);
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersPanel(ThemeData theme, AppLocalizations? localizations) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: theme.cardColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                localizations?.translate('filters') ?? 'Filters',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: _resetFilters,
                child: Text(localizations?.translate('reset') ?? 'Reset'),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Category Filter
          Text(localizations?.translate('category') ?? 'Category', style: const TextStyle(fontWeight: FontWeight.bold)),
          DropdownButtonFormField<String>(
            value: _selectedCategory,
            items: _categories.map((String category) {
              return DropdownMenuItem<String>(
                value: category,
                child: Text(category),
              );
            }).toList(),
            onChanged: (String? newValue) {
              setState(() {
                _selectedCategory = newValue!;
              });
            },
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12),
            ),
          ),

          const SizedBox(height: 16),

          // Price Range Filter
          Text(localizations?.translate('price_range') ?? 'Price Range', style: const TextStyle(fontWeight: FontWeight.bold)),
          RangeSlider(
            values: RangeValues(_minPrice, _maxPrice),
            min: 0,
            max: 10000,
            divisions: 100,
            labels: RangeLabels(
              '${localizations?.translate('currency_symbol') ?? 'Ksh'} ${_minPrice.toInt()}',
              '${localizations?.translate('currency_symbol') ?? 'Ksh'} ${_maxPrice.toInt()}',
            ),
            onChanged: (RangeValues values) {
              setState(() {
                _minPrice = values.start;
                _maxPrice = values.end;
              });
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${localizations?.translate('currency_symbol') ?? 'Ksh'} ${_minPrice.toInt()}'),
              Text('${localizations?.translate('currency_symbol') ?? 'Ksh'} ${_maxPrice.toInt()}'),
            ],
          ),

          const SizedBox(height: 16),

          // Sort Filter
          Text(localizations?.translate('sort_by') ?? 'Sort By', style: const TextStyle(fontWeight: FontWeight.bold)),
          DropdownButtonFormField<String>(
            value: _selectedSort,
            items: [
              'Relevance',
              'Price: Low to High',
              'Price: High to Low',
              'Name: A to Z',
              'Name: Z to A',
              'Newest First',
            ].map((String sort) {
              return DropdownMenuItem<String>(
                value: sort,
                child: Text(sort),
              );
            }).toList(),
            onChanged: (String? newValue) {
              setState(() {
                _selectedSort = newValue!;
              });
            },
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12),
            ),
          ),

          const SizedBox(height: 16),

          // Apply Filters Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _applyFilters,
              child: Text(localizations?.translate('apply_filters') ?? 'Apply Filters'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product, ThemeData theme, AppLocalizations? localizations) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Stack(
        children: [
          InkWell(
            onTap: () => _showProductDetails(product),
            borderRadius: BorderRadius.circular(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Image
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Image.network(
                    product.imageUrl,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 120,
                        color: Colors.grey[200],
                        child: const Icon(Icons.image_not_supported, size: 40),
                      );
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product Name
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

                      // Category
                      Text(
                        product.category,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      const SizedBox(height: 4),

                      // Price
                      Text(
                        '${localizations?.translate('currency_symbol') ?? 'Ksh'} ${product.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Stock Status
                      Row(
                        children: [
                          Icon(
                            Icons.inventory,
                            size: 12,
                            color: product.stock > 0 ? Colors.green : Colors.red,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            product.stock > 0 
                              ? localizations?.translate('in_stock') ?? 'In Stock' 
                              : localizations?.translate('out_of_stock') ?? 'Out of Stock',
                            style: TextStyle(
                              fontSize: 11,
                              color: product.stock > 0 ? Colors.green : Colors.red,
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
          // Wishlist button
          Positioned(
            top: 8,
            right: 8,
            child: Obx(
              () => InkWell(
                onTap: () => _wishlistController.toggleWishlist(product),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _wishlistController.isProductInWishlist(product)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: _wishlistController.isProductInWishlist(product)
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
    );
  }

  Widget _buildEmptyState(ThemeData theme, AppLocalizations? localizations) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: theme.textTheme.bodyMedium?.color,
          ),
          const SizedBox(height: 16),
          Text(
            localizations?.translate('no_products_available') ?? 'No products available',
            style: TextStyle(
              fontSize: 18,
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            localizations?.translate('check_back_later') ?? 'Check back later for new products',
            style: TextStyle(
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState(ThemeData theme, AppLocalizations? localizations) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: theme.textTheme.bodyMedium?.color,
          ),
          const SizedBox(height: 16),
          Text(
            localizations?.translate('no_products_found') ?? 'No products found',
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            localizations?.translate('try_different_search') ?? 'Try different search terms or filters',
            style: TextStyle(
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _resetFilters,
            child: Text(localizations?.translate('reset_filters') ?? 'Reset Filters'),
          ),
        ],
      ),
    );
  }
}