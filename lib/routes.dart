import 'package:ds_flutter/screens/store/store_page.dart';
import 'package:flutter/material.dart';

import 'screens/welcome/welcome_page.dart';
import 'screens/auth/login_page.dart';
import 'screens/auth/signup_page.dart';
import 'screens/Home/home_page.dart';
import 'games/forest_screen.dart';
import 'games/beach_game.dart';
import 'games/recycle_game.dart';
import 'games/energy_saver_game.dart';
import 'games/Quiz_game.dart';
import 'games/drone_cleanup.dart';
import 'screens/Home/profile_page.dart';
import 'package:ds_flutter/screens/chat/eco_assistant.dart';

class AppRoutes {
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String forest = '/forest';
  static const String beach = '/beach';
  static const String recycle = '/recycle';
  static const String energy_saver = '/energy_saver';
  static const String quiz = '/quiz';
  static const String drone = '/drone';
  static const String chat = '/chat';
  static const String profile = '/profile';
  static const String store = '/store';




  static final Map<String, WidgetBuilder> routes = {
    welcome: (context) => const WelcomePageFuturistic(),
    login: (context) => const LoginPageFuturistic(),
    signup: (context) => const SignupPageFuturistic(),
    AppRoutes.home: (c) => const HomePageFuturistic(),
    forest: (context) => const ForestScreen(),
    beach : (context) => const BeachGamePage(),
    recycle: (context) => const RecycleGamePage(),
    energy_saver : (context) => const EnergySaverGame(),
    chat : (context) => const EcoAssistantChatbotPage(),
    quiz : (context) => const ClimateQuizGame(),
    drone : (context) => const DroneCleanupPage(),
    profile : (context) => const ProfilePage(),
    store : (context) => const StorePage(),
  };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final name = settings.name;
    if (routes.containsKey(name)) {
      final builder = routes[name]!;
      return MaterialPageRoute(builder: builder, settings: settings);
    }

    return MaterialPageRoute(
      builder: (context) => const WelcomePageFuturistic(),
      settings: settings,
    );
  }
}
