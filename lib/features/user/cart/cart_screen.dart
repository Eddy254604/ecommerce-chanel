import 'package:ecommerce_eddy/features/user/cart/cart_controller.dart';
import 'package:ecommerce_eddy/features/admin/controllers/order_controller.dart';
import 'package:ecommerce_eddy/core/models/order_model.dart';
import 'package:ecommerce_eddy/core/models/product_model.dart';
import 'package:ecommerce_eddy/services/auth_service.dart';
import 'package:ecommerce_eddy/services/mpesa_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  // Show payment options (Real vs Simulation)
  void _showPaymentOptions() {
    final localizations = AppLocalizations.of(context);
    
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                localizations?.translate('choose_payment_method') ?? 'Choose Payment Method',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.phone_android, color: Colors.green),
                title: Text(localizations?.translate('mpesa_payment') ?? 'M-Pesa Payment'),
                subtitle: Text(
                  localizations?.translate('mpesa_payment_description') ?? 'Input your phone number and delivery address to proceed',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showCheckoutForm(true);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCheckoutForm(bool isRealPayment) {
    final localizations = AppLocalizations.of(context);
    final formKey = GlobalKey<FormState>();
    String phoneNumber = '';
    String deliveryAddress = '';
    String? specialInstructions;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Icon(Icons.delivery_dining, color: Colors.deepPurple),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            localizations?.translate('delivery_information') ?? 'Delivery Information',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurple,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Phone Number Field
                    TextFormField(
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: localizations?.translate('phone_number') ?? 'Phone Number',
                        hintText: localizations?.translate('phone_placeholder') ?? '07XX XXX XXX',
                        prefixIcon: const Icon(Icons.phone_android, color: Colors.deepPurple),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return localizations?.translate('phone_required') ?? 'Phone number is required';
                        }
                        if (value.length < 9) {
                          return localizations?.translate('invalid_phone') ?? 'Please enter a valid phone number';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        phoneNumber = value.trim();
                      },
                    ),
                    const SizedBox(height: 16),

                    // Delivery Address Field
                    TextFormField(
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: localizations?.translate('delivery_address') ?? 'Delivery Address',
                        hintText: localizations?.translate('address_placeholder') ?? 'Enter your full delivery address',
                        prefixIcon: const Icon(Icons.location_on, color: Colors.deepPurple),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
                        ),
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return localizations?.translate('address_required') ?? 'Delivery address is required';
                        }
                        if (value.length < 10) {
                          return localizations?.translate('address_too_short') ?? 'Please enter a more detailed address';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        deliveryAddress = value.trim();
                      },
                    ),
                    const SizedBox(height: 16),

                    // Special Instructions (Optional)
                    TextFormField(
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: '${localizations?.translate('special_instructions') ?? 'Special Instructions'} (${localizations?.translate('optional') ?? 'Optional'})',
                        hintText: localizations?.translate('instructions_placeholder') ?? 'Any special delivery instructions?',
                        prefixIcon: const Icon(Icons.note, color: Colors.deepPurple),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
                        ),
                        alignLabelWithHint: true,
                      ),
                      onChanged: (value) {
                        specialInstructions = value.trim().isEmpty ? null : value.trim();
                      },
                    ),
                    const SizedBox(height: 24),

                    // Order Summary
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            localizations?.translate('order_summary') ?? 'Order Summary',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.deepPurple,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(localizations?.translate('total_amount') ?? 'Total Amount'),
                              Text(
                                'Ksh${Get.find<CartController>().totalAmount.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.deepPurple,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(localizations?.translate('items') ?? 'Items'),
                              Text('${Get.find<CartController>().itemCount}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.grey),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            child: Text(
                              localizations?.translate('cancel') ?? 'Cancel',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () async {
                              if (formKey.currentState!.validate()) {
                                Navigator.of(context).pop();
                                if (isRealPayment) {
                                  await _processSimulatedPayment(
                                    phoneNumber,
                                    deliveryAddress,
                                    specialInstructions,
                                  );
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            child: Text(
                              '${localizations?.translate('proceed_to') ?? 'Proceed to'} ${isRealPayment ? localizations?.translate('payment') ?? 'Payment' : localizations?.translate('simulation') ?? 'Simulation'}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Convert Product objects to OrderItem objects for the enhanced order system
  List<OrderItem> _convertCartItemsToOrderItems(Map<Product, int> cartItems) {
    final List<OrderItem> orderItems = [];
    cartItems.forEach((product, quantity) {
      orderItems.add(OrderItem(
        productId: product.id,
        productName: product.name,
        productImage: product.imageUrl,
        productDescription: product.description,
        price: product.price,
        quantity: quantity,
      ));
    });
    return orderItems;
  }

  Future<void> _processSimulatedPayment(
    String phoneNumber,
    String deliveryAddress,
    String? specialInstructions,
  ) async {
    final cartController = Get.find<CartController>();
    final orderController = Get.find<OrderController>();
    final authService = Get.find<AuthService>();
    final localizations = AppLocalizations.of(context);

    // Get actual user data
    final currentUser = authService.currentUser;
    if (currentUser == null) {
      Get.snackbar(
        localizations?.translate('error') ?? 'Error', 
        localizations?.translate('must_be_logged_in') ?? 'You must be logged in to place an order'
      );
      return;
    }

    // Convert cart items to the enhanced OrderItem format
    final orderItems = _convertCartItemsToOrderItems(cartController.cartItems);

    // Create new order with actual user information including delivery address
    final newOrder = Order(
      id: 'ORD${DateTime.now().millisecondsSinceEpoch}',
      items: orderItems,
      totalAmount: cartController.totalAmount,
      customerPhone: phoneNumber,
      customerName: currentUser.displayName ?? localizations?.translate('customer') ?? 'Customer',
      customerEmail: currentUser.email ?? '',
      orderTime: DateTime.now(),
      status: OrderStatus.pending,
      userId: currentUser.uid,
      deliveryAddress: deliveryAddress, // Include delivery address
      specialInstructions: specialInstructions, // Include special instructions
    );

    try {
      // Show loading dialog
      Get.dialog(
        const Center(child: CircularProgressIndicator()),
        barrierDismissible: false,
      );

      // Add order to controller FIRST (this will save it immediately)
      await orderController.addOrder(
        newOrder,
        phoneNumber,
        isRealPayment: true,
      );

      // Then initiate payment (this happens asynchronously)
      final paymentResult = await MpesaService.simulatePayment(
        phoneNumber,
        cartController.totalAmount,
        newOrder.id,
        context,
      );

      Get.back(); // Close loading dialog

      if (paymentResult['success']) {
        // Update order status to successful
        orderController.updateOrderStatus(newOrder.id, OrderStatus.successful);

        // Clear cart
        cartController.clearCart();

        Get.snackbar(
          'Payment Successful',
          'Your order has been placed! M-Pesa code: ${paymentResult['mpesaCode'] ?? ''}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
        );

        Get.back(); // Go back after success
      } else {
        orderController.updateOrderStatus(newOrder.id, OrderStatus.failed);

        Get.snackbar(
          localizations?.translate('payment_failed') ?? 'Payment Failed',
          paymentResult['message'],
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.back(); // Close loading dialog

      // Even if there's an error, the order should still be saved
      orderController.updateOrderStatus(newOrder.id, OrderStatus.failed);

      Get.snackbar(
        localizations?.translate('error') ?? 'Error',
        '${localizations?.translate('error_occurred') ?? 'An error occurred'}: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void _showPaymentStatusDialog(String orderId) {
    final orderController = Get.find<OrderController>();
    final localizations = AppLocalizations.of(context);

    Get.dialog(
      AlertDialog(
        title: Text(localizations?.translate('payment_processing') ?? 'Payment Processing'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(localizations?.translate('waiting_payment_completion') ?? 'Waiting for you to complete payment on your phone...'),
            const SizedBox(height: 16),
            Obx(() {
              final order = orderController.orders.firstWhere(
                (o) => o.id == orderId,
                orElse: () => Order(
                  id: '',
                  items: [],
                  totalAmount: 0,
                  customerPhone: '',
                  customerName: '',
                  customerEmail: '',
                  orderTime: DateTime.now(),
                  status: OrderStatus.pending,
                  userId: '',
                ),
              );

              if (order.status == OrderStatus.successful) {
                Future.delayed(const Duration(milliseconds: 500), () {
                  Get.back(); // Close dialog
                  Get.snackbar(
                    localizations?.translate('payment_successful') ?? 'Payment Successful',
                    localizations?.translate('order_placed_successfully') ?? 'Your order has been placed successfully',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: Colors.green,
                    colorText: Colors.white,
                  );
                  Get.find<CartController>().clearCart();
                  Get.back(); // Go back to previous screen
                });
                return Text(
                  localizations?.translate('payment_successful_redirecting') ?? 'Payment successful! Redirecting...',
                  style: const TextStyle(color: Colors.green),
                );
              } else if (order.status == OrderStatus.failed) {
                return Text(
                  localizations?.translate('payment_failed_try_again') ?? 'Payment failed. Please try again.',
                  style: const TextStyle(color: Colors.red),
                );
              } else if (order.status == OrderStatus.cancelled) {
                return Text(
                  localizations?.translate('payment_cancelled') ?? 'Payment cancelled by user.',
                  style: const TextStyle(color: Colors.orange),
                );
              }
              return Text(localizations?.translate('waiting_payment_confirmation') ?? 'Waiting for payment confirmation...');
            }),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
              orderController.updateOrderStatus(orderId, OrderStatus.cancelled);
            },
            child: Text(localizations?.translate('cancel_payment') ?? 'Cancel Payment'),
          ),
        ],
      ),
      barrierDismissible: false,
    );

    // Periodically check payment status
    Future.delayed(const Duration(seconds: 15), () {
      if (Get.isDialogOpen == true) {
        // orderController.checkPendingPayments();
        Future.delayed(const Duration(seconds: 45), () {
          if (Get.isDialogOpen == true) {
            Get.back();
            Get.snackbar(
              localizations?.translate('timeout') ?? 'Timeout',
              localizations?.translate('payment_confirmation_timeout') ?? 'Payment confirmation taking too long. We will notify you when confirmed.',
              snackPosition: SnackPosition.BOTTOM,
            );
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final CartController cartController = Get.find<CartController>();
    final localizations = AppLocalizations.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context, listen: true);

    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.deepPurple,
        
        title: Text(
          localizations?.translate('my_cart') ?? 'My Cart',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.deepPurple,
            letterSpacing: 0.5,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.deepPurple,),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.deepPurple,),
            onPressed: () {
              if (cartController.itemCount > 0) {
                Get.defaultDialog(
                  title: localizations?.translate('clear_cart') ?? 'Clear Cart',
                  confirmTextColor: Colors.deepPurple,
                  titleStyle: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  content: Text(
                    localizations?.translate('confirm_clear_cart') ?? 'Are you sure you want to clear the cart?',
                    style: const TextStyle(fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  contentPadding: const EdgeInsets.all(20),
                  radius: 10,
                  confirm: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      cartController.clearCart();
                      Navigator.of(Get.overlayContext!).pop();
                    },
                    child: Text(
                      localizations?.translate('yes') ?? 'Yes',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  cancel: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.deepPurple),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => Get.back(),
                    child: Text(
                      localizations?.translate('no') ?? 'No',
                      style: const TextStyle(color: Colors.deepPurple),
                    ),
                  ),
                );
              } else {
                Get.snackbar(
                  localizations?.translate('cart_empty') ?? 'Cart is Empty',
                  localizations?.translate('no_items_to_clear') ?? 'There are no items in your cart to clear.',
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 2),
                  backgroundColor: Colors.deepPurple,
                  colorText: Colors.white,
                  borderRadius: 10,
                  margin: const EdgeInsets.all(10),
                );
              }
            },
          ),
        ],
      ),

      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Obx(() {
              if (cartController.cartItems.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        localizations?.translate('your_cart_empty') ?? 'Your cart is empty',
                        style: TextStyle(fontSize: 20, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        localizations?.translate('add_products_to_cart') ?? 'Add some products to your cart',
                        style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                );
              } else {
                return ListView.builder(
                  itemCount: cartController.cartItems.length,
                  itemBuilder: (context, index) {
                    final product = cartController.cartItems.keys
                        .toList()[index];
                    final quantity = cartController.cartItems[product]!;
                    return CartItemCard(
                      product: product,
                      quantity: quantity,
                      cartController: cartController,
                    );
                  },
                );
              }
            }),
      bottomNavigationBar: _isLoading
          ? const SizedBox.shrink()
          : Obx(() {
              if (cartController.cartItems.isEmpty) {
                return const SizedBox.shrink();
              } else {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        blurRadius: 10,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              localizations?.translate('total') ?? 'Total',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              '${localizations?.translate('currency_symbol') ?? 'Ksh'}${cartController.totalAmount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            elevation: 0,
                            minimumSize: const Size(double.infinity, 55),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: () => _showCheckoutForm(true),
                          child: Text(
                            '${localizations?.translate('checkout_with') ?? 'Checkout with'} M-Pesa',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
            }),
    );
  }
}

// CartItemCard class remains the same as in your original code
class CartItemCard extends StatelessWidget {
  final Product product;
  final int quantity;
  final CartController cartController;

  const CartItemCard({
    Key? key,
    required this.product,
    required this.quantity,
    required this.cartController,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.grey[100],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  product.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[200],
                      child: const Center(
                        child: Icon(Icons.broken_image_outlined, size: 40),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            cartController.removeProductCompletely(product),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.red,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${localizations?.translate('currency_symbol') ?? 'Ksh'}${product.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF5368E9),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () =>
                                  cartController.removeFromCart(product),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                child: const Icon(
                                  Icons.remove,
                                  color: Colors.black,
                                  size: 18,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Text(
                                quantity.toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF5368E9),
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => cartController.addToCart(
                                product,
                                showSnackBar: false,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF5368E9),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.add,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Expanded(
                        child: Text(
                          '${localizations?.translate('total') ?? 'Total'}: ${localizations?.translate('currency_symbol') ?? 'Ksh'}${(product.price * quantity).toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          overflow: TextOverflow.ellipsis,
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