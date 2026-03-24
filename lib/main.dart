import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_eddy/features/admin/controllers/order_controller.dart';
import 'package:ecommerce_eddy/features/admin/controllers/wishlist_controller.dart';
import 'package:ecommerce_eddy/features/user/cart/cart_controller.dart';
import 'package:ecommerce_eddy/services/auth_service.dart';
import 'package:ecommerce_eddy/services/callback_server.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/auth/login.dart';
import 'package:ecommerce_eddy/shared/providers/theme_notifier.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';
import 'package:ecommerce_eddy/firebase_options.dart';
import 'package:ecommerce_eddy/features/admin/screens/admin_dashboard.dart';
import 'package:ecommerce_eddy/features/user/screens/user_root.dart';
import 'package:ecommerce_eddy/auth/register.dart';
import 'package:ecommerce_eddy/features/user/profile/profile_screen.dart';
import 'package:ecommerce_eddy/auth/auth_wrapper.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:ecommerce_eddy/core/utils/fallback_localizations.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/features/admin/controllers/admin_controller.dart';
import 'package:ecommerce_eddy/features/admin/controllers/category_controller.dart';
import 'package:ecommerce_eddy/features/admin/controllers/product_controller.dart';

// Sample products data - Fashion/Clothing
final List<Map<String, dynamic>> sampleProducts = [
  {
    'id': 'prod_001',
    'name': 'Elegant Summer Dress',
    'description': 'Beautiful floral print dress perfect for summer occasions',
    'price': 89.99,
    'imageUrl': 'https://images.unsplash.com/photo-1572804013309-59a88b7e92f1?w=400',
    'category': 'Dresses',
    'stock': 50,
    'createdAt': Timestamp.now(),
    'isActive': true,
    'tags': ['dress', 'summer', 'floral'],
  },
  {
    'id': 'prod_002',
    'name': 'Classic White Shirt',
    'description': 'Crisp cotton shirt for formal and casual wear',
    'price': 49.99,
    'imageUrl': 'https://images.unsplash.com/photo-1596755094514-f87e34085b2c?w=400',
    'category': 'Shirts',
    'stock': 100,
    'createdAt': Timestamp.now(),
    'isActive': true,
    'tags': ['shirt', 'white', 'cotton'],
  },
  {
    'id': 'prod_003',
    'name': 'Slim Fit Jeans',
    'description': 'Modern slim fit jeans for men',
    'price': 79.99,
    'imageUrl': 'https://images.unsplash.com/photo-1542272454315-4c01d7abdf4a?w=400',
    'category': 'Pants',
    'stock': 75,
    'createdAt': Timestamp.now(),
    'isActive': true,
    'tags': ['jeans', 'pants', 'slim'],
  },
  {
    'id': 'prod_004',
    'name': 'Designer Handbag',
    'description': 'Elegant leather handbag for women',
    'price': 299.99,
    'imageUrl': 'https://images.unsplash.com/photo-1584917865442-de89df76afd3?w=400',
    'category': 'Bags',
    'stock': 30,
    'createdAt': Timestamp.now(),
    'isActive': true,
    'tags': ['bag', 'handbag', 'leather'],
  },
  {
    'id': 'prod_005',
    'name': 'Cozy Hoodie',
    'description': 'Warm and cozy hoodie for cold days',
    'price': 59.99,
    'imageUrl': 'https://images.unsplash.com/photo-1556821840-3a63f95609a7?w=400',
    'category': 'Hoodies',
    'stock': 150,
    'createdAt': Timestamp.now(),
    'isActive': true,
    'tags': ['hoodie', 'warm', 'casual'],
  },
  {
    'id': 'prod_006',
    'name': 'Leather Belt',
    'description': 'Genuine leather belt for men',
    'price': 39.99,
    'imageUrl': 'https://images.unsplash.com/photo-1624222247344-550fb60583dc?w=400',
    'category': 'Accessories',
    'stock': 80,
    'createdAt': Timestamp.now(),
    'isActive': true,
    'tags': ['belt', 'leather', 'accessory'],
  },
  {
    'id': 'prod_007',
    'name': 'Winter Jacket',
    'description': 'Warm winter jacket with hood',
    'price': 149.99,
    'imageUrl': 'https://images.unsplash.com/photo-1544923246-77307dd628b5?w=400',
    'category': 'Jackets',
    'stock': 40,
    'createdAt': Timestamp.now(),
    'isActive': true,
    'tags': ['jacket', 'winter', 'warm'],
  },
  {
    'id': 'prod_008',
    'name': 'Casual Shorts',
    'description': 'Comfortable cotton shorts for summer',
    'price': 34.99,
    'imageUrl': 'https://images.unsplash.com/photo-1591195853828-11db59a44f6b?w=400',
    'category': 'Shorts',
    'stock': 120,
    'createdAt': Timestamp.now(),
    'isActive': true,
    'tags': ['shorts', 'summer', 'casual'],
  },
];

Future<void> seedProductsIfNeeded() async {
  final firestore = FirebaseFirestore.instance;
  final snapshot = await firestore.collection('products').limit(1).get();
  
  if (snapshot.docs.isEmpty) {
    print('No products found. Seeding sample products...');
    for (final product in sampleProducts) {
      await firestore.collection('products').doc(product['id']).set(product);
      print('Added: ${product['name']}');
    }
    print('All sample products added!');
  } else {
    print('Products already exist in database. Updating with new products...');
    // Delete existing products and add new ones
    final allDocs = await firestore.collection('products').get();
    for (final doc in allDocs.docs) {
      await doc.reference.delete();
    }
    print('Old products deleted. Adding new products...');
    for (final product in sampleProducts) {
      await firestore.collection('products').doc(product['id']).set(product);
      print('Added: ${product['name']}');
    }
    print('All sample products updated!');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // Seed products if needed
  await seedProductsIfNeeded();

   
  // Start the callback server
  await CallbackServer.startServer();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ThemeNotifier()),
        ChangeNotifierProvider(create: (context) => LanguageNotifier()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<ThemeNotifier, LanguageNotifier>(
      builder: (context, themeNotifier, languageNotifier, child) {
        // This is the key fix - we need to trigger rebuilds when language changes
        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            primarySwatch: Colors.teal,
            brightness: Brightness.light,
          ),
          darkTheme: ThemeData(
            primarySwatch: Colors.teal,
            brightness: Brightness.dark,
          ),
          themeMode: themeNotifier.isDarkMode
              ? ThemeMode.dark
              : ThemeMode.light,
          home: const AuthWrapper(),
          routes: {
            '/adminDashboard': (context) => const AdminDashboard(),
            '/userRoot': (context) => const UserRootScreen(),
            '/signup': (context) => const RegisterPage(),
            '/profile': (context) => const ProfileScreen(),
            '/login': (context) => const LoginPage(),
          },
          onGenerateRoute: (settings) {
            return MaterialPageRoute(builder: (context) => const AuthWrapper());
          },
          // Key fix: Make sure locale updates when language changes
          locale: _getLocale(languageNotifier.currentLanguage),
          supportedLocales: const [
            Locale('en'), // English
            Locale('es'), // Spanish
            Locale('fr'), // French
            Locale('sw'), // Swahili
          ],
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            FallbackMaterialLocalizationsDelegate(),
            FallbackCupertinoLocalizationsDelegate(),
            FallbackWidgetsLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          localeResolutionCallback: (locale, supportedLocales) {
            // First check if the language from LanguageNotifier is supported
            final currentLanguage = languageNotifier.currentLanguage;
            for (var supportedLocale in supportedLocales) {
              if (supportedLocale.languageCode == currentLanguage) {
                return supportedLocale;
              }
            }
            
            // Then check if the device locale is supported
            for (var supportedLocale in supportedLocales) {
              if (supportedLocale.languageCode == locale?.languageCode) {
                return supportedLocale;
              }
            }
            
            // Default to English
            return supportedLocales.first;
          },
          initialBinding: BindingsBuilder(() {
            Get.lazyPut(() => ProductController());
            Get.lazyPut(() => CategoryController());
            Get.lazyPut(() => AdminController());
            Get.put(AuthService());
            Get.put(ProductController());
            Get.put(CartController());
            Get.put(WishlistController());
            Get.put(OrderController());
          }),
        );
      },
    );
  }

  Locale _getLocale(String languageCode) {
    switch (languageCode) {
      case 'es':
        return const Locale('es');
      case 'fr':
        return const Locale('fr');
      case 'sw':
        return const Locale('sw');
      case 'en':
      default:
        return const Locale('en');
    }
  }
}