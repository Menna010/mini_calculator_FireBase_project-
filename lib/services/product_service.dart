import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/product.dart';

class ProductService {
  static const String databaseUrl =
      'https://mini-product-catalog-default-rtdb.firebaseio.com/';

  final DatabaseReference _productsRef = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: databaseUrl,
  ).ref('products');

  Future<String> addProduct({
    required String name,
    required double price,
    required String imageUrl,
  }) async {
    final newProductRef = _productsRef.push();

    await newProductRef.set({
      'name': name,
      'price': price,
      'imageUrl': imageUrl,
    });

    return newProductRef.key!;
  }

  Stream<List<Product>> getProducts() {
    return _productsRef.onValue.map((event) {
      final products = <Product>[];

      for (final child in event.snapshot.children) {
        final data = child.value;

        if (data is Map && child.key != null) {
          products.add(Product.fromMap(child.key!, data));
        }
      }

      return products;
    });
  }

  Future<void> deleteProduct(String productId) async {
    await _productsRef.child(productId).remove();
  }
}
