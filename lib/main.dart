
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shopwave/core/app_error.dart';
import 'package:shopwave/router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'features/orders/order_provider.dart';
import 'features/products/products_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: ".env");

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY']!,
  );

  runApp(const ProviderScope(child: ShopWaveApp()));
}

class ShopWaveApp extends ConsumerWidget {
  const ShopWaveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    _listenForErrors(ref, context);

    return MaterialApp.router(
      title: 'ShopWave',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF00875A),
        useMaterial3: true,
        brightness: Brightness.light,
        textTheme: GoogleFonts.interTextTheme(),
        cardTheme: const CardThemeData(
          elevation: 2,
          margin: EdgeInsets.zero,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      ),
    );
  }

  void _listenForErrors(WidgetRef ref, BuildContext context) {
    ref.listen<AsyncValue<List<dynamic>>>(
      productsProvider,
      (previous, next) => _onError(previous, next, context),
    );

    ref.listen<AsyncValue<List<dynamic>>>(
      orderProvider,
      (previous, next) => _onError(previous, next, context),
    );
  }

  void _onError(
    AsyncValue<dynamic>? previous,
    AsyncValue<dynamic> next,
    BuildContext context,
  ) {
    if (previous?.hasError != true && next.hasError) {
      final error = next.error;
      final message = error is AppError
          ? error.userMessage
          : 'Something went wrong. Please try again.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFFc03838),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Dismiss',
            textColor: Colors.white,
            onPressed: () =>
                ScaffoldMessenger.of(context).hideCurrentSnackBar(),
          ),
        ),
      );
    }
  }
}
