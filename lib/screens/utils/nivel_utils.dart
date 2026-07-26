// lib/utils/nivel_utils.dart
class NivelUtils {
  static Map<String, dynamic> obtenerProgresoNivel(int expActual) {
    // Tabla basada en tus umbrales oficiales
    final List<int> umbrales = [0, 50, 150, 300, 500, 800, 1200, 1700, 2300, 3000, 4000];
    
    int nivelActual = 0;
    for (int i = umbrales.length - 1; i >= 0; i--) {
      if (expActual >= umbrales[i]) {
        nivelActual = i;
        break;
      }
    }

    // Si ya estás en el nivel máximo (Nivel 10)
    if (nivelActual >= 10) {
      return {
        'nivel': 10,
        'expActualNivel': expActual,
        'expNecesariaNivel': 4000,
        'porcentaje': 1.0,
        'esMaximo': true,
      };
    }

    int expBaseNivel = umbrales[nivelActual];
    int expSiguienteNivel = umbrales[nivelActual + 1];
    
    int expGanadaEnNivel = expActual - expBaseNivel;
    int expTotalNecesaria = expSiguienteNivel - expBaseNivel;
    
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
      return 999999; // Nivel 10: Ilimitado
    }
  }
}