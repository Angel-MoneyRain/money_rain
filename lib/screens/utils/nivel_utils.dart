import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NivelUtils {
  
  // ==========================================
  // CONFIGURACIÓN DE SORTEOS ESCALONADOS POR NIVEL
  // ==========================================
  static final List<Map<String, dynamic>> listaSorteos = [
    {
      'titulo': '\$1 Dólar PayPal',
      'nivelRequerido': 0,
      'campoBoletos': 'boletos_sorteo_1',
      'campoUltimoIntento': 'ultimoClickSorteo_1',
      'maxBoletosDiarios': 3,
    },
    {
      'titulo': '\$2 Dólares PayPal',
      'nivelRequerido': 3,
      'campoBoletos': 'boletos_sorteo_2',
      'campoUltimoIntento': 'ultimoClickSorteo_2',
      'maxBoletosDiarios': 3,
    },
    {
      'titulo': '\$3 Dólares PayPal',
      'nivelRequerido': 7,
      'campoBoletos': 'boletos_sorteo_3',
      'campoUltimoIntento': 'ultimoClickSorteo_3',
      'maxBoletosDiarios': 3,
    },
    {
      'titulo': '\$5 Dólares PayPal (Gran Meta)',
      'nivelRequerido': 10,
      'campoBoletos': 'boletos_sorteo_4',
      'campoUltimoIntento': 'ultimoClickSorteo_4',
      'maxBoletosDiarios': 3,
    },
  ];

  // ==========================================
  // LÓGICA DE EXPERIENCIA CON FIREBASE
  // ==========================================

  // Intenta otorgar 1 punto de exp y actualizar Firestore
  static Future<bool> intentarOtorgarExpAccion(String claveAccion) async {
    final prefs = await SharedPreferences.getInstance();
    
    final hoy = DateTime.now();
    final fechaHoyStr = "${hoy.year}-${hoy.month.toString().padLeft(2, '0')}-${hoy.day.toString().padLeft(2, '0')}";
    String claveFecha = 'ultima_vez_$claveAccion';
    String? ultimaFecha = prefs.getString(claveFecha);

    if (ultimaFecha == fechaHoyStr) {
      return false; 
    }

    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return false;

    String uid = currentUser.uid;
    DocumentReference userRef = FirebaseFirestore.instance.collection('usuarios').doc(uid);

    try {
      DocumentSnapshot userSnapshot = await userRef.get();
      
      if (userSnapshot.exists) {
        Map<String, dynamic>? data = userSnapshot.data() as Map<String, dynamic>?;
        int expActual = data?['experiencia'] ?? 0;
        int nivelAnterior = data?['nivel'] ?? data?['level'] ?? 0; // Obtenemos el nivel previo
        
        int nuevaExp = expActual + 1;

        Map<String, dynamic> progreso = obtenerProgresoNivel(nuevaExp);
        int nuevoNivel = progreso['nivel'];

        // Actualizamos los datos principales en Firestore
        await userRef.update({
          'experiencia': nuevaExp,
          'nivel': nuevoNivel,
          'level': nuevoNivel, 
        });

        // 🚀 VERIFICAMOS SI SUBIÓ DE NIVEL
        if (nuevoNivel > nivelAnterior) {
          await FirebaseFirestore.instance.collection('notificaciones').add({
            'userId': uid,
            'titulo': '🎉 ¡Felicitaciones!',
            'mensaje': 'Has subido al nivel $nuevoNivel. ¡Sigue así!',
            'tipo': 'subida_nivel',
            'leido': false,
            'fecha': FieldValue.serverTimestamp(),
          });
        }

        await prefs.setString(claveFecha, fechaHoyStr);
        return true;
      }
    } catch (e) {
      print("Error actualizando experiencia en Firebase: $e");
      return false;
    }
    
    return false;
  }

  // ==========================================
  // LÓGICA DE NIVELES
  // ==========================================

  static Map<String, dynamic> obtenerProgresoNivel(int expActual) {
    // Nuevos umbrales exponenciales ajustados
    final List<int> umbrales = [0, 50, 150, 350, 800, 1800, 3500, 7000, 15000, 35000, 70000];
    
    int nivelActual = 0;
    for (int i = umbrales.length - 1; i >= 0; i--) {
      if (expActual >= umbrales[i]) {
        nivelActual = i;
        break;
      }
    }

    if (nivelActual >= 10) {
      return {
        'nivel': 10,
        'expActualNivel': expActual,
        'expNecesariaNivel': 70000,
        'porcentaje': 1.0,
        'esMaximo': true,
      };
    }

    int expBaseNivel = umbrales[nivelActual];
    int expSiguienteNivel = umbrales[nivelActual + 1];
    
    int expGanadaEnNivel = expActual - expBaseNivel;
    int expTotalNecesaria = umbrales[nivelActual + 1] - expBaseNivel;
    
    double porcentaje = expGanadaEnNivel / expTotalNecesaria;

    return {
      'nivel': nivelActual,
      'expActualNivel': expActual,
      'expSiguienteNivel': expSiguienteNivel,
      'porcentaje': porcentaje.clamp(0.0, 1.0),
      'esMaximo': false,
    };
  }
  
  static int obtenerLimiteDiario(int nivel) {
    if (nivel <= 2) {
      return 1;
    } else if (nivel <= 4) {
      return 2;
    } else if (nivel <= 6) {
      return 3;
    } else if (nivel <= 8) {
      return 4;
    } else if (nivel == 9) {
      return 5;
    } else {
      return 999999; 
    }
  }
}