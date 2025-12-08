import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'routes.dart';
import 'data/services/auth_service.dart';
import 'screens/welcome/welcome_page.dart';
import 'screens/Home/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthService(),
      child: Consumer<AuthService>(
        builder: (context, auth, _) {
          return MaterialApp(
            title: 'أرضي',
            debugShowCheckedModeBanner: false,
            theme: ThemeData.dark().copyWith(
              scaffoldBackgroundColor: const Color(0xFF061021),
              useMaterial3: true,
            ),

            routes: AppRoutes.routes,
            onGenerateRoute: AppRoutes.onGenerateRoute,

            // FIXED — no more conflict with "/"
            home: _selectStartScreen(auth),
          );
        },
      ),
    );
  }

  Widget _selectStartScreen(AuthService auth) {
    if (auth.isInitializing) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (auth.isAuthenticated) {
      return const HomePageFuturistic();
    } else {
      return const WelcomePageFuturistic();
    }
  }
}
