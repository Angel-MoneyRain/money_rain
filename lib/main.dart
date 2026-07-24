import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/home_screen.dart'; // Asegúrate de que este sea el nombre correcto de tu archivo
import 'package:money_rain/screens/login_screen.dart'; // O simplemente 'screens/login_screen.dart'
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation(tz.local.name));
  
  try {
    await Firebase.initializeApp();
    print("--- FIREBASE CONECTADO ---");
    await MobileAds.instance.initialize();
    print("--- FIREBASE Y ADS INICIALIZADOS ---");
  } catch (e) {
    print("Error al inicializar Firebase: $e");
  }

    const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // 1. Define el canal
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'channel_id_diario', // Este ID debe ser idéntico al de notification_service.dart
      'Recordatorios Diarios',
      importance: Importance.max,
    );

    // 2. Registra el canal en el plugin (necesario para Android 8+)
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

  runApp(const MoneyRainApp());
}

class MoneyRainApp extends StatelessWidget {
  const MoneyRainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MoneyRain',
      home: const AuthGate(), // Aquí debe ir el nombre de la clase de tu pantalla principal
    );
  }
}
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Si el usuario ya está autenticado, enviamos al HomeScreen
        if (snapshot.hasData) {
          return const HomeScreen();
        }
        // Si no, enviamos al LoginScreen
        return const LoginScreen();
      },
    );
  }
}

