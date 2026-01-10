import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'routes.dart';
import 'data/services/auth_service.dart';
import 'screens/welcome/welcome_page.dart';
import 'screens/Home/home_page.dart';
import 'data/services/gamification_service.dart';
import 'constants/points.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /// Load XP & badges before the app starts
  await GamificationService.instance.loadFromStorage();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => PointsService.instance),
        ChangeNotifierProvider(create: (_) => GamificationService.instance),
      ],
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
