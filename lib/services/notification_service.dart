import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

// Función global requerida por Firebase Messaging para procesar notificaciones en segundo plano/app cerrada
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print("Notificación recibida en segundo plano: ${message.messageId}");
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  static Future<void> init({void Function(NotificationResponse)? onNotificationTap}) async {

    String? token = await FirebaseMessaging.instance.getToken();
      print("TOKEN DE PRUEBA FCM: $token");
          tz.initializeTimeZones();
    
    // Configurar la zona horaria local del dispositivo
    try {
      // Asignamos la zona local predeterminada directamente
      tz.setLocalLocation(tz.getLocation('America/Mexico_City')); 
    } catch (e) {
      print("No se pudo configurar la zona horaria: $e");
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (onNotificationTap != null) {
          onNotificationTap(response);
        }
      },
    );

    // --- CONFIGURACIÓN DE FIREBASE MESSAGING (PUSH) ---
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Solicitar permisos de Firebase Messaging
    NotificationSettings settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('Permiso de notificaciones Push concedido por el usuario.');
    }

    // Escuchar notificaciones Push mientras la app está abierta en primer plano
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        mostrarNotificacionInstantanea(
          id: notification.hashCode,
          titulo: notification.title ?? '',
          cuerpo: notification.body ?? '',
          payload: message.data['screen'] ?? '',
        );
      }
    });

    // Suscribir a todos los usuarios al tema general "todos" para sorteos y avisos
    await FirebaseMessaging.instance.subscribeToTopic("todos");
  }

  // Método para mostrar una notificación nativa en la barra superior al instante
  static Future<void> mostrarNotificacionInstantanea({
    required int id,
    required String titulo,
    required String cuerpo,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'channel_id_diario',
      'Recordatorios y Avisos',
      channelDescription: 'Canal para avisos y sorteos de MoneyRain',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    await _notificationsPlugin.show(
      id,
      titulo,
      cuerpo,
      const NotificationDetails(android: androidDetails),
      payload: payload,
    );
  }

  // Método para programar las dos notificaciones fijas del día (09:00 AM y 06:00 PM)
  static Future<void> programarNotificacionesDiariasFijas() async {
    final status = await Permission.notification.request();
    if (!status.isGranted) {
      print("Error: Permiso de notificación denegado por el usuario.");
      return;
    }

    final exactAlarmStatus = await Permission.scheduleExactAlarm.status;
    if (!exactAlarmStatus.isGranted) {
      await Permission.scheduleExactAlarm.request();
    }

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'channel_id_diario',
      'Recordatorios Diarios',
      channelDescription: 'Canal para recordatorios diarios de tus apps',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    final tz.TZDateTime ahoraZoned = tz.TZDateTime.now(tz.local);

    // --- Notificación 1: Mañana (09:00 AM) ---
    var manana = tz.TZDateTime(tz.local, ahoraZoned.year, ahoraZoned.month, ahoraZoned.day, 9, 0);
    if (manana.isBefore(ahoraZoned)) {
      manana = manana.add(const Duration(days: 1));
    }

    await _notificationsPlugin.zonedSchedule(
      0,
      "¡Hora de revisar tus apps!",
      "No olvides hacer tus check-ins de hoy en MoneyRain.",
      manana,
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'ir_a_mis_apps',
    );

    // --- Notificación 2: Tarde (06:00 PM / 18:00) ---
    var tarde = tz.TZDateTime(tz.local, ahoraZoned.year, ahoraZoned.month, ahoraZoned.day, 18, 0);
    if (tarde.isBefore(ahoraZoned)) {
      tarde = tarde.add(const Duration(days: 1));
    }

    await _notificationsPlugin.zonedSchedule(
      1,
      "Recordatorio vespertino",
      "Revisa si te falta alguna recompensa por reclamar.",
      tarde,
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'ir_a_mis_apps',
    );

    print("¡Notificaciones fijas diarias programadas con éxito!");
  }

  // Método para cancelar ambas alarmas diarias
  static Future<void> cancelarAlarmasDiarias() async {
    await _notificationsPlugin.cancel(0);
    await _notificationsPlugin.cancel(1);
    print("Alarmas diarias canceladas con éxito.");
  }
}