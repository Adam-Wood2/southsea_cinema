import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/firebase_options.dart';
import 'package:southsea_cinema/models/user_settings.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';
import 'package:southsea_cinema/views/auth_view.dart';
import 'package:southsea_cinema/views/basket_view.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/views/settings_view.dart';

bool isSupportPlatform() {
  if (kIsWeb) {
    return true;
  } else if (defaultTargetPlatform == TargetPlatform.android) {
    return true;
  }
  return false;
}

Future<void> main() async {
  if (isSupportPlatform()) {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(const SouthseaCinemaApp());
  } else {
    runApp(const UnsupportedPlatformApp());
  }
}

class UnsupportedPlatformApp extends StatelessWidget {
  const UnsupportedPlatformApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
            body: Center(
          child: Padding(
            padding: EdgeInsets.all(25.0),
            child: Text(
                "This app saves orders with SQLite and only runs on Android devices or emulators"),
          ),
        )));
  }
}

class SouthseaCinemaApp extends StatefulWidget {
  const SouthseaCinemaApp({super.key});

  @override
  State<SouthseaCinemaApp> createState() => _SouthseaCinemaAppState();
}


class _SouthseaCinemaAppState extends State<SouthseaCinemaApp> {
  ThemeMode _themeMode = ThemeMode.dark;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    final User? currentUser = AuthRepository.instance.getCurrentUser();
    if (currentUser != null) {
      _loadCloudThemeMode(currentUser.uid);
    }
    final Stream<User?> authStream = AuthRepository.instance.watchAuthState();
    _authSubscription = authStream.listen((User? user) {
      if (user != null) {
        _loadCloudThemeMode(user.uid);
      } else {
        if (!mounted) {
          return;
        }
        setState(() {
          _themeMode = ThemeMode.dark;
        });
      }
    });
  }

  @override
  void dispose() {
    final StreamSubscription<User?>? subscription = _authSubscription;
    if (subscription != null) {
      subscription.cancel();
    }
    super.dispose();
  }

  Future<void> _loadCloudThemeMode(String userID) async {
    final UserSettings? cloudSettings =
        await SettingsRepository.instance.loadSettings(userID);
    if (!mounted || AuthRepository.instance.getCurrentUser()?.uid != userID) {
      return;
    }
    bool nextUseDarkMode = true;
    if (cloudSettings != null) {
      nextUseDarkMode = cloudSettings.isDarkMode;
    }
    setState(() {
      _themeMode = nextUseDarkMode ? ThemeMode.dark : ThemeMode.light;
    });
  }

  void _updateThemeMode(ThemeMode themeMode) {
    setState(() {
      _themeMode = themeMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: cinemaLightBackground,
        textTheme: ThemeData.light().textTheme.apply(
              bodyColor: cinemaFontBlack,
              displayColor: cinemaFontBlack,
            ),
        appBarTheme: const AppBarTheme(
          backgroundColor: cinemaLightBackground,
          iconTheme: IconThemeData(color: cinemaBrand),
          titleTextStyle: TextStyle(
            color: cinemaFontBlack,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          elevation: 0,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: cinemaBrand,
          brightness: Brightness.light,
          primary: cinemaBrand,
          surface: cinemaLightBackground,
        ),
      ),
      darkTheme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: cinemaBackground,
        textTheme: ThemeData.dark().textTheme.apply(
              bodyColor: cinemaFontWhite,
              displayColor: cinemaFontWhite,
            ),
        appBarTheme: const AppBarTheme(
          backgroundColor: cinemaSurface,
          iconTheme: IconThemeData(color: cinemaBrand),
          titleTextStyle: cinemaHeaderStyle,
          elevation: 0,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: cinemaBrand,
          brightness: Brightness.dark,
          primary: cinemaBrand,
          surface: cinemaSurface,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeView(),
        '/basket': (context) => const BasketView(),
        '/settings': (context) =>
            SettingsView(onThemeModeSaved: _updateThemeMode),
        '/auth': (context) => const AuthView()
      },
    );
  }
}
