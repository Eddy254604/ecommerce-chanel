// admin_model.dart
import 'package:ecommerce_eddy/core/models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminModel extends UserModel {
  final List<String> managedCategories;
  final List<String> permissions;
  final Map<String, dynamic>? adminPreferences;

  AdminModel({
    required super.uid,
    required super.username,
    required super.email,
    super.phoneNumber,
    super.profileImageUrl,
    super.createdAt,
    super.lastLogin,
    super.emailVerified,
    super.favoriteCategories,
    super.shippingAddress,
    super.wishlist,
    super.loyaltyPoints,
    required this.managedCategories,
    required this.permissions,
    this.adminPreferences,
  }) : super(
          role: 'admin',
        );

  factory AdminModel.fromDocument(String uid, Map<String, dynamic> doc) {
    return AdminModel(
      uid: uid,
      username: doc['username'] ?? '',
      email: doc['email'] ?? '',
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
      managedCategories: doc['managedCategories'] != null 
          ? List<String>.from(doc['managedCategories']) 
          : [],
      permissions: doc['permissions'] != null 
          ? List<String>.from(doc['permissions']) 
          : [],
      adminPreferences: doc['adminPreferences'] != null 
          ? Map<String, dynamic>.from(doc['adminPreferences']) 
          : null,
    );
  }

  @override
  Map<String, dynamic> toMap() {
    Map<String, dynamic> map = super.toMap();
    map.addAll({
      'managedCategories': managedCategories,
      'permissions': permissions,
      'adminPreferences': adminPreferences,
    });
    return map;
  }

  // Remove the @override annotation since the signature is different
  // or keep the same signature as UserModel.copyWith
  @override
  AdminModel copyWith({
    String? uid,
    String? username,
    String? email,
    String? role, // Include role parameter to match parent signature
    String? phoneNumber,
    String? profileImageUrl,
    DateTime? createdAt,
    DateTime? lastLogin,
    bool? emailVerified,
    List<String>? favoriteCategories,
    Map<String, dynamic>? shippingAddress,
    List<String>? wishlist,
    int? loyaltyPoints,
    List<String>? managedCategories,
    List<String>? permissions,
    Map<String, dynamic>? adminPreferences,
  }) {
    return AdminModel(
      uid: uid ?? this.uid,
      username: username ?? this.username,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
      emailVerified: emailVerified ?? this.emailVerified,
      favoriteCategories: favoriteCategories ?? this.favoriteCategories,
      shippingAddress: shippingAddress ?? this.shippingAddress,
      wishlist: wishlist ?? this.wishlist,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      managedCategories: managedCategories ?? this.managedCategories,
      permissions: permissions ?? this.permissions,
      adminPreferences: adminPreferences ?? this.adminPreferences,
    );
  }
}