import 'package:flutter/material.dart';
import 'routes.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'أرضي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF061021),
        useMaterial3: true,
      ),

      initialRoute: AppRoutes.welcome,
      routes: AppRoutes.routes,

      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
