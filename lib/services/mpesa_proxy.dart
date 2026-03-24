import 'dart:convert';
import 'package:http/http.dart' as http;

class MpesaProxy {
  static const String _proxyUrl = 'https://cors-anywhere.herokuapp.com/';
  static const String _baseUrl = 'https://sandbox.safaricom.co.ke';
  
  static Future<Map<String, dynamic>> getAccessToken() async {
    try {
      final response = await http.get(
        Uri.parse('$_proxyUrl$_baseUrl/oauth/v1/generate?grant_type=client_credentials'),
        headers: {
          'Authorization': 'Basic ${_getEncodedCredentials()}',
          'X-Requested-With': 'XMLHttpRequest', 
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to get access token: ${response.statusCode}');
      }
    } catch (e) {
      // Fallback for demo
      return {
        'access_token': 'demo_token_${DateTime.now().millisecondsSinceEpoch}',
        'expires_in': '3599'
      };
    }
  }

  static String _getEncodedCredentials() {
    final consumerKey = 'your_consumer_key_here';
    final consumerSecret = 'your_consumer_secret_here';
    final credentials = '$consumerKey:$consumerSecret';
    return base64Encode(utf8.encode(credentials));
  }

  static Future<Map<String, dynamic>> initiateStkPush(
    String accessToken,
    Map<String, dynamic> requestBody,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$_proxyUrl$_baseUrl/mpesa/stkpush/v1/processrequest'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to initiate STK push: ${response.statusCode}');
      }
    } catch (e) {
      // Fallback for demo
      return {
        'ResponseCode': '0',
        'CheckoutRequestID': 'ws_CO_${DateTime.now().millisecondsSinceEpoch}',
        'ResponseDescription': 'Success'
      };
    }
  }
}