import 'package:ecommerce_eddy/features/admin/controllers/product_controller.dart';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';

class AddProductScreen extends StatefulWidget {
  final Product? product;

  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final ProductController _productController = Get.find<ProductController>();
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();
  
  String? _imageUrl;
  String _selectedCategory = 'Electronics';
  List<String> _tags = [];
  
  final List<String> _categories = [
    'Electronics',
    'Clothing',
    'Bags',
    'Footwear',
    'Accessories',
    'Laptopsleeves',
    'Other'
  ];

  String _translate(String key) {
    final localizations = AppLocalizations.of(context);
    return localizations?.translate(key) ?? key;
  }

  @override
  void initState() {
    super.initState();
    
    // If editing an existing product, pre-fill the form
    if (widget.product != null) {
      final product = widget.product!;
      _nameController.text = product.name;
      _descriptionController.text = product.description;
      _priceController.text = product.price.toString();
      _stockController.text = product.stock.toString();
      _selectedCategory = product.category;
      _imageUrl = product.imageUrl;
      _tags = List.from(product.tags);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final imageUrl = await _productController.pickAndUploadImage();
    if (imageUrl != null) {
      setState(() {
        _imageUrl = imageUrl;
      });
    }
  }

  void _addTag() {
    final tag = _tagsController.text.trim();
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() {
        _tags.add(tag);
        _tagsController.clear();
      });
    }
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
    });
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate() && _imageUrl != null) {
      final ProductController productController = Get.find<ProductController>();
      bool success;
      
      if (widget.product != null) {
        // EDIT EXISTING PRODUCT
        final updatedProduct = Product(
          id: widget.product!.id, // Keep the same ID
          name: _nameController.text,
          description: _descriptionController.text,
          price: double.parse(_priceController.text),
          imageUrl: _imageUrl!,
          category: _selectedCategory,
          stock: int.parse(_stockController.text),
          createdAt: widget.product!.createdAt, // Keep original creation date
          isActive: widget.product!.isActive, // Keep original status
          tags: _tags,
        );
        
        success = await productController.updateProduct(updatedProduct);
      } else {
        // ADD NEW PRODUCT
        success = await productController.addProduct(
          name: _nameController.text,
          description: _descriptionController.text,
          price: double.parse(_priceController.text),
          imageUrl: _imageUrl!,
          category: _selectedCategory,
          stock: int.parse(_stockController.text),
          tags: _tags,
        );
      }
      
      if (success) {
        Get.back();
      }
    } else if (_imageUrl == null) {
      Get.snackbar(
        _translate('error'),
        _translate('select_image_error'),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product != null ? _translate('edit_product') : _translate('add_product')),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          if (widget.product != null)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                _productController.deleteProduct(widget.product!.id);
                Get.back();
              },
            ),
        ],
      ),
      body: Obx(() {
        if (_productController.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                // Image picker section
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              _imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.error, size: 50),
                                );
                              },
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate, size: 50),
                              SizedBox(height: 8),
                              Text(_translate('tap_to_add_image')),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Product Name
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: _translate('product_name'),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return _translate('name_required');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Description
                TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: _translate('description'),
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return _translate('description_required');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Price
                TextFormField(
                  controller: _priceController,
                  decoration: InputDecoration(
                    labelText: '${_translate('price')} (${_translate('currency_symbol')})',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return _translate('price_required');
                    }
                    if (double.tryParse(value) == null) {
                      return _translate('valid_price_required');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Category Dropdown
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  decoration: InputDecoration(
                    labelText: _translate('category'),
                    border: OutlineInputBorder(),
                  ),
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
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return _translate('category_required');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Stock
                TextFormField(
                  controller: _stockController,
                  decoration: InputDecoration(
                    labelText: _translate('stock_quantity'),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return _translate('stock_required');
                    }
                    if (int.tryParse(value) == null) {
                      return _translate('valid_number_required');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Tags
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _tagsController,
                      decoration: InputDecoration(
                        labelText: _translate('tags'),
                        border: OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: _addTag,
                        ),
                      ),
                      onFieldSubmitted: (value) => _addTag(),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _tags.map((tag) {
                        return Chip(
                          label: Text(tag),
                          onDeleted: () => _removeTag(tag),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                
                // Submit Button
                ElevatedButton(
                  onPressed: _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(widget.product != null ? _translate('update_product') : _translate('add_product')),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}