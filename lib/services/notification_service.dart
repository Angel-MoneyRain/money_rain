import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  static Future<void> init({void Function(NotificationResponse)? onNotificationTap}) async {
    tz.initializeTimeZones();
    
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
  }

  // Método para programar las dos notificaciones fijas del día (09:00 AM y 06:00 PM)
  static Future<void> programarNotificacionesDiariasFijas() async {
    await init();
    
    // 1. Pedir permiso de notificación normal
    final status = await Permission.notification.request();
    if (!status.isGranted) {
      print("Error: Permiso de notificación denegado por el usuario.");
      return;
    }

    // 2. 👈 VERIFICAR PERMISO DE ALARMAS EXACTAS (Obligatorio en Android 13/14+)
    final exactAlarmStatus = await Permission.scheduleExactAlarm.status;
    if (!exactAlarmStatus.isGranted) {
      // Si no está concedido, lo solicitamos al usuario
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