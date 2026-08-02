import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/inicio/home_screen.dart'; 
import 'package:money_rain/screens/inicio/login_screen.dart'; 
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:money_rain/services/notification_service.dart';
import 'package:money_rain/screens/comunidad/mis_apps_screen.dart'; // 👈 Asegúrate de importar tu pantalla

// 1. Creamos una llave global para controlar la navegación sin requerir el 'context' directamente
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp();
    print("--- FIREBASE CONECTADO ---");
    await MobileAds.instance.initialize();
    print("--- FIREBASE Y ADS INICIALIZADOS ---");
  } catch (e) {
    print("Error al inicializar Firebase: $e");
  }

  // 2. Inicializamos el servicio pasándole la función que detectará cuando toquen la notificación
  await NotificationService.init(onNotificationTap: (NotificationResponse response) {
    if (response.payload == 'ir_a_mis_apps') {
      // Navegamos directamente a la pantalla de Mis Apps
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (context) => const MisAppsScreen()),
      );
    }
  });

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'channel_id_diario', 
    'Recordatorios Diarios',
    description: 'Canal para recordatorios diarios de tus apps',
    importance: Importance.max,
  );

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
      navigatorKey: navigatorKey, // 👈 3. Asignamos la llave global aquí
      home: const AuthGate(), 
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
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return const HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}