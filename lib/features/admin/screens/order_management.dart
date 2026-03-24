import 'package:ecommerce_eddy/features/admin/controllers/order_controller.dart';
import 'package:ecommerce_eddy/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';

import 'package:ecommerce_eddy/core/models/order_model.dart';

class OrderManagement extends StatefulWidget {
  const OrderManagement({super.key});

  @override
  State<OrderManagement> createState() => _AdminOrderManagementState();
}

class _AdminOrderManagementState extends State<OrderManagement> {
  final OrderController orderController = Get.find<OrderController>();
  final AuthService authService = Get.find<AuthService>();
  OrderStatus? _selectedFilter;

  @override
  void initState() {
    super.initState();
    // Ensure orders are loaded and auth state is properly handled
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeOrders();
    });
  }

  void _initializeOrders() async {
    // Wait a bit for auth service to be fully initialized
    await Future.delayed(Duration(milliseconds: 100));
    
    // Refresh auth state and orders
    orderController.onAuthStateChanged();
    await orderController.loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context, listen: true);
    
    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final String userRole = authService.currentUserData['role'] ?? '';
          final bool isAdmin = userRole == 'admin';
          return Text(
            isAdmin 
              ? localizations?.translate('admin_order_management') ?? 'Admin Order Management'
              : localizations?.translate('sub_admin_order_management') ?? 'Sub-Admin Order Management'
          );
        }),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => orderController.loadOrders(),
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

        // Check admin authentication
        if (!authService.isLoggedIn) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.admin_panel_settings_outlined, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  localizations?.translate('login_as_admin') ?? 'Please log in as admin or sub-admin to manage orders',
                  style: const TextStyle(fontSize: 18),
                ),
              ],
            ),
          );
        }

        final String userRole = authService.currentUserData['role'] ?? '';
        final bool isAdmin = userRole == 'admin';
        final bool isSubAdmin = userRole == 'sub_admin';
        final bool hasAdminAccess = isAdmin || isSubAdmin;
        
        if (!hasAdminAccess) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.block, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  localizations?.translate('access_denied') ?? 'Access Denied',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red),
                ),
                const SizedBox(height: 8),
                Text(
                  localizations?.translate('admin_privileges_required') ?? 'Admin privileges required to access order management',
                  style: const TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        final ordersToShow = _selectedFilter != null 
            ? orderController.getAdminOrdersByStatus(_selectedFilter!)
            : orderController.adminOrders;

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
                  localizations?.translate('customer_orders_appear_here') ?? 'Customer orders will appear here',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            // Admin Order Summary
            if (orderController.adminOrders.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.deepPurple.withOpacity(0.1),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.admin_panel_settings, color: Colors.deepPurple),
                        const SizedBox(width: 8),
                        Text(
                          isAdmin 
                            ? localizations?.translate('admin_dashboard') ?? 'Admin Dashboard - Order Overview'
                            : localizations?.translate('sub_admin_dashboard') ?? 'Sub-Admin Dashboard - Order Overview',
                          style: TextStyle(
                            fontSize: 18, 
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatusSummary(
                          localizations?.translate('total') ?? 'Total', 
                          orderController.adminTotalOrdersCount, 
                          Colors.deepPurple
                        ),
                        _buildStatusSummary(
                          localizations?.translate('pending') ?? 'Pending', 
                          orderController.adminPendingOrdersCount, 
                          Colors.orange
                        ),
                        _buildStatusSummary(
                          localizations?.translate('processing') ?? 'Processing', 
                          orderController.adminProcessingOrdersCount, 
                          Colors.blue
                        ),
                        _buildStatusSummary(
                          localizations?.translate('cancelled') ?? 'Cancelled', 
                          orderController.adminCancelledOrdersCount, 
                          Colors.grey
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatusSummary(
                          localizations?.translate('completed') ?? 'Completed', 
                          orderController.adminCompletedOrdersCount, 
                          Colors.green
                        ),
                        _buildStatusSummary(
                          localizations?.translate('delivered') ?? 'Delivered', 
                          orderController.adminDeliveredOrdersCount, 
                          Colors.teal
                        ),
                        _buildStatusSummary(
                          localizations?.translate('failed') ?? 'Failed', 
                          orderController.adminFailedOrdersCount, 
                          Colors.red
                        ),
                        _buildStatusSummary(
                          localizations?.translate('successful') ?? 'Successful', 
                          orderController.adminSuccessfulOrdersCount, 
                          Colors.indigo
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            
            // Orders list
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await orderController.loadOrders();
                },
                child: ListView.builder(
                  itemCount: ordersToShow.length,
                  itemBuilder: (context, index) {
                    final order = ordersToShow[index];
                    return AdminOrderCard(order: order);
                  },
                ),
              ),
            ),
          ],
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

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.successful:
        return Colors.indigo;
      case OrderStatus.failed:
        return Colors.red;
      case OrderStatus.cancelled:
        return Colors.grey;
      case OrderStatus.processing:
        return Colors.blue;
      case OrderStatus.completed:
        return Colors.green;
      case OrderStatus.delivered:
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  Widget _buildStatusSummary(String title, int count, Color color) {
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class AdminOrderCard extends StatefulWidget {
  final Order order;

  const AdminOrderCard({super.key, required this.order});

  @override
  State<AdminOrderCard> createState() => _AdminOrderCardState();
}

class _AdminOrderCardState extends State<AdminOrderCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final OrderController orderController = Get.find<OrderController>();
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
                          '${localizations?.translate('customer') ?? 'Customer'}: ${widget.order.customerName}',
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
                  Text(
                    DateFormat('MMM dd, yyyy HH:mm').format(widget.order.orderTime),
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),

              // ADDED: Always visible status update buttons
              const SizedBox(height: 12),
              _buildQuickStatusButtons(orderController, localizations),
              
              // Quick admin actions (collapsed view)
              if (!_isExpanded) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: _buildQuickActions(orderController, localizations),
                ),
              ],
              
              // Expanded content
              if (_isExpanded) ...[
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                
                // Customer details section
                _buildInfoSection(
                  localizations?.translate('customer_information') ?? 'Customer Information',
                  [
                    '${localizations?.translate('email') ?? 'Email'}: ${widget.order.customerEmail}',
                    '${localizations?.translate('phone') ?? 'Phone'}: ${widget.order.customerPhone}',
                    if (widget.order.deliveryAddress != null) 
                      '${localizations?.translate('address') ?? 'Address'}: ${widget.order.deliveryAddress}',
                    if (widget.order.mpesaCode != null) 
                      '${localizations?.translate('mpesa_code') ?? 'M-Pesa Code'}: ${widget.order.mpesaCode}',
                    if (widget.order.specialInstructions != null) 
                      '${localizations?.translate('instructions') ?? 'Instructions'}: ${widget.order.specialInstructions}',
                  ],
                ),
                
                const SizedBox(height: 16),
                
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
                
                // Full admin action buttons
                if (_buildActionButtons(orderController, localizations).isNotEmpty) ...[
                  Text(
                    '${localizations?.translate('admin_actions') ?? 'Admin Actions'}:',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _buildActionButtons(orderController, localizations),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ADDED: Quick status buttons that are always visible
  Widget _buildQuickStatusButtons(OrderController orderController, AppLocalizations? localizations) {
    List<Widget> buttons = [];
    
    switch (widget.order.status) {
      case OrderStatus.pending:
        buttons.add(
          ElevatedButton.icon(
            onPressed: () => _showStatusUpdateDialog(context, orderController, OrderStatus.processing, localizations),
            icon: Icon(Icons.play_arrow, size: 16),
            label: Text(localizations?.translate('mark_processing') ?? 'Mark as Processing'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        );
        break;
      
      case OrderStatus.processing:
        buttons.add(
          ElevatedButton.icon(
            onPressed: () => _showStatusUpdateDialog(context, orderController, OrderStatus.completed, localizations),
            icon: Icon(Icons.check_circle, size: 16),
            label: Text(localizations?.translate('mark_completed') ?? 'Mark as Completed'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        );
        break;
      
      case OrderStatus.completed:
        buttons.add(
          ElevatedButton.icon(
            onPressed: () => _showStatusUpdateDialog(context, orderController, OrderStatus.delivered, localizations),
            icon: Icon(Icons.local_shipping, size: 16),
            label: Text(localizations?.translate('mark_delivered') ?? 'Mark as Delivered'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        );
        break;
      
      case OrderStatus.delivered:
        buttons.add(
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Text(localizations?.translate('order_delivered') ?? 'Order Delivered'),
          ),
        );
        break;
      
      default:
        // For cancelled, successful, failed statuses - show disabled button
        buttons.add(
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Text(_getStatusText(widget.order.status)),
          ),
        );
        break;
    }

    // Add cancel button for orders that can still be cancelled
    if (widget.order.status == OrderStatus.pending || widget.order.status == OrderStatus.processing) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: () => _showStatusUpdateDialog(context, orderController, OrderStatus.cancelled, localizations),
          icon: Icon(Icons.cancel, size: 16),
          label: Text(localizations?.translate('cancel_order') ?? 'Cancel Order'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: buttons,
    );
  }

  // ADDED: Status update dialog
  void _showStatusUpdateDialog(BuildContext context, OrderController orderController, OrderStatus newStatus, AppLocalizations? localizations) {
    String statusText = _getStatusText(newStatus);
    String currentStatusText = _getStatusText(widget.order.status);
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.update, color: Colors.blue),
              SizedBox(width: 8),
              Text(localizations?.translate('update_status') ?? 'Update Status'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${localizations?.translate('update_order_from') ?? 'Update order from'} $currentStatusText ${localizations?.translate('to') ?? 'to'} $statusText?',
              ),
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
                    Text('${localizations?.translate('customer') ?? 'Customer'}: ${widget.order.customerName}'),
                    Text('${localizations?.translate('current_status') ?? 'Current Status'}: $currentStatusText'),
                    Text('${localizations?.translate('new_status') ?? 'New Status'}: $statusText'),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('cancel') ?? 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                orderController.updateOrderStatus(widget.order.id, newStatus);
                // Show success message
                Get.snackbar(
                  localizations?.translate('success') ?? 'Success',
                  '${localizations?.translate('order_status_updated') ?? 'Order status updated to'} $statusText',
                  backgroundColor: Colors.green,
                  colorText: Colors.white,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: Text(localizations?.translate('update') ?? 'Update'),
            ),
          ],
        );
      },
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

  List<Widget> _buildQuickActions(OrderController orderController, AppLocalizations? localizations) {
    List<Widget> actions = [];
    
    // Quick process button for pending orders
    if (widget.order.status == OrderStatus.pending) {
      actions.add(
        TextButton.icon(
          onPressed: () => orderController.updateOrderStatus(
            widget.order.id, 
            OrderStatus.processing,
          ),
          icon: Icon(Icons.play_arrow, size: 16),
          label: Text(localizations?.translate('process') ?? 'Process', style: TextStyle(fontSize: 12)),
          style: TextButton.styleFrom(
            foregroundColor: Colors.blue,
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          ),
        ),
      );
    }
    
    // Quick delete button
    actions.add(
      TextButton.icon(
        onPressed: () => _showDeleteConfirmation(context, orderController, localizations),
        icon: Icon(Icons.delete_outline, size: 16),
        label: Text(localizations?.translate('delete') ?? 'Delete', style: TextStyle(fontSize: 12)),
        style: TextButton.styleFrom(
          foregroundColor: Colors.red,
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          ),
        ),
      );
    
    return actions;
  }

  void _showDeleteConfirmation(BuildContext context, OrderController orderController, AppLocalizations? localizations) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red),
              SizedBox(width: 8),
              Text(localizations?.translate('delete_order') ?? 'Delete Order'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(localizations?.translate('confirm_delete_order') ?? 'Are you sure you want to permanently delete this order?'),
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
                    Text('${localizations?.translate('customer') ?? 'Customer'}: ${widget.order.customerName}'),
                    Text('${localizations?.translate('total') ?? 'Total'}: Ksh${widget.order.totalAmount.toStringAsFixed(2)}'),
                    Text('${localizations?.translate('status') ?? 'Status'}: ${_getStatusText(widget.order.status)}'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                localizations?.translate('delete_warning') ?? 'This action cannot be undone. All order data will be permanently removed.',
                style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('cancel') ?? 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                orderController.deleteOrder(widget.order.id);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(localizations?.translate('delete_order') ?? 'Delete Order'),
            ),
          ],
        );
      },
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

  List<Widget> _buildActionButtons(OrderController orderController, AppLocalizations? localizations) {
    List<Widget> buttons = [];
    
    switch (widget.order.status) {
      case OrderStatus.pending:
        buttons.addAll([
          ElevatedButton.icon(
            onPressed: () => orderController.updateOrderStatus(widget.order.id, OrderStatus.processing),
            icon: Icon(Icons.play_arrow, size: 18),
            label: Text(localizations?.translate('process_order') ?? 'Process Order'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
          ),
          ElevatedButton.icon(
            onPressed: () => orderController.updateOrderStatus(widget.order.id, OrderStatus.cancelled),
            icon: Icon(Icons.cancel_outlined, size: 18),
            label: Text(localizations?.translate('cancel_order') ?? 'Cancel Order'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
        ]);
        break;
      
      case OrderStatus.processing:
        buttons.addAll([
          ElevatedButton.icon(
            onPressed: () => orderController.updateOrderStatus(widget.order.id, OrderStatus.completed),
            icon: Icon(Icons.check_circle_outline, size: 18),
            label: Text(localizations?.translate('complete_order') ?? 'Complete Order'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          ),
          ElevatedButton.icon(
            onPressed: () => orderController.updateOrderStatus(widget.order.id, OrderStatus.cancelled),
            icon: Icon(Icons.cancel_outlined, size: 18),
            label: Text(localizations?.translate('cancel_order') ?? 'Cancel Order'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
        ]);
        break;
      
      case OrderStatus.completed:
        buttons.add(
          ElevatedButton.icon(
            onPressed: () => orderController.updateOrderStatus(widget.order.id, OrderStatus.delivered),
            icon: Icon(Icons.local_shipping_outlined, size: 18),
            label: Text(localizations?.translate('mark_delivered') ?? 'Mark as Delivered'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
          ),
        );
        break;
      
      default:
        break;
    }
    
    // Delete button for all orders
    buttons.add(
      ElevatedButton.icon(
        onPressed: () => _showDeleteConfirmation(context, orderController, localizations),
        icon: Icon(Icons.delete_forever_outlined, size: 18),
        label: Text(localizations?.translate('delete_order') ?? 'Delete Order'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
      ),
    );
    
    return buttons;
  }
}