import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:typed_data';
import 'dart:html' as html; // For web-based email
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:ecommerce_eddy/core/models/user_model.dart';
import 'package:ecommerce_eddy/auth/login.dart';
import 'package:ecommerce_eddy/shared/providers/theme_notifier.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';
import 'package:ecommerce_eddy/services/cloudinary_service.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
// Admin Screens
import 'package:ecommerce_eddy/features/admin/screens/order_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/product_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/user_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/category_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/admin_dashboard.dart';
// User Screens
import 'package:ecommerce_eddy/features/user/orders/user_orders_screen.dart';
import 'package:ecommerce_eddy/features/user/wishlist/wishlist_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();
  final _formKey = GlobalKey<FormState>();

  UserModel? _currentUser;
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isUploadingImage = false;
  bool _isGeneratingReport = false;

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  // Admin stats - loaded from Firestore
  int _pendingOrders = 0;
  int _totalUsers = 0;
  int _totalProducts = 0;
  int _totalOrders = 0;
  int _unreadTickets = 0; // For tracking unread help tickets
  int _userUnreadReplies = 0; // For tracking user's unread admin replies

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadAdminStats() async {
    try {
      // Load pending orders count
      final pendingOrdersSnapshot = await _firestore
          .collection('orders')
          .where('status', isEqualTo: 'pending')
          .get();
      
      // Load total orders count
      final totalOrdersSnapshot = await _firestore
          .collection('orders')
          .get();
      
      // Load total users count
      final usersSnapshot = await _firestore
          .collection('users')
          .get();
      
      // Load total products count
      final productsSnapshot = await _firestore
          .collection('products')
          .get();

      // Load unread tickets count (only for admins) - MODIFIED: No complex query
      int unreadCount = 0;
      if (_currentUser?.role == 'admin' || _currentUser?.role == 'sub_admin') {
        final allTicketsSnapshot = await _firestore
            .collection('help_tickets')
            .get();
        
        // Filter locally instead of in query
        unreadCount = allTicketsSnapshot.docs.where((doc) {
          final data = doc.data();
          return data['status'] == 'open' && (data['adminRead'] == false);
        }).length;
      }

      if (mounted) {
        setState(() {
          _pendingOrders = pendingOrdersSnapshot.docs.length;
          _totalOrders = totalOrdersSnapshot.docs.length;
          _totalUsers = usersSnapshot.docs.length;
          _totalProducts = productsSnapshot.docs.length;
          _unreadTickets = unreadCount;
        });
      }
    } catch (e) {
      print('Error loading admin stats: $e');
    }
  }

  Future<void> _loadUserUnreadReplies() async {
    if (_currentUser?.uid == null) return;
    
    try {
      // MODIFIED: Get all user tickets and filter locally to avoid index requirement
      final userTicketsSnapshot = await _firestore
          .collection('help_tickets')
          .where('userId', isEqualTo: _currentUser!.uid)
          .get();

      // Filter locally instead of using where(hasUnreadReply)
      int unreadCount = 0;
      for (var doc in userTicketsSnapshot.docs) {
        final data = doc.data();
        if (data['hasUnreadReply'] == true) {
          unreadCount++;
        }
      }

      if (mounted) {
        setState(() {
          _userUnreadReplies = unreadCount;
        });
      }
    } catch (e) {
      print('Error loading user unread replies: $e');
    }
  }

  Future<void> _loadUserData() async {
    try {
      final User? user = _auth.currentUser;
      if (user != null) {
        final DocumentSnapshot userDoc = await _firestore
            .collection('users')
            .doc(user.uid)
            .get();

        if (!mounted) return;

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          setState(() {
            _currentUser = UserModel(
              uid: user.uid,
              email: userData['email'] ?? '',
              username: userData['username'] ?? '',
              phoneNumber: userData['phoneNumber'] ?? '',
              role: userData['role'] ?? 'user',
              profileImageUrl: userData['profileImageUrl'] ?? '',
              createdAt: userData['createdAt'] != null 
                ? (userData['createdAt'] as Timestamp).toDate() 
                : DateTime.now(),
            );
            _usernameController.text = _currentUser?.username ?? '';
            _phoneController.text = _currentUser?.phoneNumber ?? '';
            _emailController.text = _currentUser?.email ?? '';
            _isLoading = false;
          });
          
          // Load additional data after user is set
          _loadAdminStats();
          _loadUserUnreadReplies();
        } else {
          await _createUserDocument(user);
          setState(() {
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)?.translate('profile_update_error') ?? 'Error loading profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _createUserDocument(User user) async {
    try {
      final userData = {
        'uid': user.uid,
        'email': user.email ?? '',
        'username': user.displayName ?? '',
        'phoneNumber': '',
        'role': 'user',
        'profileImageUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('users').doc(user.uid).set(userData);

      setState(() {
        _currentUser = UserModel(
          uid: user.uid,
          email: user.email ?? '',
          username: user.displayName ?? '',
          phoneNumber: '',
          role: 'user',
          profileImageUrl: '',
          createdAt: DateTime.now(),
        );
      });
    } catch (e) {
      print('Error creating user document: $e');
      rethrow;
    }
  }

  Future<void> _updateUserInfo() async {
    if (_formKey.currentState!.validate()) {
      try {
        final User? user = _auth.currentUser;
        if (user != null && _currentUser != null) {
          final Map<String, dynamic> updateData = {
            'username': _usernameController.text.trim(),
            'phoneNumber': _phoneController.text.trim(),
            'updatedAt': FieldValue.serverTimestamp(),
          };

          final String newEmail = _emailController.text.trim();
          if (newEmail != _currentUser!.email && newEmail.isNotEmpty) {
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(newEmail)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Please enter a valid email address'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }

            final password = await _showReauthenticationDialog();
            if (password == null) return;

            try {
              final AuthCredential credential = EmailAuthProvider.credential(
                email: user.email!,
                password: password,
              );
              await user.reauthenticateWithCredential(credential);
              updateData['email'] = newEmail;
            } catch (authError) {
              print('Error updating email: $authError');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Email update failed. Please check your password.'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }
          }

          await _firestore.collection('users').doc(user.uid).update(updateData);

          setState(() {
            _currentUser = UserModel(
              uid: _currentUser!.uid,
              email: updateData.containsKey('email') ? updateData['email'] as String : _currentUser!.email,
              username: updateData['username'] as String,
              phoneNumber: updateData['phoneNumber'] as String,
              role: _currentUser!.role,
              profileImageUrl: _currentUser!.profileImageUrl,
              createdAt: _currentUser!.createdAt,
            );
            _isEditing = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)?.translate('profile_updated_success') ?? 'Profile updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        print('Error updating user info: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)?.translate('profile_update_error') ?? 'Failed to update profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<String?> _showReauthenticationDialog() {
    final passwordController = TextEditingController();
    final localizations = AppLocalizations.of(context);
    
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations?.translate('reauthentication_required') ?? 'Reauthentication Required'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(localizations?.translate('enter_password_email') ?? 'Please enter your password to update your email:'),
              SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: localizations?.translate('password') ?? 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('cancel') ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(passwordController.text),
              child: Text(localizations?.translate('confirm') ?? 'Confirm'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _uploadProfileImage() async {
    final localizations = AppLocalizations.of(context);
    
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (image == null) return;

      setState(() {
        _isUploadingImage = true;
      });

      final User? user = _auth.currentUser;
      if (user != null) {
        try {
          final String imageUrl = await CloudinaryService.uploadImage(image);
          
          await _firestore.collection('users').doc(user.uid).update({
            'profileImageUrl': imageUrl,
            'updatedAt': FieldValue.serverTimestamp(),
          });

          setState(() {
            _currentUser = UserModel(
              uid: _currentUser!.uid,
              email: _currentUser!.email,
              username: _currentUser!.username,
              phoneNumber: _currentUser!.phoneNumber,
              role: _currentUser!.role,
              profileImageUrl: imageUrl,
              createdAt: _currentUser!.createdAt,
            );
            _isUploadingImage = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(localizations?.translate('photo_updated_success') ?? 'Profile picture updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        } catch (uploadError) {
          print('Cloudinary upload error: $uploadError');
          setState(() {
            _isUploadingImage = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(localizations?.translate('photo_upload_error') ?? 'Failed to upload image: $uploadError'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('Error picking image: $e');
      setState(() {
        _isUploadingImage = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localizations?.translate('photo_upload_error') ?? 'Failed to pick image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _signOut() async {
    final localizations = AppLocalizations.of(context);
    
    try {
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(localizations?.translate('sign_out') ?? 'Sign Out'),
            content: Text(localizations?.translate('confirm_sign_out') ?? 'Are you sure you want to sign out?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(localizations?.translate('cancel') ?? 'Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(localizations?.translate('sign_out') ?? 'Sign Out'),
              ),
            ],
          );
        },
      );

      if (confirm == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        await _auth.signOut();

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (Route<dynamic> route) => false,
        );
      }
    } catch (e) {
      print('Error signing out: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localizations?.translate('sign_out_error') ?? 'Error signing out: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showLanguageDialog(LanguageNotifier languageNotifier) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations?.translate('select_language') ?? 'Select Language'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(localizations?.translate('english') ?? 'English'),
                leading: Radio(
                  value: 'en',
                  groupValue: languageNotifier.currentLanguage,
                  onChanged: (value) {
                    languageNotifier.changeLanguage('en');
                    Navigator.of(context).pop();
                    setState(() {}); // Force rebuild after language change
                  },
                ),
              ),
              ListTile(
                title: Text(localizations?.translate('spanish') ?? 'Spanish'),
                leading: Radio(
                  value: 'es',
                  groupValue: languageNotifier.currentLanguage,
                  onChanged: (value) {
                    languageNotifier.changeLanguage('es');
                    Navigator.of(context).pop();
                    setState(() {}); // Force rebuild after language change
                  },
                ),
              ),
              ListTile(
                title: Text(localizations?.translate('french') ?? 'French'),
                leading: Radio(
                  value: 'fr',
                  groupValue: languageNotifier.currentLanguage,
                  onChanged: (value) {
                    languageNotifier.changeLanguage('fr');
                    Navigator.of(context).pop();
                    setState(() {}); // Force rebuild after language change
                  },
                ),
              ),
              ListTile(
                title: Text(localizations?.translate('swahili') ?? 'Swahili'),
                leading: Radio(
                  value: 'sw',
                  groupValue: languageNotifier.currentLanguage,
                  onChanged: (value) {
                    languageNotifier.changeLanguage('sw');
                    Navigator.of(context).pop();
                    setState(() {}); // Force rebuild after language change
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getLanguageName(String code) {
    final localizations = AppLocalizations.of(context);
    switch (code) {
      case 'en':
        return localizations?.translate('english') ?? 'English';
      case 'es':
        return localizations?.translate('spanish') ?? 'Spanish';
      case 'fr':
        return localizations?.translate('french') ?? 'French';
      case 'sw':
        return localizations?.translate('swahili') ?? 'Swahili';
      default:
        return localizations?.translate('english') ?? 'English';
    }
  }

  String _getRoleDisplayName(String role) {
    final localizations = AppLocalizations.of(context);
    switch (role) {
      case 'admin':
        return localizations?.translate('admin') ?? 'Admin';
      case 'sub_admin':
        return 'Sub-Admin';
      default:
        return localizations?.translate('user') ?? 'User';
    }
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return Colors.deepOrange;
      case 'sub_admin':
        return Colors.orange;
      default:
        return Colors.deepPurple;
    }
  }

  // Enhanced: Show help dialog for users with history
  void _showHelpDialog() {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations?.translate('help_support') ?? 'Help & Support'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                localizations?.translate('help_options') ?? 'What would you like to do?',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _showNewTicketDialog();
                      },
                      icon: Icon(Icons.add),
                      label: Text(localizations?.translate('new_ticket') ?? 'New Ticket'),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _navigateToUserTickets();
                      },
                      icon: Icon(Icons.history),
                      label: Text(localizations?.translate('my_tickets') ?? 'My Tickets'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('cancel') ?? 'Cancel'),
            ),
          ],
        );
      },
    );
  }

  // New: Show new ticket dialog
  void _showNewTicketDialog() {
    final localizations = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations?.translate('new_help_ticket') ?? 'New Help Ticket'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    localizations?.translate('help_description') ?? 'Describe your issue or concern and we\'ll get back to you soon.',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  SizedBox(height: 16),
                  TextFormField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: localizations?.translate('subject') ?? 'Subject',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return localizations?.translate('subject_required') ?? 'Subject is required';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 16),
                  TextFormField(
                    controller: descriptionController,
                    decoration: InputDecoration(
                      labelText: localizations?.translate('description') ?? 'Description',
                      border: OutlineInputBorder(),
                      hintText: localizations?.translate('describe_issue') ?? 'Please describe your issue in detail...',
                    ),
                    maxLines: 4,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return localizations?.translate('description_required') ?? 'Description is required';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('cancel') ?? 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  Navigator.of(context).pop();
                  await _submitHelpTicket(
                    titleController.text.trim(),
                    descriptionController.text.trim(),
                  );
                }
              },
              child: Text(localizations?.translate('submit') ?? 'Submit'),
            ),
          ],
        );
      },
    );
  }

  // Enhanced: Submit help ticket with better structure
  Future<void> _submitHelpTicket(String title, String description) async {
    final localizations = AppLocalizations.of(context);
    
    try {
      final ticketData = {
        'userId': _currentUser?.uid,
        'userName': _currentUser?.username ?? 'Unknown User',
        'userEmail': _currentUser?.email ?? '',
        'title': title,
        'description': description,
        'status': 'open',
        'adminRead': false,
        'userRead': true,
        'hasUnreadReply': false,
        'lastReplyFrom': 'user',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final ticketRef = await _firestore.collection('help_tickets').add(ticketData);

      // Create initial message in the conversation
      await _firestore
          .collection('help_tickets')
          .doc(ticketRef.id)
          .collection('messages')
          .add({
        'message': description,
        'senderId': _currentUser?.uid,
        'senderName': _currentUser?.username ?? 'Unknown User',
        'senderType': 'user',
        'timestamp': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localizations?.translate('help_ticket_submitted') ?? 'Your help ticket has been submitted successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error submitting help ticket: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localizations?.translate('help_ticket_error') ?? 'Failed to submit help ticket. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // New: Navigate to user's tickets
  void _navigateToUserTickets() {
    Get.to(() => UserTicketsScreen(userId: _currentUser?.uid ?? ''));
  }

  // Navigate to help tickets management (for admins)
  void _navigateToHelpTickets() {
    Get.to(() => HelpTicketsScreen());
  }

  // Report Generation Methods
  Future<void> _generateAndSendReport() async {
    final localizations = AppLocalizations.of(context);
    
    if (_currentUser?.email == null || _currentUser!.email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localizations?.translate('email_required_report') ?? 'Email address is required to send report'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isGeneratingReport = true;
    });

    try {
      // Generate PDF report
      final pdfBytes = await _generatePdfReport();
      
      // Send email with report
      await _sendEmailWithReport(pdfBytes);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localizations?.translate('report_sent_success') ?? 'Report generated and sent to your email successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error generating/sending report: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localizations?.translate('report_error') ?? 'Error generating report: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingReport = false;
        });
      }
    }
  }

  Future<Uint8List> _generatePdfReport() async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');
    final bool hasAdminAccess = _currentUser?.role == 'admin' || _currentUser?.role == 'sub_admin';

    // Add report content
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Header(
                level: 0,
                child: pw.Text(
                  'Chanel Fashion Store Report',
                  style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Generated on: ${dateFormat.format(now)}'),
              pw.Text('For: ${_currentUser?.username ?? 'User'}'),
              pw.Text('Email: ${_currentUser?.email ?? 'N/A'}'),
              pw.Divider(),
              pw.SizedBox(height: 20),
              
              // User Information
              pw.Header(
                level: 1,
                child: pw.Text('User Information'),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Username: ${_currentUser?.username ?? 'N/A'}'),
              pw.Text('Email: ${_currentUser?.email ?? 'N/A'}'),
              pw.Text('Phone: ${_currentUser?.phoneNumber ?? 'N/A'}'),
              pw.Text('Role: ${_getRoleDisplayName(_currentUser?.role ?? 'user')}'),
              pw.Text('Member Since: ${_currentUser?.createdAt != null ? DateFormat('yyyy-MM-dd').format(_currentUser!.createdAt!) : 'N/A'}'),
              pw.SizedBox(height: 20),
              
              // Admin Stats (if applicable)
              if (hasAdminAccess) ...[
                pw.Header(
                  level: 1,
                  child: pw.Text('Store Statistics'),
                ),
                pw.SizedBox(height: 10),
                pw.Text('Pending Orders: $_pendingOrders'),
                pw.Text('Total Orders: $_totalOrders'),
                pw.Text('Total Users: $_totalUsers'),
                pw.Text('Total Products: $_totalProducts'),
                pw.Text('Open Help Tickets: $_unreadTickets'),
                pw.SizedBox(height: 20),
              ],
              
              // Recent Activity Summary
              pw.Header(
                level: 1,
                child: pw.Text('Activity Summary'),
              ),
              pw.SizedBox(height: 10),
              pw.Text('This report contains your current account information and store statistics.'),
              if (hasAdminAccess)
                pw.Text('As an admin, you have access to manage $_totalUsers users and $_totalProducts products.'),
              
              // Footer
              pw.Spacer(),
              pw.Divider(),
              pw.Center(
                child: pw.Text(
                  'Generated by Chanel Fashion Store App',
                  style: pw.TextStyle(fontSize: 10, color: const PdfColor.fromInt(0xff666666)),
                ),
              ),
            ],
          );
        },
      ),
    );

    return await pdf.save();
  }

  Future<void> _sendEmailWithReport(Uint8List pdfBytes) async {
    // For web applications, use mailto link
    if (kIsWeb) {
      _sendEmailWeb(pdfBytes);
      return;
    }

    // For mobile applications, use SMTP server
    await _sendEmailMobile(pdfBytes);
  }

  void _sendEmailWeb(Uint8List pdfBytes) {
    final subject = 'Chanel Fashion Store Report - ${DateFormat('yyyy-MM-dd').format(DateTime.now())}';
    final body = '''
Hello ${_currentUser?.username ?? 'User'},

Please find your E-Wesley Ecommerce report attached.

This report contains your account information and current store statistics.

Best regards,
E-Wesley Ecommerce Team
''';

    // Create a blob and download link for web
    final blob = html.Blob([pdfBytes], 'application/pdf');
    final url = html.Url.createObjectUrlFromBlob(blob);
    
    final anchor = html.AnchorElement()
      ..href = url
      ..download = 'chanel_report_${DateFormat('yyyy_MM_dd').format(DateTime.now())}.pdf'
      ..click();
    
    html.Url.revokeObjectUrl(url);

    // Also open mail client with prefilled email
    final mailtoLink = 'mailto:${_currentUser?.email}?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
    html.window.open(mailtoLink, '_self');
  }

  Future<void> _sendEmailMobile(Uint8List pdfBytes) async {
    // You'll need to configure your SMTP server details
    // Replace with your actual SMTP server configuration
    final smtpServer = gmail('your-email@gmail.com', 'your-app-password');
    
    final subject = 'Chanel Fashion Store Report - ${DateFormat('yyyy-MM-dd').format(DateTime.now())}';
    final body = '''
Hello ${_currentUser?.username ?? 'User'},

Please find your E-Wesley Ecommerce report attached.

This report contains your account information and current store statistics.

Best regards,
E-Wesley Ecommerce Team
''';

    // Create the email message - FIXED: Use FileAttachment instead of Attachment
    final message = Message()
      ..from = Address('noreply@chanelstore.com', 'Chanel Fashion Store')
      ..recipients.add(_currentUser!.email)
      ..subject = subject
      ..text = body
      ..attachments.add(FileAttachment(
        pdfBytes as File,
        fileName: 'chanel_report_${DateFormat('yyyy_MM_dd').format(DateTime.now())}.pdf',
      ));

    try {
      // Send the email
      final sendReport = await send(message, smtpServer);
      print('Message sent: $sendReport');
    } catch (e) {
      print('Error sending email: $e');
      // Fallback to web method if SMTP fails
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Email sending failed. Downloading report instead.'),
            backgroundColor: Colors.orange,
          ),
        );
        _downloadReport();
      }
    }
  }

  // Add a method to show report options dialog
  void _showReportOptionsDialog() {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations?.translate('generate_report') ?? 'Generate Report'),
          content: Text(localizations?.translate('report_options') ?? 'Choose how you want to receive your report:'),
          actions: [
            // TextButton(
            //   onPressed: () {
            //     Navigator.of(context).pop();
            //     _generateAndSendReport();
            //   },
            //   // child: Text(localizations?.translate('send_email') ?? 'Send to Email'),
            // ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _downloadReport();
              },
              child: Text(localizations?.translate('download') ?? 'Download PDF'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('cancel') ?? 'Cancel'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _downloadReport() async {
    setState(() {
      _isGeneratingReport = true;
    });

    try {
      final pdfBytes = await _generatePdfReport();
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
      );
    } catch (e) {
      print('Error downloading report: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error downloading report: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingReport = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context);
    final localizations = AppLocalizations.of(context);
    final bool hasAdminAccess = _currentUser?.role == 'admin' || _currentUser?.role == 'sub_admin';

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations?.translate('profile') ?? 'Profile'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          if (_isEditing)
            IconButton(
              icon: Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _isEditing = false;
                  _usernameController.text = _currentUser?.username ?? '';
                  _phoneController.text = _currentUser?.phoneNumber ?? '';
                  _emailController.text = _currentUser?.email ?? '';
                });
              },
              tooltip: localizations?.translate('cancel') ?? 'Cancel',
            ),
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: _signOut,
            tooltip: localizations?.translate('sign_out') ?? 'Sign Out',
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileHeader(),
                  SizedBox(height: 24),
                  
                  // Admin Stats Section
                  if (hasAdminAccess) ...[
                    _buildAdminStats(),
                    SizedBox(height: 24),
                  ],
                  
                  _buildSectionTitle(localizations?.translate('personal_info') ?? 'Personal Information'),
                  _isEditing ? _buildEditInfoForm() : _buildInfoCard(),
                  SizedBox(height: 24),
                  
                  // Admin Section
                  if (hasAdminAccess) _buildAdminSection(_currentUser?.role ?? 'user'),
                  
                  // Account Settings - Only show for regular users
                  if (!hasAdminAccess) ...[
                    _buildSectionTitle(localizations?.translate('account_settings') ?? 'Account Settings'),
                    _buildSettingsList(),
                    SizedBox(height: 24),
                  ],
                  
                  // App Settings
                  _buildSectionTitle(localizations?.translate('app_settings') ?? 'App Settings'),
                  _buildAppSettings(themeNotifier, languageNotifier),
                  SizedBox(height: 24),
                  
                  // Action Buttons
                  _isEditing ? _buildEditActionButtons() : _buildSignOutButton(),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileHeader() {
    final localizations = AppLocalizations.of(context);
    
    return Center(
      child: Column(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.deepPurple.shade100,
                backgroundImage: _currentUser?.profileImageUrl != null &&
                        _currentUser!.profileImageUrl!.isNotEmpty
                    ? NetworkImage(_currentUser!.profileImageUrl!)
                    : null,
                child: _currentUser?.profileImageUrl == null ||
                        _currentUser!.profileImageUrl!.isEmpty
                    ? Icon(
                        Icons.person,
                        size: 50,
                        color: Colors.deepPurple,
                      )
                    : null,
              ),
              if (!_isUploadingImage)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.deepPurple,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.camera_alt,
                        size: 20,
                        color: Colors.white,
                      ),
                      onPressed: _uploadProfileImage,
                    ),
                  ),
                ),
              if (_isUploadingImage)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 16),
          Text(
            _currentUser?.username ?? localizations?.translate('user') ?? 'User',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text(
            _currentUser?.email ?? localizations?.translate('no_email') ?? 'No email',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
          SizedBox(height: 8),
          Chip(
            backgroundColor: _getRoleColor(_currentUser?.role ?? 'user'),
            label: Text(
              _getRoleDisplayName(_currentUser?.role ?? 'user'),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (!_isEditing)
            TextButton(
              onPressed: () => setState(() => _isEditing = true),
              child: Text(localizations?.translate('edit_profile') ?? 'Edit Profile'),
            ),
        ],
      ),
    );
  }

  Widget _buildAdminStats() {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics, color: Colors.deepPurple),
                SizedBox(width: 8),
                Text(
                  localizations?.translate('quick_stats') ?? 'Quick Stats',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(localizations?.translate('pending_orders') ?? 'Pending\nOrders', _pendingOrders.toString(), Colors.orange),
                _buildStatItem(localizations?.translate('total_orders') ?? 'Total\nOrders', _totalOrders.toString(), Colors.blue),
                _buildStatItem(localizations?.translate('total_users') ?? 'Total\nUsers', _totalUsers.toString(), Colors.green),
                _buildStatItem(localizations?.translate('products') ?? 'Products', _totalProducts.toString(), Colors.purple),
              ],
            ),
            // Show unread tickets count
            if (_unreadTickets > 0) ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.notification_important, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text(
                      '${localizations?.translate('new_help_tickets') ?? 'New Help Tickets'}: $_unreadTickets',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildEditInfoForm() {
    final localizations = AppLocalizations.of(context);
    
    return Form(
      key: _formKey,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            children: [
              TextFormField(
                controller: _usernameController,
                decoration: InputDecoration(
                  labelText: localizations?.translate('full_name') ?? 'Full Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return localizations?.translate('name_required') ?? 'Name is required';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return localizations?.translate('email_required') ?? 'Email is required';
                  }
                  if (!value.contains('@')) {
                    return localizations?.translate('valid_email') ?? 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: localizations?.translate('phone') ?? 'Phone Number',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditActionButtons() {
    final localizations = AppLocalizations.of(context);
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ElevatedButton(
          onPressed: () {
            setState(() {
              _isEditing = false;
              _usernameController.text = _currentUser?.username ?? '';
              _phoneController.text = _currentUser?.phoneNumber ?? '';
              _emailController.text = _currentUser?.email ?? '';
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.grey,
            foregroundColor: Colors.white,
          ),
          child: Text(localizations?.translate('cancel') ?? 'Cancel'),
        ),
        ElevatedButton(
          onPressed: _updateUserInfo,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
          ),
          child: Text(localizations?.translate('save_changes') ?? 'Save Changes'),
        ),
      ],
    );
  }

  Widget _buildSignOutButton() {
    final localizations = AppLocalizations.of(context);
    
    return Center(
      child: ElevatedButton.icon(
        onPressed: _signOut,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
        icon: Icon(Icons.logout),
        label: Text(localizations?.translate('sign_out') ?? 'Sign Out'),
      ),
    );
  }

  Widget _buildAdminSection(String role) {
    final localizations = AppLocalizations.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('${_getRoleDisplayName(role)} ${localizations?.translate('tools') ?? 'Tools'}'),
        Card(
          elevation: 2,
          child: Column(
            children: [
              _buildSettingsTile(
                icon: Icons.dashboard,
                title: localizations?.translate('admin_dashboard') ?? 'Admin Dashboard',
                onTap: () {
                  Get.to(() => AdminDashboard());
                },
              ),
              Divider(height: 1),
              _buildSettingsTile(
                icon: Icons.shopping_cart,
                title: localizations?.translate('order_management') ?? 'Order Management',
                onTap: () {
                  Get.to(() => OrderManagement());
                },
              ),
              Divider(height: 1),
              _buildSettingsTile(
                icon: Icons.inventory,
                title: localizations?.translate('product_management') ?? 'Product Management',
                onTap: () {
                  Get.to(() => ProductManagementScreen());
                },
              ),
              Divider(height: 1),
              _buildSettingsTile(
                icon: Icons.category,
                title: localizations?.translate('category_management') ?? 'Category Management',
                onTap: () {
                  Get.to(() => CategoriesScreen());
                },
              ),
              // Help Tickets Management for Admins
              Divider(height: 1),
              _buildSettingsTile(
                icon: Icons.help_center,
                title: localizations?.translate('help_tickets') ?? 'Help Tickets',
                trailing: _unreadTickets > 0 
                  ? Badge(
                      backgroundColor: Colors.red,
                      label: Text(
                        _unreadTickets.toString(),
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    )
                  : null,
                onTap: _navigateToHelpTickets,
              ),
              // Report Generation for Admins
              Divider(height: 1),
              _buildSettingsTile(
                icon: Icons.summarize,
                title: localizations?.translate('generate_report') ?? 'Generate Report',
                trailing: _isGeneratingReport 
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
                onTap: _isGeneratingReport ? null : _showReportOptionsDialog,
              ),
              if (role == 'admin') ...[
                Divider(height: 1),
                _buildSettingsTile(
                  icon: Icons.people,
                  title: localizations?.translate('user_management') ?? 'User Management',
                  onTap: () {
                    Get.to(() => UserManagementScreen());
                  },
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 24),
      ],
    );
  }

  Widget _buildInfoCard() {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoItem(Icons.person, localizations?.translate('name') ?? 'Name', _currentUser?.username ?? localizations?.translate('not_set') ?? 'Not set'),
            SizedBox(height: 12),
            _buildInfoItem(Icons.email, 'Email', _currentUser?.email ?? localizations?.translate('not_set') ?? 'Not set'),
            SizedBox(height: 12),
            _buildInfoItem(Icons.phone, localizations?.translate('phone') ?? 'Phone', _currentUser?.phoneNumber?.isNotEmpty == true 
                ? _currentUser!.phoneNumber! 
                : localizations?.translate('not_set') ?? 'Not set'),
            SizedBox(height: 12),
            _buildInfoItem(Icons.calendar_today, localizations?.translate('member_since') ?? 'Member since', 
                _currentUser?.createdAt != null 
                    ? '${_currentUser!.createdAt?.day}/${_currentUser!.createdAt?.month}/${_currentUser!.createdAt?.year}'
                    : localizations?.translate('unknown') ?? 'Unknown'),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.deepPurple, size: 20),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.deepPurple,
        ),
      ),
    );
  }

  Widget _buildSettingsList() {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      elevation: 2,
      child: Column(
        children: [
          _buildSettingsTile(
            icon: Icons.shopping_bag,
            title: localizations?.translate('my_orders') ?? 'My Orders',
            onTap: () {
              Get.to(() => UserOrdersScreen());
            },
          ),
          Divider(height: 1),
          _buildSettingsTile(
            icon: Icons.favorite,
            title: localizations?.translate('wishlist') ?? 'Wishlist',
            onTap: () {
              Get.to(() => WishlistScreen());
            },
          ),
          // Enhanced: Help & Support for regular users with notification badge
          Divider(height: 1),
          _buildSettingsTile(
            icon: Icons.help_outline,
            title: localizations?.translate('help_support') ?? 'Help & Support',
            trailing: _userUnreadReplies > 0 
              ? Badge(
                  backgroundColor: Colors.red,
                  label: Text(
                    _userUnreadReplies.toString(),
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                )
              : null,
            onTap: _showHelpDialog,
          ),
          // Report Generation for regular users
          Divider(height: 1),
          _buildSettingsTile(
            icon: Icons.summarize,
            title: localizations?.translate('generate_report') ?? 'Generate Report',
            trailing: _isGeneratingReport 
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
            onTap: _isGeneratingReport ? null : _showReportOptionsDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildAppSettings(ThemeNotifier themeNotifier, LanguageNotifier languageNotifier) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      elevation: 2,
      child: Column(
        children: [
          _buildSettingsTile(
            icon: Icons.dark_mode,
            title: localizations?.translate('dark_mode') ?? 'Dark Mode',
            trailing: Switch(
              value: themeNotifier.isDarkMode,
              onChanged: (value) {
                themeNotifier.toggleTheme();
              },
            ),
          ),
          Divider(height: 1),
          _buildSettingsTile(
            icon: Icons.language,
            title: localizations?.translate('language') ?? 'Language',
            subtitle: _getLanguageName(languageNotifier.currentLanguage),
            onTap: () => _showLanguageDialog(languageNotifier),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.deepPurple),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: trailing,
      onTap: onTap,
    );
  }
}

// MODIFIED: Help Tickets Screen without index requirements
class HelpTicketsScreen extends StatefulWidget {
  const HelpTicketsScreen({super.key});

  @override
  State<HelpTicketsScreen> createState() => _HelpTicketsScreenState();
}

class _HelpTicketsScreenState extends State<HelpTicketsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String _selectedFilter = 'all'; // all, open, closed

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(localizations?.translate('help_tickets') ?? 'Help Tickets'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedFilter = value;
              });
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'all',
                child: Text(localizations?.translate('all_tickets') ?? 'All Tickets'),
              ),
              PopupMenuItem(
                value: 'open',
                child: Text(localizations?.translate('open_tickets') ?? 'Open Tickets'),
              ),
              PopupMenuItem(
                value: 'closed',
                child: Text(localizations?.translate('closed_tickets') ?? 'Closed Tickets'),
              ),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('help_tickets')
            .orderBy('updatedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          final tickets = snapshot.data?.docs ?? [];
          
          // MODIFIED: Filter locally instead of in query
          final filteredTickets = _selectedFilter == 'all' 
              ? tickets 
              : tickets.where((ticket) {
                  final data = ticket.data() as Map<String, dynamic>;
                  return data['status'] == _selectedFilter;
                }).toList();

          if (filteredTickets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.help_outline,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    localizations?.translate('no_tickets') ?? 'No help tickets found',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: filteredTickets.length,
            itemBuilder: (context, index) {
              final ticket = filteredTickets[index];
              final ticketData = ticket.data() as Map<String, dynamic>;
              
              return _buildTicketCard(ticket.id, ticketData);
            },
          );
        },
      ),
    );
  }

  Widget _buildTicketCard(String ticketId, Map<String, dynamic> ticketData) {
    final localizations = AppLocalizations.of(context);
    final isOpen = ticketData['status'] == 'open';
    final adminRead = ticketData['adminRead'] ?? false;
    final createdAt = ticketData['createdAt'] as Timestamp?;
    final hasUnreadReply = ticketData['lastReplyFrom'] == 'user' && !adminRead;
    
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: hasUnreadReply ? 3 : 1,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isOpen ? Colors.orange : Colors.green,
          child: Icon(
            isOpen ? Icons.help_outline : Icons.check,
            color: Colors.white,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                ticketData['title'] ?? localizations?.translate('no_subject') ?? 'No Subject',
                style: TextStyle(
                  fontWeight: hasUnreadReply ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
            if (hasUnreadReply)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  localizations?.translate('new') ?? 'NEW',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${localizations?.translate('from') ?? 'From'}: ${ticketData['userName'] ?? 'Unknown User'}',
              style: TextStyle(fontSize: 12),
            ),
            if (createdAt != null)
              Text(
                '${localizations?.translate('created') ?? 'Created'}: ${_formatDate(createdAt.toDate())}',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Chip(
              label: Text(
                isOpen 
                  ? (localizations?.translate('open') ?? 'Open')
                  : (localizations?.translate('closed') ?? 'Closed'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
              backgroundColor: isOpen ? Colors.orange : Colors.green,
            ),
            if (isOpen)
              Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
        onTap: () => _navigateToTicketConversation(ticketId, ticketData),
      ),
    );
  }

  void _navigateToTicketConversation(String ticketId, Map<String, dynamic> ticketData) {
    Get.to(() => TicketConversationScreen(
      ticketId: ticketId,
      ticketData: ticketData,
      isAdmin: true,
    ));
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

// MODIFIED: User Tickets Screen without index requirements
class UserTicketsScreen extends StatefulWidget {
  final String userId;
  
  const UserTicketsScreen({super.key, required this.userId});

  @override
  State<UserTicketsScreen> createState() => _UserTicketsScreenState();
}

class _UserTicketsScreenState extends State<UserTicketsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(localizations?.translate('my_tickets') ?? 'My Tickets'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // MODIFIED: Simple query without complex where clauses
        stream: _firestore
            .collection('help_tickets')
            .where('userId', isEqualTo: widget.userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          final tickets = snapshot.data?.docs ?? [];
          
          // MODIFIED: Sort locally instead of in query
          tickets.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aUpdated = aData['updatedAt'] as Timestamp?;
            final bUpdated = bData['updatedAt'] as Timestamp?;
            
            if (aUpdated == null || bUpdated == null) return 0;
            return bUpdated.compareTo(aUpdated); // Descending order
          });

          if (tickets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.help_outline,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    localizations?.translate('no_tickets_yet') ?? 'No tickets yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    localizations?.translate('create_ticket_help') ?? 'Create a ticket to get help with your issues',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: tickets.length,
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              final ticketData = ticket.data() as Map<String, dynamic>;
              
              return _buildUserTicketCard(ticket.id, ticketData);
            },
          );
        },
      ),
    );
  }

  Widget _buildUserTicketCard(String ticketId, Map<String, dynamic> ticketData) {
    final localizations = AppLocalizations.of(context);
    final isOpen = ticketData['status'] == 'open';
    final hasUnreadReply = ticketData['hasUnreadReply'] ?? false;
    final createdAt = ticketData['createdAt'] as Timestamp?;
    
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: hasUnreadReply ? 3 : 1,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isOpen ? Colors.orange : Colors.green,
          child: Icon(
            isOpen ? Icons.help_outline : Icons.check,
            color: Colors.white,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                ticketData['title'] ?? localizations?.translate('no_subject') ?? 'No Subject',
                style: TextStyle(
                  fontWeight: hasUnreadReply ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
            if (hasUnreadReply)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  localizations?.translate('reply') ?? 'REPLY',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (createdAt != null)
              Text(
                '${localizations?.translate('created') ?? 'Created'}: ${_formatDate(createdAt.toDate())}',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            Text(
              isOpen 
                ? (localizations?.translate('status_open') ?? 'Status: Open')
                : (localizations?.translate('status_resolved') ?? 'Status: Resolved'),
              style: TextStyle(
                fontSize: 12,
                color: isOpen ? Colors.orange : Colors.green,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: () => _navigateToTicketConversation(ticketId, ticketData),
      ),
    );
  }

  void _navigateToTicketConversation(String ticketId, Map<String, dynamic> ticketData) {
    Get.to(() => TicketConversationScreen(
      ticketId: ticketId,
      ticketData: ticketData,
      isAdmin: false,
    ));
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

// Ticket Conversation Screen remains the same (no index requirements here)
class TicketConversationScreen extends StatefulWidget {
  final String ticketId;
  final Map<String, dynamic> ticketData;
  final bool isAdmin;
  
  const TicketConversationScreen({
    super.key, 
    required this.ticketId, 
    required this.ticketData,
    required this.isAdmin,
  });

  @override
  State<TicketConversationScreen> createState() => _TicketConversationScreenState();
}

class _TicketConversationScreenState extends State<TicketConversationScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _markAsRead() async {
    try {
      if (widget.isAdmin) {
        await _firestore.collection('help_tickets').doc(widget.ticketId).update({
          'adminRead': true,
        });
      } else {
        await _firestore.collection('help_tickets').doc(widget.ticketId).update({
          'userRead': true,
          'hasUnreadReply': false,
        });
      }
    } catch (e) {
      print('Error marking ticket as read: $e');
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    setState(() {
      _isSending = true;
    });

    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return;

      final message = _messageController.text.trim();
      _messageController.clear();

      // Add message to subcollection
      await _firestore
          .collection('help_tickets')
          .doc(widget.ticketId)
          .collection('messages')
          .add({
        'message': message,
        'senderId': currentUser.uid,
        'senderName': widget.isAdmin ? 'Admin' : widget.ticketData['userName'],
        'senderType': widget.isAdmin ? 'admin' : 'user',
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Update ticket metadata
      await _firestore.collection('help_tickets').doc(widget.ticketId).update({
        'lastReplyFrom': widget.isAdmin ? 'admin' : 'user',
        'updatedAt': FieldValue.serverTimestamp(),
        'adminRead': widget.isAdmin,
        'userRead': !widget.isAdmin,
        'hasUnreadReply': !widget.isAdmin, // Set to true if user is replying
      });

      // Auto-scroll to bottom
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });

    } catch (e) {
      print('Error sending message: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  Future<void> _updateTicketStatus(String status) async {
    final localizations = AppLocalizations.of(context);
    
    try {
      await _firestore.collection('help_tickets').doc(widget.ticketId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'closed'
                ? (localizations?.translate('ticket_closed') ?? 'Ticket marked as resolved')
                : (localizations?.translate('ticket_reopened') ?? 'Ticket reopened'),
          ),
          backgroundColor: status == 'closed' ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating ticket status'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final isOpen = widget.ticketData['status'] == 'open';
    
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.ticketData['title'] ?? 'Support Ticket',
              style: TextStyle(fontSize: 16),
            ),
            Text(
              isOpen 
                ? (localizations?.translate('open') ?? 'Open')
                : (localizations?.translate('resolved') ?? 'Resolved'),
              style: TextStyle(
                fontSize: 12,
                color: isOpen ? Colors.orange : Colors.green,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          if (widget.isAdmin)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'close') {
                  _updateTicketStatus('closed');
                } else if (value == 'reopen') {
                  _updateTicketStatus('open');
                }
              },
              itemBuilder: (context) => [
                if (isOpen)
                  PopupMenuItem(
                    value: 'close',
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 20),
                        SizedBox(width: 8),
                        Text(localizations?.translate('mark_resolved') ?? 'Mark as Resolved'),
                      ],
                    ),
                  ),
                if (!isOpen)
                  PopupMenuItem(
                    value: 'reopen',
                    child: Row(
                      children: [
                        Icon(Icons.refresh, color: Colors.orange, size: 20),
                        SizedBox(width: 8),
                        Text(localizations?.translate('reopen') ?? 'Reopen'),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          // Ticket Info Header
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.person, size: 16, color: Colors.grey),
                    SizedBox(width: 8),
                    Text(
                      widget.ticketData['userName'] ?? 'Unknown User',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Spacer(),
                    Text(
                      widget.ticketData['createdAt'] != null
                          ? _formatDate((widget.ticketData['createdAt'] as Timestamp).toDate())
                          : '',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                if (widget.ticketData['userEmail'] != null && widget.ticketData['userEmail'].isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(Icons.email, size: 16, color: Colors.grey),
                        SizedBox(width: 8),
                        Text(
                          widget.ticketData['userEmail'],
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          
          // Messages
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('help_tickets')
                  .doc(widget.ticketId)
                  .collection('messages')
                  .orderBy('timestamp', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error loading messages: ${snapshot.error}'),
                  );
                }

                final messages = snapshot.data?.docs ?? [];

                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      localizations?.translate('no_messages') ?? 'No messages yet',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index].data() as Map<String, dynamic>;
                    return _buildMessageBubble(message);
                  },
                );
              },
            ),
          ),
          
          // Message Input (only show if ticket is open or user can reply)
          if (isOpen || !widget.isAdmin)
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: widget.isAdmin 
                            ? (localizations?.translate('admin_reply_hint') ?? 'Type your reply to help the user...')
                            : (localizations?.translate('user_reply_hint') ?? 'Type your message or follow-up question...'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.deepPurple,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: _isSending ? null : _sendMessage,
                      icon: _isSending 
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Icon(Icons.send, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isCurrentUserMessage = widget.isAdmin 
        ? message['senderType'] == 'admin' 
        : message['senderType'] == 'user';
    final timestamp = message['timestamp'] as Timestamp?;
    final isAdminMessage = message['senderType'] == 'admin';
    
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isCurrentUserMessage 
            ? MainAxisAlignment.end 
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isCurrentUserMessage) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: isAdminMessage ? Colors.deepPurple : Colors.blue,
              child: Icon(
                isAdminMessage ? Icons.admin_panel_settings : Icons.person,
                size: 16,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isCurrentUserMessage 
                    ? Colors.deepPurple 
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(isCurrentUserMessage ? 16 : 4),
                  bottomRight: Radius.circular(isCurrentUserMessage ? 4 : 16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isCurrentUserMessage)
                    Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        message['senderName'] ?? 'Unknown',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isAdminMessage ? Colors.deepPurple : Colors.grey.shade600,
                        ),
                      ),
                    ),
                  Text(
                    message['message'] ?? '',
                    style: TextStyle(
                      color: isCurrentUserMessage ? Colors.white : Colors.black87,
                      fontSize: 14,
                    ),
                  ),
                  if (timestamp != null)
                    Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        _formatTime(timestamp.toDate()),
                        style: TextStyle(
                          fontSize: 10,
                          color: isCurrentUserMessage 
                              ? Colors.white70 
                              : Colors.grey.shade500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (isCurrentUserMessage) ...[
            SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: isAdminMessage ? Colors.deepPurple : Colors.blue,
              child: Icon(
                isAdminMessage ? Icons.admin_panel_settings : Icons.person,
                size: 16,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}