import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shopwave/core/constants.dart';
import 'package:shopwave/core/dio_client.dart';
import 'package:shopwave/models/product.dart';

class ProductsNotifier extends AsyncNotifier<List<Product>> {
  @override
  FutureOr<List<Product>> build() async {
    final client = ref.watch(supabaseClientProvider);

    final data = await client
        .from(AppConstants.productsTable)
        .select()
        .order('created_at', ascending: true);

    return (data as List<dynamic>)
        .map((json) => Product.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

final productsProvider = AsyncNotifierProvider<ProductsNotifier, List<Product>>(
  ProductsNotifier.new,
);