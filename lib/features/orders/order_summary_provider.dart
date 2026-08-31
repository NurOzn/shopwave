import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shopwave/features/auth/auth_provider.dart';
import 'package:shopwave/features/auth/auth_state.dart';
import 'package:shopwave/features/cart/cart_provider.dart';
import 'package:shopwave/models/cart_item.dart';

class OrderSummary {
  final String userName;
  final String userEmail;
  final double total;
  final List<CartItem> items;
  final int itemCount;

  const OrderSummary({
    required this.userEmail,
    required this.userName,
    required this.items,
    required this.total,
    required this.itemCount,
  });

  bool get isReady => items.isNotEmpty;

  @override
  String toString() =>
      "OrderSummary(userName: $userName, items: ${items.length} ,total: $total)";
}

final orderSummaryProvider = Provider<OrderSummary>((ref) {
  final cartItems = ref.watch(cartProvider);

  final authState = ref.watch(authProvider);


   final user = authState is AuthStateAuthenticated ? authState.user : null;

  return OrderSummary(userEmail: user?.email ?? " ", userName: user?.name ?? "Guest", items: cartItems, total: cartItems.fold(0, (sum, item)=> sum+ item.subTotal), itemCount:cartItems.fold(0, (count, item)=> count+ item.quantity) );

});

final isCheckoutReadyProvider = Provider<bool>((ref) {
  final authState = ref.watch(authProvider);
  final cartCount = ref.watch(cartCountProvider);

  return authState is AuthStateAuthenticated && cartCount > 0;
});