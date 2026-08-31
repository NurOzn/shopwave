import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopwave/features/auth/auth_provider.dart';
import 'package:shopwave/features/auth/auth_state.dart';
import 'package:shopwave/features/auth/login_screen.dart';
import 'package:shopwave/features/cart/cart_screen.dart';
import 'package:shopwave/features/home/app_shell.dart';
import 'package:shopwave/features/orders/checkout_screen.dart';
import 'package:shopwave/features/orders/order_history_screen.dart';
import 'package:shopwave/features/orders/order_success_screen.dart';
import 'package:shopwave/features/products/product_detail_screen.dart';
import 'package:shopwave/features/products/products_screen.dart';
import 'package:shopwave/features/profile/profile_screen.dart';

final _publicRoutes = ["/login"];

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = _AuthChangeNotifier(ref);
  return GoRouter(
    initialLocation: "/login",
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final location = state.matchedLocation;
      final isPublicRoute = _publicRoutes.any((r) => location.startsWith(r));

      if (authState is AuthStateAuthenticated || authState is AuthStateGuest) {
        return isPublicRoute ? "/products" : null;
      }

      if (isPublicRoute) return null;
      return "/login";
    },
    routes: [
      GoRoute(path: "/login", builder: (context, state) => const LoginScreen()),

      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: "/products",
            builder: (context, state) => const ProductsScreen(),
            routes: [
              GoRoute(
                path: ":id",
                builder: (context, state) {
                  final productId = state.pathParameters["id"] ?? '';
                  return ProductDetailScreen(productId: productId);
                },
              ),
            ],
          ),
          GoRoute(
            path: "/cart",
            builder: (context, state) => const CartScreen(),
            routes: [
              GoRoute(
                path: "checkout",
                builder: (context, state) => const CheckoutScreen(),
                routes: [
                  GoRoute(
                    path: "success/:id",
                    builder: (context, state) {
                      final orderId = state.pathParameters["id"] ?? '';
                      return OrderSuccessScreen(orderId: orderId);
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: "/orders",
            builder: (context, state) => const OrderHistoryScreen(),
          ),
          GoRoute(
            path: "/profile",
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),

      GoRoute(
        path: "/order-success/:id",
        builder: (context, state) {
          final orderId = state.pathParameters["id"];
          if (orderId == null || orderId.isEmpty) {
            return const ProductsScreen();
          }
          return OrderSuccessScreen(orderId: orderId);
        },
      ),
    ],
  );
});

class _AuthChangeNotifier extends ChangeNotifier {
  _AuthChangeNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      notifyListeners();
    });
  }
}
