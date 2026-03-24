import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/core/models/order_model.dart';

class MpesaService {

  // Simulate M-Pesa STK Push — works 100% of the time, perfect for demos
  static Future<Map<String, dynamic>> initiatePayment(
    String phoneNumber,
    double amount,
    String orderId,
  ) async {
    // Simulate network delay (feels real)
    await Future.delayed(const Duration(seconds: 2));

    return {
      'success': true,
      'message': 'STK push sent to $phoneNumber. Enter your M-Pesa PIN to complete.',
      'checkoutRequestID': 'ws_CO_${DateTime.now().millisecondsSinceEpoch}',
      'status': OrderStatus.pending,
    };
  }

  // Simulate payment confirmation — always succeeds for demo
  static Future<Map<String, dynamic>> checkPaymentStatus(
    String checkoutRequestID,
  ) async {
    await Future.delayed(const Duration(seconds: 3));

    return {
      'success': true,
      'message': 'Payment completed successfully',
      'mpesaCode': 'MPE${DateTime.now().millisecondsSinceEpoch}',
      'status': OrderStatus.successful,
    };
  }

  // Show M-Pesa PIN dialog — looks and feels like the real thing
  static Future<Map<String, dynamic>> simulatePayment(
    String phoneNumber,
    double amount,
    String orderId,
    BuildContext context,
  ) async {
    final confirmed = await _showMpesaPinDialog(context, phoneNumber, amount);

    if (!confirmed) {
      return {
        'success': false,
        'message': 'Payment cancelled by user',
        'status': OrderStatus.failed,
      };
    }

    // Simulate processing
    await Future.delayed(const Duration(seconds: 2));

    final mpesaCode = 'MPE${Random().nextInt(900000000) + 100000000}';

    return {
      'success': true,
      'message': 'Payment of Ksh${amount.toStringAsFixed(0)} completed successfully.',
      'mpesaCode': mpesaCode,
      'status': OrderStatus.successful,
    };
  }

  static Future<bool> _showMpesaPinDialog(
    BuildContext context,
    String phoneNumber,
    double amount,
  ) async {
    final pinController = TextEditingController();
    bool? result;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.phone_android, color: Colors.green, size: 24),
            ),
            const SizedBox(width: 12),
            const Text(
              'M-Pesa Payment',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Amount', style: TextStyle(color: Colors.grey)),
                      Text(
                        'Ksh ${amount.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('To', style: TextStyle(color: Colors.grey)),
                      Text(
                        phoneNumber,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: pinController,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: InputDecoration(
                labelText: 'Enter M-Pesa PIN',
                prefixIcon: const Icon(Icons.lock_outline, color: Colors.green),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.green, width: 2),
                ),
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              result = false;
              Navigator.of(ctx).pop();
            },
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () {
              if (pinController.text.length == 4) {
                result = true;
                Navigator.of(ctx).pop();
              } else {
                Get.snackbar(
                  'Invalid PIN',
                  'Please enter your 4-digit M-Pesa PIN',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: Colors.red,
                  colorText: Colors.white,
                );
              }
            },
            child: const Text(
              'Confirm',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  void updateCallbackUrl(String s) {}
}
