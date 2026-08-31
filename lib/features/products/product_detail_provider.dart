import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shopwave/core/constants.dart';
import 'package:shopwave/core/dio_client.dart';
import 'package:shopwave/models/product.dart';

final productDetailProvider = FutureProvider.autoDispose.family<Product, String>(
  (ref, id) async {
    final client = ref.watch(supabaseClientProvider);
    final data = await client
        .from(AppConstants.productsTable)
        .select()
        .eq('id', id)
        .single();
    return Product.fromJson(data);
  },
);