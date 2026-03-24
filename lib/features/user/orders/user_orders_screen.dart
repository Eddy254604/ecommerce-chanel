import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';
import 'package:ecommerce_eddy/core/models/order_model.dart';
import 'package:ecommerce_eddy/services/auth_service.dart';
import 'package:ecommerce_eddy/features/user/orders/user_order_controller.dart';

class UserOrdersScreen extends StatefulWidget {
  const UserOrdersScreen({super.key});

  @override
  State<UserOrdersScreen> createState() => _UserOrdersScreenState();
}

class _UserOrdersScreenState extends State<UserOrdersScreen> {
  final UserOrderController orderController = Get.put(UserOrderController());
  final AuthService authService = Get.find<AuthService>();
  OrderStatus? _selectedFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeOrders();
    });
  }

  void _initializeOrders() async {
    await Future.delayed(Duration(milliseconds: 100));
    await orderController.loadUserOrders();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context, listen: true);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(localizations?.translate('my_orders') ?? 'My Orders'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => orderController.loadUserOrders(),
          ),
          // Filter dropdown
          PopupMenuButton<OrderStatus>(
            icon: Icon(Icons.filter_list),
            onSelected: (OrderStatus status) {
              setState(() {
                _selectedFilter = status;
              });
            },
            itemBuilder: (BuildContext context) {
              return [
                PopupMenuItem(
                  value: null,
                  child: Text(localizations?.translate('all_orders') ?? 'All Orders'),
                ),
                PopupMenuItem(
                  value: OrderStatus.pending,
                  child: Text(localizations?.translate('pending') ?? 'Pending'),
                ),
                PopupMenuItem(
                  value: OrderStatus.processing,
                  child: Text(localizations?.translate('processing') ?? 'Processing'),
                ),
                PopupMenuItem(
                  value: OrderStatus.completed,
                  child: Text(localizations?.translate('completed') ?? 'Completed'),
                ),
                PopupMenuItem(
                  value: OrderStatus.delivered,
                  child: Text(localizations?.translate('delivered') ?? 'Delivered'),
                ),
                PopupMenuItem(
                  value: OrderStatus.cancelled,
                  child: Text(localizations?.translate('cancelled') ?? 'Cancelled'),
                ),
              ];
            },
          ),
        ],
      ),
      body: Obx(() {
        // Show loading indicator
        if (orderController.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        // Check if user is logged in
        if (!authService.isLoggedIn) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  localizations?.translate('login_to_view_orders') ?? 'Please log in to view your orders',
                  style: const TextStyle(fontSize: 18),
                ),
              ],
            ),
          );
        }

        final ordersToShow = _selectedFilter != null 
            ? orderController.getOrdersByStatus(_selectedFilter!)
            : orderController.userOrders;

        if (ordersToShow.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  _selectedFilter != null 
                    ? '${localizations?.translate('no') ?? 'No'} ${_getStatusText(_selectedFilter!)} ${localizations?.translate('orders') ?? 'orders'}'
                    : localizations?.translate('no_orders_found') ?? 'No orders found',
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 8),
                Text(
                  localizations?.translate('start_shopping') ?? 'Start shopping to see your orders here',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            await orderController.loadUserOrders();
          },
          child: ListView.builder(
            itemCount: ordersToShow.length,
            itemBuilder: (context, index) {
              final order = ordersToShow[index];
              return UserOrderCard(order: order);
            },
          ),
        );
      }),
    );
  }

  String _getStatusText(OrderStatus status) {
    final localizations = AppLocalizations.of(context);
    
    switch (status) {
      case OrderStatus.pending:
        return localizations?.translate('pending') ?? 'Pending';
      case OrderStatus.successful:
        return localizations?.translate('successful') ?? 'Successful';
      case OrderStatus.failed:
        return localizations?.translate('failed') ?? 'Failed';
      case OrderStatus.cancelled:
        return localizations?.translate('cancelled') ?? 'Cancelled';
      case OrderStatus.processing:
        return localizations?.translate('processing') ?? 'Processing';
      case OrderStatus.completed:
        return localizations?.translate('completed') ?? 'Completed';
      case OrderStatus.delivered:
        return localizations?.translate('delivered') ?? 'Delivered';
      default:
        return localizations?.translate('unknown') ?? 'Unknown';
    }
  }
}

class UserOrderCard extends StatefulWidget {
  final Order order;

  const UserOrderCard({super.key, required this.order});

  @override
  State<UserOrderCard> createState() => _UserOrderCardState();
}

class _UserOrderCardState extends State<UserOrderCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      child: InkWell(
        onTap: () {
          setState(() {
            _isExpanded = !_isExpanded;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${localizations?.translate('order') ?? 'Order'} #${widget.order.id.substring(0, 8)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          DateFormat('MMM dd, yyyy HH:mm').format(widget.order.orderTime),
                          style: TextStyle(color: Colors.grey[600], fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Chip(
                        label: Text(
                          _getStatusText(widget.order.status).toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                        ),
                        backgroundColor: widget.order.statusColor,
                      ),
                      Text(
                        'Ksh${widget.order.totalAmount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: Colors.grey[600],
                  ),
                ],
              ),
              
              const SizedBox(height: 8),
              
              // Basic info (always visible)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${widget.order.items.fold(0, (sum, item) => sum + item.quantity)} ${localizations?.translate('items') ?? 'items'}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  if (widget.order.deliveryAddress != null)
                    Text(
                      widget.order.deliveryAddress!,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                ],
              ),
              
              // Expanded content
              if (_isExpanded) ...[
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                
                // Order items
                _buildInfoSection(
                  localizations?.translate('order_items') ?? 'Order Items',
                  [],
                ),
                const SizedBox(height: 8),
                ...widget.order.items.map((item) => _buildOrderItem(item, localizations)),
                
                const SizedBox(height: 16),
                
                // Order summary
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localizations?.translate('order_summary') ?? 'Order Summary',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      _buildSummaryRow(
                        localizations?.translate('total_items') ?? 'Total Items', 
                        '${widget.order.items.fold(0, (sum, item) => sum + item.quantity)}'
                      ),
                      _buildSummaryRow(
                        localizations?.translate('order_status') ?? 'Order Status', 
                        _getStatusText(widget.order.status)
                      ),
                      _buildSummaryRow(
                        localizations?.translate('order_date') ?? 'Order Date', 
                        DateFormat('yyyy-MM-dd HH:mm').format(widget.order.orderTime)
                      ),
                      if (widget.order.mpesaCode != null)
                        _buildSummaryRow(
                          localizations?.translate('mpesa_code') ?? 'M-Pesa Code', 
                          widget.order.mpesaCode!
                        ),
                      if (widget.order.specialInstructions != null)
                        _buildSummaryRow(
                          localizations?.translate('instructions') ?? 'Instructions', 
                          widget.order.specialInstructions!
                        ),
                      const Divider(height: 20),
                      _buildSummaryRow(
                        localizations?.translate('total_amount') ?? 'Total Amount',
                        'Ksh${widget.order.totalAmount.toStringAsFixed(2)}',
                        isBold: true,
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Action buttons for user
                if (widget.order.status == OrderStatus.pending) ...[
                  Text(
                    '${localizations?.translate('order_actions') ?? 'Order Actions'}:',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showCancelConfirmation(context, localizations),
                    icon: Icon(Icons.cancel_outlined, size: 18),
                    label: Text(localizations?.translate('cancel_order') ?? 'Cancel Order'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _getStatusText(OrderStatus status) {
    final localizations = AppLocalizations.of(context);
    
    switch (status) {
      case OrderStatus.pending:
        return localizations?.translate('pending') ?? 'Pending';
      case OrderStatus.successful:
        return localizations?.translate('successful') ?? 'Successful';
      case OrderStatus.failed:
        return localizations?.translate('failed') ?? 'Failed';
      case OrderStatus.cancelled:
        return localizations?.translate('cancelled') ?? 'Cancelled';
      case OrderStatus.processing:
        return localizations?.translate('processing') ?? 'Processing';
      case OrderStatus.completed:
        return localizations?.translate('completed') ?? 'Completed';
      case OrderStatus.delivered:
        return localizations?.translate('delivered') ?? 'Delivered';
      default:
        return localizations?.translate('unknown') ?? 'Unknown';
    }
  }

  Widget _buildInfoSection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(item),
        )),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(OrderItem item, AppLocalizations? localizations) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product image
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Colors.grey[100],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                item.productImage,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[200],
                    child: Center(
                      child: Icon(Icons.image_not_supported_outlined, size: 24),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Product details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  item.productDescription,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ksh${item.price.toStringAsFixed(2)} × ${item.quantity}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      'Ksh${item.total.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCancelConfirmation(BuildContext context, AppLocalizations? localizations) {
    final UserOrderController orderController = Get.find<UserOrderController>();
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange),
              SizedBox(width: 8),
              Text(localizations?.translate('cancel_order') ?? 'Cancel Order'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(localizations?.translate('confirm_cancel_order') ?? 'Are you sure you want to cancel this order?'),
              const SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${localizations?.translate('order') ?? 'Order'} #${widget.order.id.substring(0, 8)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('${localizations?.translate('total') ?? 'Total'}: Ksh${widget.order.totalAmount.toStringAsFixed(2)}'),
                    Text('${localizations?.translate('status') ?? 'Status'}: ${_getStatusText(widget.order.status)}'),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('no_keep_order') ?? 'No, Keep Order'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                orderController.cancelOrder(widget.order.id);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
              child: Text(localizations?.translate('yes_cancel') ?? 'Yes, Cancel Order'),
            ),
          ],
        );
      },
    );
  }
}