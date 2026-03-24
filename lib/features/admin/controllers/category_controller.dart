import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:ecommerce_eddy/core/models/category_model.dart';

class CategoryController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RxList<Category> _categories = <Category>[].obs;
  final RxBool isLoading = true.obs;

  List<Category> get categories => _categories;

  @override
  void onInit() {
    fetchCategories();
    super.onInit();
  }

  void fetchCategories() {
    isLoading(true);
    _firestore
        .collection('categories')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .listen((snapshot) {
      _categories.assignAll(
        snapshot.docs.map((doc) => Category.fromMap(doc.data())).toList(),
      );
      isLoading(false);
    });
  }
}