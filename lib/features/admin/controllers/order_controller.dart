import 'dart:async';
import 'package:ecommerce_eddy/core/models/order_model.dart';
import 'package:ecommerce_eddy/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';

class OrderController extends GetxController {
  final RxList<Order> orders = <Order>[].obs;
  final RxList<Order> userOrders = <Order>[].obs;
  final RxList<Order> adminOrders = <Order>[].obs;
  final RxBool isLoading = false.obs;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = Get.find<AuthService>();
  
  StreamSubscription<QuerySnapshot>? _ordersSubscription;

  String _translate(String key) {
    final localizations = AppLocalizations.of(Get.context!);
    return localizations?.translate(key) ?? key;
  }

  @override
  void onInit() {
    super.onInit();
    // Add a small delay to ensure AuthService is properly initialized
    Future.delayed(Duration(milliseconds: 500), () {
      loadOrders();
      _setupRealtimeListener();
    });
  }

  @override
  void onClose() {
    _ordersSubscription?.cancel();
    super.onClose();
  }

  void _setupRealtimeListener() {
    _ordersSubscription = _firestore
        .collection('orders')
        .orderBy('orderTime', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        _processOrderSnapshot(snapshot);
      },
      onError: (error) {
        print('Error listening to orders: $error');
        Get.snackbar(_translate('error'), '${_translate('sync_error')}: $error');
      },
    );
  }

  void _processOrderSnapshot(QuerySnapshot snapshot) {
    try {
      final List<Order> fetchedOrders = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Order.fromMap({...data, 'id': doc.id});
      }).toList();

      orders.assignAll(fetchedOrders);
      _filterUserOrders();
      _filterAdminOrders();
      
      print('Orders loaded: ${orders.length}');
      print('User orders: ${userOrders.length}');
      print('Admin orders: ${adminOrders.length}');
      print('Current user ID: ${_authService.currentUserId}');
      print('Is admin: ${_authService.currentUserData['role'] == 'admin'}');
      
    } catch (e) {
      print('Error processing orders: $e');
      Get.snackbar(_translate('error'), '${_translate('process_error')}: $e');
    }
  }

  void _filterUserOrders() {
    if (_authService.isLoggedIn && _authService.currentUserId.isNotEmpty) {
      final currentUserId = _authService.currentUserId;
      userOrders.value = orders.where((order) {
        print('Comparing order userId: ${order.userId} with current user: $currentUserId');
        return order.userId == currentUserId;
      }).toList();
      print('Filtered user orders: ${userOrders.length}');
    } else {
      userOrders.value = [];
      print('User not logged in or no user ID');
    }
    userOrders.refresh();
  }

  void _filterAdminOrders() {
    // Admin should see ALL orders
    adminOrders.value = List.from(orders);
    print('Admin orders count: ${adminOrders.length}');
    adminOrders.refresh();
  }

  List<Order> getUserOrdersByStatus(OrderStatus status) {
    return userOrders.where((order) => order.status == status).toList();
  }

  List<Order> getAdminOrdersByStatus(OrderStatus status) {
    return adminOrders.where((order) => order.status == status).toList();
  }

  Future<void> updateOrderStatus(String orderId, OrderStatus status, {String? mpesaCode}) async {
    try {
      isLoading.value = true;
      
      final updateData = {
        'status': status.toString().split('.').last,
        if (mpesaCode != null) 'mpesaCode': mpesaCode,
      };

      await _firestore.collection('orders').doc(orderId).update(updateData);

      Get.snackbar(
        _translate('success'), 
        '${_translate('order_status_updated')} ${status.toString().split('.').last}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      print('Error updating order status: $e');
      Get.snackbar(_translate('error'), '${_translate('update_status_error')}: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> deleteOrder(String orderId) async {
    try {
      isLoading.value = true;
      
      await _firestore.collection('orders').doc(orderId).delete();
      
      Get.snackbar(
        _translate('success'), 
        _translate('order_deleted_success'),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      print('Error deleting order: $e');
      Get.snackbar(_translate('error'), '${_translate('delete_order_error')}: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> addOrder(Order order, String phoneNumber, {required bool isRealPayment}) async {
    try {
      isLoading.value = true;
      
      // Save to Firebase
      await _firestore.collection('orders').doc(order.id).set(order.toMap());
      
      Get.snackbar(
        _translate('success'), 
        _translate('order_created_success'),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      print('Error adding order: $e');
      Get.snackbar(_translate('error'), '${_translate('add_order_error')}: $e');
      rethrow;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> processOrder(String orderId) async {
    await updateOrderStatus(orderId, OrderStatus.processing);
  }

  Future<void> completeOrder(String orderId) async {
    await updateOrderStatus(orderId, OrderStatus.completed);
  }

  Future<void> markAsDelivered(String orderId) async {
    await updateOrderStatus(orderId, OrderStatus.delivered);
  }

  // Getters for user order counts
  int get pendingOrdersCount => userOrders.where((order) => order.status == OrderStatus.pending).length;
  int get successfulOrdersCount => userOrders.where((order) => order.status == OrderStatus.successful).length;
  int get failedOrdersCount => userOrders.where((order) => order.status == OrderStatus.failed).length;
  int get cancelledOrdersCount => userOrders.where((order) => order.status == OrderStatus.cancelled).length;
  int get processingOrdersCount => userOrders.where((order) => order.status == OrderStatus.processing).length;
  int get completedOrdersCount => userOrders.where((order) => order.status == OrderStatus.completed).length;
  int get deliveredOrdersCount => userOrders.where((order) => order.status == OrderStatus.delivered).length;
  int get totalOrdersCount => userOrders.length;

  // Getters for admin order counts
  int get adminPendingOrdersCount => adminOrders.where((order) => order.status == OrderStatus.pending).length;
  int get adminSuccessfulOrdersCount => adminOrders.where((order) => order.status == OrderStatus.successful).length;
  int get adminFailedOrdersCount => adminOrders.where((order) => order.status == OrderStatus.failed).length;
  int get adminCancelledOrdersCount => adminOrders.where((order) => order.status == OrderStatus.cancelled).length;
  int get adminProcessingOrdersCount => adminOrders.where((order) => order.status == OrderStatus.processing).length;
  int get adminCompletedOrdersCount => adminOrders.where((order) => order.status == OrderStatus.completed).length;
  int get adminDeliveredOrdersCount => adminOrders.where((order) => order.status == OrderStatus.delivered).length;
  int get adminTotalOrdersCount => adminOrders.length;

  // Load orders manually
  Future<void> loadOrders() async {
    try {
      isLoading.value = true;
      
      print('Loading orders...');
      print('Auth service logged in: ${_authService.isLoggedIn}');
      print('Current user ID: ${_authService.currentUserId}');
      
      final snapshot = await _firestore
          .collection('orders')
          .orderBy('orderTime', descending: true)
          .get();
      
      print('Firestore snapshot received: ${snapshot.docs.length} documents');
      
      _processOrderSnapshot(snapshot);
      
    } catch (e) {
      print('Error loading orders: $e');
      Get.snackbar(_translate('error'), '${_translate('load_orders_error')}: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Method to refresh orders when auth state changes
  void onAuthStateChanged() {
    print('Auth state changed, refreshing orders...');
    _filterUserOrders();
    _filterAdminOrders();
  }
}