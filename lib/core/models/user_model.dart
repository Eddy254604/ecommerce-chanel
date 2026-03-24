import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserModel {
  final String uid;
  final String username;
  final String email;
  final String role;
  final String? phoneNumber;
  final String? profileImageUrl;
  final DateTime? createdAt;
  final DateTime? lastLogin;
  final bool emailVerified;
  final List<String>? favoriteCategories;
  final Map<String, dynamic>? shippingAddress;
  final List<String>? wishlist;
  final int loyaltyPoints;

  UserModel({
    required this.uid,
    required this.username,
    required this.email,
    required this.role,
    this.phoneNumber,
    this.profileImageUrl,
    this.createdAt,
    this.lastLogin,
    this.emailVerified = false,
    this.favoriteCategories,
    this.shippingAddress,
    this.wishlist,
    this.loyaltyPoints = 0,
  });

  factory UserModel.fromDocument(String uid, Map<String, dynamic> doc) {
    return UserModel(
      uid: uid,
      username: doc['username'] ?? '',
      email: doc['email'] ?? '',
      role: doc['role'] ?? 'user',
      phoneNumber: doc['phoneNumber'],
      profileImageUrl: doc['profileImageUrl'],
      createdAt: doc['createdAt'] != null 
          ? (doc['createdAt'] as Timestamp).toDate() 
          : null,
      lastLogin: doc['lastLogin'] != null 
          ? (doc['lastLogin'] as Timestamp).toDate() 
          : null,
      emailVerified: doc['emailVerified'] ?? false,
      favoriteCategories: doc['favoriteCategories'] != null 
          ? List<String>.from(doc['favoriteCategories']) 
          : null,
      shippingAddress: doc['shippingAddress'] != null 
          ? Map<String, dynamic>.from(doc['shippingAddress']) 
          : null,
      wishlist: doc['wishlist'] != null 
          ? List<String>.from(doc['wishlist']) 
          : null,
      loyaltyPoints: doc['loyaltyPoints'] ?? 0,
    );
  }

  // Factory constructor for Google users
  factory UserModel.fromGoogleUser(User user) {
    return UserModel(
      uid: user.uid,
      username: user.displayName ?? user.email!.split('@')[0],
      email: user.email!,
      role: 'user',
      profileImageUrl: user.photoURL,
      emailVerified: user.emailVerified,
      createdAt: DateTime.now(),
      lastLogin: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'email': email,
      'role': role,
      'phoneNumber': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'lastLogin': lastLogin != null ? Timestamp.fromDate(lastLogin!) : null,
      'emailVerified': emailVerified,
      'favoriteCategories': favoriteCategories,
      'shippingAddress': shippingAddress,
      'wishlist': wishlist,
      'loyaltyPoints': loyaltyPoints,
    };
  }

  // Copy with method for updating fields
  UserModel copyWith({
    String? uid,
    String? username,
    String? email,
    String? role,
    String? phoneNumber,
    String? profileImageUrl,
    DateTime? createdAt,
    DateTime? lastLogin,
    bool? emailVerified,
    List<String>? favoriteCategories,
    Map<String, dynamic>? shippingAddress,
    List<String>? wishlist,
    int? loyaltyPoints,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
      emailVerified: emailVerified ?? this.emailVerified,
      favoriteCategories: favoriteCategories ?? this.favoriteCategories,
      shippingAddress: shippingAddress ?? this.shippingAddress,
      wishlist: wishlist ?? this.wishlist,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
    );
  }
}