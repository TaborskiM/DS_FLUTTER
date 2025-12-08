import 'package:flutter/material.dart';

import 'screens/welcome/welcome_page.dart';
import 'screens/auth/login_page.dart';
import 'screens/auth/signup_page.dart';
import 'screens/Home/home_page.dart';
import 'games/forest_screen.dart';
import 'games/beach_game.dart';
import 'games/recycle_game.dart';
import 'games/energy_saver_game.dart';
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
  static const String city = '/city';
  static const String chat = '/chat';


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
