import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_eddy/auth/login.dart';
import 'package:ecommerce_eddy/features/admin/screens/root.dart';
import 'package:ecommerce_eddy/features/user/screens/user_root.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // If user is not logged in, show login page
        if (snapshot.data == null) {
          return const LoginPage();
        }

        // If user is logged in, determine which root to show based on role
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(snapshot.data!.uid)
              .get(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (userSnapshot.hasData && userSnapshot.data!.exists) {
              final userData = userSnapshot.data!.data() as Map<String, dynamic>;
              final role = userData['role'] ?? 'user';

              if (role == 'admin') {
                return const AdminRootScreen();
              } else {
                return const UserRootScreen();
              }
            }

            // If user data doesn't exist, show login page
            return const LoginPage();
          },
        );
      },
    );
  }
}