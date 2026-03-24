import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminCheck {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user's role
  static Future<String> getCurrentUserRole() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'user';
      
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      
      if (userDoc.exists && userDoc.data() != null) {
        final userData = userDoc.data()!;
        return userData['role'] ?? 'user';
      }
      return 'user';
    } catch (e) {
      print('Error getting user role: $e');
      return 'user';
    }
  }

  // Check if current user is admin
  static Future<bool> isCurrentUserAdmin() async {
    final role = await getCurrentUserRole();
    return role == 'admin';
  }

  // Check if current user is sub-admin
  static Future<bool> isCurrentUserSubAdmin() async {
    final role = await getCurrentUserRole();
    return role == 'sub_admin';
  }

  // Check if current user has admin privileges (either admin or sub-admin)
  static Future<bool> hasAdminPrivileges() async {
    final role = await getCurrentUserRole();
    return role == 'admin' || role == 'sub_admin';
  }

  // Check if a specific user ID is admin
  static Future<bool> isUserAdmin(String uid) async {
    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists && userDoc.data() != null) {
        final userData = userDoc.data()!;
        return userData['role'] == 'admin';
      }
      return false;
    } catch (e) {
      print('Error checking admin status: $e');
      return false;
    }
  }

  // Check if a specific user ID is sub-admin
  static Future<bool> isUserSubAdmin(String uid) async {
    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists && userDoc.data() != null) {
        final userData = userDoc.data()!;
        return userData['role'] == 'sub_admin';
      }
      return false;
    } catch (e) {
      print('Error checking sub-admin status: $e');
      return false;
    }
  }

  // Check if a specific user ID has admin privileges
  static Future<bool> userHasAdminPrivileges(String uid) async {
    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists && userDoc.data() != null) {
        final userData = userDoc.data()!;
        final role = userData['role'];
        return role == 'admin' || role == 'sub_admin';
      }
      return false;
    } catch (e) {
      print('Error checking admin privileges: $e');
      return false;
    }
  }
}