import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  static Future<void> programarNotificacionDiaria(String titulo, String cuerpo, String horaStr) async {
    tz.initializeTimeZones();
    
    // Parseamos la hora que guardamos en Firestore (formato "HH:mm")
    final partes = horaStr.split(':');
    final hora = int.parse(partes[0]);
    final minuto = int.parse(partes[1]);

    // 1. Obtenemos la hora real del dispositivo (local)
    final DateTime ahoraReal = DateTime.now();

    // 2. Construimos la fecha deseada para hoy usando la hora local
    var fechaProgramada = tz.TZDateTime(
      tz.local,
      ahoraReal.year,
      ahoraReal.month,
      ahoraReal.day,
      hora,
      minuto,
    );

    // 3. Comparación basada en la hora local real
    if (hora < ahoraReal.hour || (hora == ahoraReal.hour && minuto <= ahoraReal.minute)) {
      fechaProgramada = fechaProgramada.add(const Duration(days: 1));
    }

    print("Hora actual real: $ahoraReal");
    print("Notificación programada para: $fechaProgramada");

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'channel_id_diario',
      'Recordatorios Diarios',
      importance: Importance.max,
      priority: Priority.high,
    );

    // ... (tu código anterior hasta la definición de 'androidDetails')

    // NUEVO: Solicitar permiso antes de programar
    final status = await Permission.notification.request();

    if (status.isGranted) {
      await _notificationsPlugin.zonedSchedule(
        0,
        titulo,
        cuerpo,
        fechaProgramada,
        // AQUÍ ESTÁ LA CORRECCIÓN:
        const NotificationDetails(android: androidDetails), 
        
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      print("Notificación programada con éxito");
    } else {
      print("Permiso de notificación denegado por el usuario");
    }
  }
  // NUEVO MÉTODO: Para apagar la alarma general cuando desactiven el Switch principal
  static Future<void> cancelarAlarmaGeneral() async {
    await _notificationsPlugin.cancel(0);
    print("Alarma general cancelada con éxito");
  }

  // Prueba para ver que funcionen las notificaciones
  /* static Future<void> mostrarPruebaInmediata() async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'channel_id_diario', 
      'Recordatorios Diarios',
      importance: Importance.max, 
      priority: Priority.high,
    );
    await _notificationsPlugin.show(
      0, 
      "Prueba", 
      "Si ves esto, funciona!", 
      const NotificationDetails(android: androidDetails)
    );
  } */
}