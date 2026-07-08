import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> guardarAppEnMisApps(String nombreApp) async {
  // 1. Obtenemos el ID del usuario que ha iniciado sesión
  String? userId = FirebaseAuth.instance.currentUser?.uid;

  if (userId != null) {
    // 2. Referencia a la subcolección 'mis_apps' del usuario actual
    CollectionReference misAppsRef = FirebaseFirestore.instance
        .collection('usuarios')
        .doc(userId)
        .collection('mis_apps');

    // 3. Guardamos el documento con la estructura que definimos
    await misAppsRef.add({
      'nombreApp': nombreApp,
      'notificarDiario': false, // Siempre empieza en falso
      'fechaGuardada': FieldValue.serverTimestamp(), // ¡Aquí usamos el servidor!
    });
    
    print("App guardada exitosamente");
  }
}