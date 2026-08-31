import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shopwave/core/constants.dart';
import 'package:shopwave/core/dio_client.dart';
import 'package:shopwave/features/auth/auth_provider.dart';
import 'package:shopwave/features/auth/auth_state.dart';
import 'package:shopwave/features/cart/cart_provider.dart';
import 'package:shopwave/features/orders/order_summary_provider.dart';
import 'package:shopwave/models/order.dart';

class OrderNotifier extends AsyncNotifier<List<Order>> {
  @override
  Future<List<Order>> build() async {
    final authState = ref.watch(authProvider);
    final client = ref.watch(supabaseClientProvider);

    // Fetch orders only if authenticated
    if (authState is! AuthStateAuthenticated) return [];

    final userId = authState.user.id;

    final data = await client
        .from(AppConstants.ordersTable)
        .select('*, order_items(*)')
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return (data as List<dynamic>)
        .map((json) => Order.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<Order> placeOrder(OrderSummary summary) async {
    final previousOrders = state.asData?.value ?? [];
    state = const AsyncLoading();

    final client = ref.read(supabaseClientProvider);
    final authState = ref.read(authProvider);

    if (authState is! AuthStateAuthenticated) {
      state = AsyncError('Not authenticated', StackTrace.current);
      throw Exception('Not authenticated');
    }

    late Order newOrder;

    state = await AsyncValue.guard(() async {
      // Single atomic transaction via Supabase RPC (place_order)
      final itemsPayload = summary.items
          .map((item) => {
                'product_id': item.product.id,
                'quantity': item.quantity,
              })
          .toList();

      final orderId = await client.rpc<String>('place_order', params: {
        'p_items': itemsPayload,
      });

      // Fetch full created order including order_items
      final fullOrderData = await client
          .from(AppConstants.ordersTable)
          .select('*, order_items(*)')
          .eq('id', orderId)
          .single();

      newOrder = Order.fromJson(fullOrderData);
      ref.invalidate(cartProvider);
      return [newOrder, ...previousOrders];
    });

    if (state.hasError) throw state.error!;
    return newOrder;
  }

  Future<void> cancelOrder(String orderId) async {
    final previousOrders = state.asData?.value ?? [];
    final client = ref.read(supabaseClientProvider);
    final authState = ref.read(authProvider);

    if (authState is! AuthStateAuthenticated) {
      throw Exception('Not authenticated');
    }

    state = await AsyncValue.guard(() async {
      await client
          .from(AppConstants.ordersTable)
          .update({'status': 'cancelled'})
          .eq('id', orderId)
          .eq('user_id', authState.user.id);

      return previousOrders.map((order) {
        if (order.id == orderId) {
          return Order(
            id: order.id,
            status: OrderStatus.cancelled,
            items: order.items,
            total: order.total,
            createdAt: order.createdAt,
          );
        }
        return order;
      }).toList();
    });

    if (state.hasError) throw state.error!;
  }

  Future<void> deleteOrder(String orderId) async {
    final previousOrders = state.asData?.value ?? [];
    final client = ref.read(supabaseClientProvider);
    final authState = ref.read(authProvider);

    if (authState is! AuthStateAuthenticated) {
      throw Exception('Not authenticated');
    }

    state = await AsyncValue.guard(() async {
      await client
          .from(AppConstants.ordersTable)
          .delete()
          .eq('id', orderId)
          .eq('user_id', authState.user.id);

      return previousOrders.where((o) => o.id != orderId).toList();
    });

    if (state.hasError) throw state.error!;
  }
}

final orderProvider = AsyncNotifierProvider<OrderNotifier, List<Order>>(
  OrderNotifier.new,
);