import 'package:ecommerce_eddy/features/user/wishlist/wishlist_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_eddy/features/user/screens/home_screen.dart';
import 'package:ecommerce_eddy/features/user/screens/search_screen.dart';
import 'package:ecommerce_eddy/features/user/cart/cart_screen.dart';
import 'package:ecommerce_eddy/features/user/profile/profile_screen.dart';
import 'package:ecommerce_eddy/auth/login.dart';
import 'package:ecommerce_eddy/features/admin/screens/root.dart'; 
import 'package:get/get.dart';
import 'package:ecommerce_eddy/features/user/cart/cart_controller.dart';
import 'package:ecommerce_eddy/features/admin/controllers/wishlist_controller.dart';

class UserRootScreen extends StatefulWidget {
  const UserRootScreen({super.key});

  @override
  State<UserRootScreen> createState() => _UserRootScreenState();
}

class _UserRootScreenState extends State<UserRootScreen> {
  late List<Widget> screens;
  int currentScreen = 0;
  late PageController controller;
  late CartController cartController;
  late WishlistController wishlistController;

  @override
  void initState() {
    super.initState();
    
    // Initialize controllers safely
    cartController = Get.put(CartController());
    wishlistController = Get.put(WishlistController());
    
    screens = [
      const HomeScreen(),
      const SearchScreen(),
      const CartScreen(),
      const WishlistScreen(),
      const ProfileScreen(),
    ];
    
    controller = PageController(initialPage: currentScreen);
    _checkAuthState();
  }

  @override
  void dispose() {
    controller.dispose();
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
            final isAdmin = role == 'admin' || role == 'sub_admin';
            
            // If user has admin access but trying to access user screen, redirect to admin screen
            if (isAdmin) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const AdminRootScreen()),
                  (route) => false,
                );
              });
            }
          } else {
            // User document doesn't exist, redirect to login
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const LoginPage()),
                (route) => false,
              );
            });
          }
        }).catchError((error) {
          // Error fetching user data, redirect to login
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

  Widget _buildCartIcon() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(currentScreen == 2 ? Icons.shopping_cart : Icons.shopping_cart_outlined),
        Obx(() {
          final count = cartController.itemCount;
          return count > 0 ? Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Text(
                count.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ) : const SizedBox.shrink();
        }),
      ],
    );
  }

  Widget _buildWishlistIcon() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(currentScreen == 3 ? Icons.favorite : Icons.favorite_border),
        Obx(() {
          final count = wishlistController.wishlistItems.length;
          return count > 0 ? Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Text(
                count.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ) : const SizedBox.shrink();
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        physics: const NeverScrollableScrollPhysics(),
        controller: controller,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentScreen,
        onDestinationSelected: (index) {
          setState(() {
            currentScreen = index;
          });
          controller.jumpToPage(currentScreen);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: "Home",
          ),
          NavigationDestination(
            icon: const Icon(Icons.search_outlined),
            selectedIcon: const Icon(Icons.search),
            label: "Search",
          ),
          NavigationDestination(
            icon: _buildCartIcon(),
            selectedIcon: _buildCartIcon(),
            label: "Cart",
          ),
          NavigationDestination(
            icon: _buildWishlistIcon(),
            selectedIcon: _buildWishlistIcon(),
            label: "Wishlist",
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: "Profile",
          ),
        ],
      ),
    );
  }
}