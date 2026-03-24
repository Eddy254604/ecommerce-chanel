import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_eddy/core/models/user_model.dart';
import 'package:ecommerce_eddy/core/models/admin_model.dart';

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get the current user
  User? get currentUser => _auth.currentUser;

  // Stream of authentication state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Stream of user data for the current user
  Stream<UserModel?> get currentUserData {
    return _auth.authStateChanges().asyncMap((user) {
      if (user != null) {
        return getUserData(user.uid);
      }
      return null;
    });
  }

  // Create user document in Firestore after registration
  Future<void> createUserDocument(UserModel user) async {
    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(user.toMap());
    } catch (e) {
      throw Exception('Failed to create user document: $e');
    }
  }

  // Get user data from Firestore
  Future<UserModel> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = 
          await _firestore.collection('users').doc(uid).get();
      
      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        
        if (data['role'] == 'admin') {
          return AdminModel.fromDocument(uid, data);
        } else {
          return UserModel.fromDocument(uid, data);
        }
      } else {
        throw Exception('User document does not exist');
      }
    } catch (e) {
      throw Exception('Failed to get user data: $e');
    }
  }

  // Update user data in Firestore
  Future<void> updateUserData(UserModel user) async {
    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .update(user.toMap());
    } catch (e) {
      throw Exception('Failed to update user data: $e');
    }
  }

  // Check if user is admin
  Future<bool> isUserAdmin(String uid) async {
    try {
      DocumentSnapshot doc = 
          await _firestore.collection('users').doc(uid).get();
      
      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return data['role'] == 'admin';
      }
      return false;
    } catch (e) {
      throw Exception('Failed to check admin status: $e');
    }
  }

  // Update user's last login time
  Future<void> updateLastLogin(String uid) async {
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .update({
            'lastLogin': FieldValue.serverTimestamp()
          });
    } catch (e) {
      throw Exception('Failed to update last login: $e');
    }
  }

  // Register user with email and password
  Future<UserModel> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String username,
  }) async {
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Create user model
      UserModel newUser = UserModel(
        uid: userCredential.user!.uid,
        username: username,
        email: email,
        role: 'user',
      );

      // Save user to Firestore
      await createUserDocument(newUser);

      // Send email verification
      await userCredential.user!.sendEmailVerification();

      return newUser;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Failed to register: $e');
    }
  }

  // Sign in with email and password
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Check if email is verified
      if (!userCredential.user!.emailVerified) {
        await _auth.signOut();
        throw Exception('Please verify your email before signing in');
      }

      // Update last login time
      await updateLastLogin(userCredential.user!.uid);

      // Get user data
      return await getUserData(userCredential.user!.uid);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Failed to sign in: $e');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception('Failed to sign out: $e');
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Failed to send password reset email: $e');
    }
  }

  // Update user profile
  Future<void> updateProfile({
    required String uid,
    String? username,
    String? phoneNumber,
    String? profileImageUrl,
  }) async {
    try {
      Map<String, dynamic> updates = {};
      
      if (username != null) updates['username'] = username;
      if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
      if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;

      await _firestore
          .collection('users')
          .doc(uid)
          .update(updates);
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  // Promote a user to admin
  Future<void> promoteToAdmin(String uid, {
    List<String> managedCategories = const [],
    List<String> permissions = const [],
  }) async {
    try {
      // First get the current user data
      UserModel user = await getUserData(uid);
      
      // Create an AdminModel from the user data
      AdminModel admin = AdminModel(
        uid: user.uid,
        username: user.username,
        email: user.email,
        phoneNumber: user.phoneNumber,
        profileImageUrl: user.profileImageUrl,
        createdAt: user.createdAt,
        lastLogin: user.lastLogin,
        emailVerified: user.emailVerified,
        favoriteCategories: user.favoriteCategories,
        shippingAddress: user.shippingAddress,
        wishlist: user.wishlist,
        loyaltyPoints: user.loyaltyPoints,
        managedCategories: managedCategories,
        permissions: permissions,
      );
      
      // Update the user document with admin data
      await _firestore
          .collection('users')
          .doc(uid)
          .update(admin.toMap());
    } catch (e) {
      throw Exception('Failed to promote user to admin: $e');
    }
  }

  // Demote an admin to user
  Future<void> demoteToUser(String uid) async {
    try {
      // First get the current admin data
      AdminModel admin = await getUserData(uid) as AdminModel;
      
      // Create a UserModel from the admin data
      UserModel user = UserModel(
        uid: admin.uid,
        username: admin.username,
        email: admin.email,
        role: 'user',
        phoneNumber: admin.phoneNumber,
        profileImageUrl: admin.profileImageUrl,
        createdAt: admin.createdAt,
        lastLogin: admin.lastLogin,
        emailVerified: admin.emailVerified,
        favoriteCategories: admin.favoriteCategories,
        shippingAddress: admin.shippingAddress,
        wishlist: admin.wishlist,
        loyaltyPoints: admin.loyaltyPoints,
      );
      
      // Update the user document
      await _firestore
          .collection('users')
          .doc(uid)
          .update(user.toMap());
    } catch (e) {
      throw Exception('Failed to demote admin to user: $e');
    }
  }

  // Add product to user's wishlist
  Future<void> addToWishlist(String uid, String productId) async {
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .update({
            'wishlist': FieldValue.arrayUnion([productId])
          });
    } catch (e) {
      throw Exception('Failed to add to wishlist: $e');
    }
  }

  // Remove product from user's wishlist
  Future<void> removeFromWishlist(String uid, String productId) async {
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .update({
            'wishlist': FieldValue.arrayRemove([productId])
          });
    } catch (e) {
      throw Exception('Failed to remove from wishlist: $e');
    }
  }

  // Update user's shipping address
  Future<void> updateShippingAddress(String uid, Map<String, dynamic> address) async {
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .update({
            'shippingAddress': address
          });
    } catch (e) {
      throw Exception('Failed to update shipping address: $e');
    }
  }

  // Handle Firebase Auth exceptions
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Please use a stronger password.';
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled.';
      default:
        return 'An authentication error occurred. Please try again.';
    }
  }

  // Check if email is verified
  Future<bool> checkEmailVerified() async {
    try {
      // Reload user to get latest email verification status
      await _auth.currentUser?.reload();
      return _auth.currentUser?.emailVerified ?? false;
    } catch (e) {
      throw Exception('Failed to check email verification status: $e');
    }
  }

  // Resend email verification
  Future<void> resendEmailVerification() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
    } catch (e) {
      throw Exception('Failed to resend verification email: $e');
    }
  }

  // Delete user account
  Future<void> deleteAccount() async {
    try {
      String uid = _auth.currentUser!.uid;
      
      // Delete user document from Firestore
      await _firestore.collection('users').doc(uid).delete();
      
      // Delete user from Firebase Auth
      await _auth.currentUser!.delete();
    } catch (e) {
      throw Exception('Failed to delete account: $e');
    }
  }
}