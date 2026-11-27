import 'package:clean_app/dependency_injection.dart';
import 'package:clean_app/features/app_providers.dart';
import 'package:clean_app/features/auth/view/login_page.dart';
import 'package:clean_app/features/products/view/products_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();
  runApp(const ProviderScope(child: MainApp()));
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF4F46E5),
      ),
      home: const _AppGate(),
    );
  }
}

class _AppGate extends ConsumerWidget {
  const _AppGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    return auth.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => LoginPage(error: error.toString()),
      data: (loggedIn) => loggedIn
          ? ProductsPage(onLogout: () => ref.read(authProvider.notifier).logout())
          : const LoginPage(),
    );
  }
}
