import 'dart:convert';
import 'dart:io';
import 'package:ecommerce_eddy/features/admin/controllers/order_controller.dart';
import 'package:ecommerce_eddy/core/models/order_model.dart';
import 'package:get/get.dart';

class CallbackServer {
  static final int _port = 8000;
  static String _publicUrl = '';
  
  static get import => null;

  static Future<void> startServer() async {
    try {
      // For web platform, we can't create a server, so we'll use alternatives
      if (_isWebPlatform()) {
        print('Web platform detected - using alternative callback solution');
        await _setupWebCallback();
      } else {
        // For mobile/desktop platforms
        await _startNativeServer();
      }
    } catch (e) {
      print('Failed to start callback server: $e');
      // Fallback to manual tunnel setup
      _publicUrl = 'http://localhost:$_port';
    }
  }

  static bool _isWebPlatform() {
    return identical(0, 0.0); // Simple way to detect web platform
  }

  static Future<void> _startNativeServer() async {
    try {
      if (!_isWebPlatform()) {
        // Import dart:io only for native platforms
        import; 'dart:io';
        
        final server = await HttpServer.bind(InternetAddress.anyIPv4, _port);
        print('Callback server running on port $_port');

        server.listen((HttpRequest request) async {
          if (request.method == 'POST' && request.uri.path == '/mpesa-callback') {
            final content = await utf8.decoder.bind(request).join();
            final jsonData = json.decode(content);
            
            print('M-Pesa Callback Received: $jsonData');
            _processMpesaCallback(jsonData);
            
            request.response
              ..statusCode = HttpStatus.ok
              ..write('Callback received successfully')
              ..close();
          } else {
            request.response
              ..statusCode = HttpStatus.notFound
              ..write('Not found')
              ..close();
          }
        });

        // Start LocalTunnel for native platforms
        await _startLocalTunnel();
      }
    } catch (e) {
      print('Native server error: $e');
    }
  }

  static Future<void> _setupWebCallback() async {
    // For web, we'll use a different approach since we can't create a server
    print('Web platform: Using alternative callback mechanism');
    
    // Use webhook.site for testing or a cloud function
    _publicUrl = 'https://webhook.site/abcdef12-3456-7890-abcd-ef1234567890';
    
    print('Using callback URL: $_publicUrl');
  }

  static Future<void> _startLocalTunnel() async {
    try {
      if (_isWebPlatform()) return; // Skip for web

      // Import dart:io only for native platforms
      import; 'dart:io';
      
      // Start LocalTunnel process
      final process = await Process.start('lt', ['--port', _port.toString()]);
      
      // Listen for the URL output
      process.stdout.transform(utf8.decoder).listen((data) {
        if (data.contains('your url is: ')) {
          _publicUrl = data.split('your url is: ')[1].trim();
          print('Public URL: $_publicUrl');
        }
      });

      process.stderr.transform(utf8.decoder).listen((data) {
        print('LocalTunnel Error: $data');
      });
    } catch (e) {
      print('Failed to start LocalTunnel: $e');
      _publicUrl = 'http://localhost:$_port';
    }
  }

  static void _processMpesaCallback(Map<String, dynamic> callbackData) {
    try {
      final resultCode = callbackData['Body']['stkCallback']['ResultCode'];
      final resultDesc = callbackData['Body']['stkCallback']['ResultDesc'];
      final checkoutRequestId = callbackData['Body']['stkCallback']['CheckoutRequestID'];
      
      if (resultCode == 0) {
        // Payment successful
        final callbackMetadata = callbackData['Body']['stkCallback']['CallbackMetadata']['Item'];
        String? mpesaReceiptNumber;
        
        for (var item in callbackMetadata) {
          if (item['Name'] == 'MpesaReceiptNumber') {
            mpesaReceiptNumber = item['Value'];
            break;
          }
        }
        
        // Update order status
        final orderController = Get.find<OrderController>();
        orderController.updateOrderStatus(
          checkoutRequestId,
          OrderStatus.successful,
          mpesaCode: mpesaReceiptNumber,
        );
        
        print('Payment successful. M-Pesa Receipt: $mpesaReceiptNumber');
      } else {
        // Payment failed
        final orderController = Get.find<OrderController>();
        orderController.updateOrderStatus(
          checkoutRequestId,
          OrderStatus.failed,
        );
        
        print('Payment failed: $resultDesc');
      }
    } catch (e) {
      print('Error processing callback: $e');
    }
  }

  static String getPublicUrl() {
    return _publicUrl.isNotEmpty ? _publicUrl : 'http://localhost:$_port/mpesa-callback';
  }
}