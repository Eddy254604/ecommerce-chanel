import 'package:flutter/material.dart';
import 'package:ecommerce_eddy/features/admin/screens/admin_dashboard.dart';
import 'package:ecommerce_eddy/features/admin/screens/category_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/product_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/order_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/user_management.dart';
import 'package:ecommerce_eddy/features/user/profile/profile_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_eddy/auth/login.dart';

class AdminRootScreen extends StatefulWidget {
  const AdminRootScreen({super.key});

  @override
  State<AdminRootScreen> createState() => _AdminRootScreenState();
}

class _AdminRootScreenState extends State<AdminRootScreen> {
  int _currentScreenIndex = 0;
  late PageController _pageController;
  bool _isSubAdmin = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentScreenIndex);
    _checkAuthState();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _checkAuthState() {
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (user == null) {
        // User signed out, navigate to login
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const LoginPage()),
            (route) => false,
          );
        });
      } else {
        // Verify user role matches this screen
        FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get()
            .then((doc) {
          if (doc.exists) {
            final role = doc.data()!['role'];
            final hasAdminAccess = role == 'admin' || role == 'sub_admin';
            
            if (!hasAdminAccess) {
              // User doesn't have permission for this screen
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                  (route) => false,
                );
              });
            } else {
              // Set sub-admin status for UI adjustments
              setState(() {
                _isSubAdmin = role == 'sub_admin';
                _loading = false;
              });
            }
          } else {
            // User document doesn't exist
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const LoginPage()),
                (route) => false,
              );
            });
          }
        }).catchError((error) {
          // Error fetching user data
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const LoginPage()),
              (route) => false,
            );
          });
        });
      }
    });
  }

  // Lazy load screens - better performance
  Widget _getScreen(int index) {
    // For sub-admins, adjust the index mapping
    if (_isSubAdmin) {
      switch (index) {
        case 0:
          return const AdminDashboard();
        case 1:
          return const ProductManagementScreen();
        case 2:
          return  OrderManagement();
        case 3:
          return const CategoriesScreen();
        case 4:
          return const ProfileScreen();
        default:
          return const AdminDashboard();
      }
    } else {
      // For admins, use normal indexing
      switch (index) {
        case 0:
          return const AdminDashboard();
        case 1:
          return const ProductManagementScreen();
        case 2:
          return  OrderManagement();
        case 3:
          return const UserManagementScreen();
        case 4:
          return const CategoriesScreen();
        case 5:
          return const ProfileScreen();
        default:
          return const AdminDashboard();
      }
    }
  }

  void _onDestinationSelected(int index) {
    setState(() {
      _currentScreenIndex = index;
    });
    _pageController.jumpToPage(_currentScreenIndex);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: PageView(
        physics: const NeverScrollableScrollPhysics(),
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _currentScreenIndex = index;
          });
        },
        children: List.generate(_isSubAdmin ? 5 : 6, (index) => _getScreen(index)),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentScreenIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: _isSubAdmin 
            ? [
                // For sub-admins (no user management)
                const NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: "Dashboard",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: "Products",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.list_alt_outlined),
                  selectedIcon: Icon(Icons.list_alt),
                  label: "Orders",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.category_outlined),
                  selectedIcon: Icon(Icons.category),
                  label: "Categories",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outlined),
                  selectedIcon: Icon(Icons.person),
                  label: "Profile",
                ),
              ]
            : [
                // For admins (with user management)
                const NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: "Dashboard",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: "Products",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.list_alt_outlined),
                  selectedIcon: Icon(Icons.list_alt),
                  label: "Orders",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.people_outlined),
                  selectedIcon: Icon(Icons.people),
                  label: "Users",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.category_outlined),
                  selectedIcon: Icon(Icons.category),
                  label: "Categories",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outlined),
                  selectedIcon: Icon(Icons.person),
                  label: "Profile",
                ),
              ],
      ),
    );
  }
}