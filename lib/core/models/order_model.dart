import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum OrderStatus {
  pending,
  successful,
  failed,
  cancelled,
  processing,
  completed,
  delivered
}

class Order {
  final String id;
  final List<OrderItem> items;
  final double totalAmount;
  final String customerPhone;
  final String customerName;
  final String customerEmail;
  final DateTime orderTime;
  final OrderStatus status;
  final String userId;
  final String? mpesaCode;
  final String? deliveryAddress;
  final String? specialInstructions;

  Order({
    required this.id,
    required this.items,
    required this.totalAmount,
    required this.customerPhone,
    required this.customerName,
    required this.customerEmail,
    required this.orderTime,
    required this.status,
    required this.userId,
    this.mpesaCode,
    this.deliveryAddress,
    this.specialInstructions,
  });

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id: map['id'] ?? '',
      items: List<OrderItem>.from(
          (map['items'] ?? []).map((item) => OrderItem.fromMap(item))),
      totalAmount: (map['totalAmount'] ?? 0.0).toDouble(),
      customerPhone: map['customerPhone'] ?? '',
      customerName: map['customerName'] ?? '',
      customerEmail: map['customerEmail'] ?? '',
      orderTime: (map['orderTime'] as Timestamp).toDate(),
      status: _parseOrderStatus(map['status']),
      userId: map['userId'] ?? '',
      mpesaCode: map['mpesaCode'],
      deliveryAddress: map['deliveryAddress'],
      specialInstructions: map['specialInstructions'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'items': items.map((item) => item.toMap()).toList(),
      'totalAmount': totalAmount,
      'customerPhone': customerPhone,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'orderTime': Timestamp.fromDate(orderTime),
      'status': status.toString().split('.').last,
      'userId': userId,
      'mpesaCode': mpesaCode,
      'deliveryAddress': deliveryAddress,
      'specialInstructions': specialInstructions,
    };
  }

  Order copyWith({
    String? id,
    List<OrderItem>? items,
    double? totalAmount,
    String? customerPhone,
    String? customerName,
    String? customerEmail,
    DateTime? orderTime,
    OrderStatus? status,
    String? userId,
    String? mpesaCode,
    String? deliveryAddress,
    String? specialInstructions,
  }) {
    return Order(
      id: id ?? this.id,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      customerPhone: customerPhone ?? this.customerPhone,
      customerName: customerName ?? this.customerName,
      customerEmail: customerEmail ?? this.customerEmail,
      orderTime: orderTime ?? this.orderTime,
      status: status ?? this.status,
      userId: userId ?? this.userId,
      mpesaCode: mpesaCode ?? this.mpesaCode,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      specialInstructions: specialInstructions ?? this.specialInstructions,
    );
  }

  String get statusText {
    switch (status) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.successful:
        return 'Successful';
      case OrderStatus.failed:
        return 'Failed';
      case OrderStatus.cancelled:
        return 'Cancelled';
      case OrderStatus.processing:
        return 'Processing';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.delivered:
        return 'Delivered';
    }
  }

  Color get statusColor {
    switch (status) {
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.successful:
        return Colors.green;
      case OrderStatus.failed:
        return Colors.red;
      case OrderStatus.cancelled:
        return Colors.grey;
      case OrderStatus.processing:
        return Colors.blue;
      case OrderStatus.completed:
        return Colors.teal;
      case OrderStatus.delivered:
        return Colors.purple;
    }
  }

  static OrderStatus _parseOrderStatus(String status) {
    switch (status) {
      case 'pending':
        return OrderStatus.pending;
      case 'successful':
        return OrderStatus.successful;
      case 'failed':
        return OrderStatus.failed;
      case 'cancelled':
        return OrderStatus.cancelled;
      case 'processing':
        return OrderStatus.processing;
      case 'completed':
        return OrderStatus.completed;
      case 'delivered':
        return OrderStatus.delivered;
      default:
        return OrderStatus.pending;
    }
  }
}

class OrderItem {
  final String productId;
  final String productName;
  final String productImage;
  final String productDescription;
  final double price;
  final int quantity;

  OrderItem({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.productDescription,
    required this.price,
    required this.quantity,
  });

  double get total => price * quantity;

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      productImage: map['productImage'] ?? '',
      productDescription: map['productDescription'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      quantity: map['quantity'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'productImage': productImage,
      'productDescription': productDescription,
      'price': price,
      'quantity': quantity,
    };
  }
}