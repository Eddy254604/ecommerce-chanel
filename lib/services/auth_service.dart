// auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class AuthService extends GetxService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Rx<User?> _user = Rx<User?>(null);
  final Rx<Map<String, dynamic>> _userData = Rx<Map<String, dynamic>>({});
  
  User? get currentUser => _user.value;
  Map<String, dynamic> get currentUserData => _userData.value;
  String get currentUserId => _user.value?.uid ?? '';
  bool get isLoggedIn => _user.value != null;
  String get role => _userData.value['role'] ?? 'user';
  
  @override
  void onInit() {
    super.onInit();
    _user.bindStream(_auth.authStateChanges());
    ever(_user, (User? user) {
      if (user != null) {
        _loadUserData(user.uid);
      } else {
        _userData.value = {};
      }
    });
  }
  
  Future<void> _loadUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _userData.value = doc.data() as Map<String, dynamic>;
      } else {
        // Create user document if it doesn't exist
        await _firestore.collection('users').doc(uid).set({
          'role': 'user',
          'email': _user.value?.email,
          'createdAt': FieldValue.serverTimestamp(),
        });
        _userData.value = {'role': 'user'};
      }
    } catch (e) {
      _userData.value = {'role': 'user'};
    }
  }
  
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      throw Exception('Sign in failed: $e');
    }
  }
  
  Future<void> signUp(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      throw Exception('Sign up failed: $e');
    }
  }
  
  Future<void> signOut() async {
    await _auth.signOut();
  }
}