import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:ecommerce_eddy/core/models/order_model.dart';
import 'package:ecommerce_eddy/services/auth_service.dart';

class UserOrderController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService authService = Get.find<AuthService>();
  
  var userOrders = <Order>[].obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadUserOrders();
  }

  Future<void> loadUserOrders() async {
    try {
      isLoading.value = true;
      
      if (!authService.isLoggedIn) {
        userOrders.clear();
        isLoading.value = false;
        return;
      }

      final userId = authService.currentUser!.uid;
      
      final querySnapshot = await _firestore
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .orderBy('orderTime', descending: true)
          .get();

      final orders = querySnapshot.docs.map((doc) {
        final data = doc.data();
        // Add the document ID to the data map
        data['id'] = doc.id;
        return Order.fromMap(data);
      }).toList();

      userOrders.assignAll(orders);
    } catch (e) {
      print('Error loading user orders: $e');
      Get.snackbar('Error', 'Failed to load orders: $e');
    } finally {
      isLoading.value = false;
    }
  }

  List<Order> getOrdersByStatus(OrderStatus status) {
    return userOrders.where((order) => order.status == status).toList();
  }

  Future<void> cancelOrder(String orderId) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      // Update local state
      final index = userOrders.indexWhere((order) => order.id == orderId);
      if (index != -1) {
        final updatedOrder = userOrders[index].copyWith(status: OrderStatus.cancelled);
        userOrders[index] = updatedOrder;
        userOrders.refresh();
      }
      
      Get.snackbar('Success', 'Order cancelled successfully');
    } catch (e) {
      print('Error cancelling order: $e');
      Get.snackbar('Error', 'Failed to cancel order: $e');
    }
  }
}