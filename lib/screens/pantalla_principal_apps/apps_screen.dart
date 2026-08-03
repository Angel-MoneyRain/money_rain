import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/comunidad/mis_apps_screen.dart';
import 'package:money_rain/screens/pantalla_principal_apps/allapps_screen.dart';
import 'package:money_rain/screens/pantalla_principal_apps/categories_screen.dart';
import 'package:money_rain/screens/pantalla_principal_apps/filters_screen.dart';
import 'package:money_rain/screens/pantalla_principal_apps/withdrawal_screen.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';

class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  final List<Map<String, dynamic>> opciones = [
    {
      'title': 'Todas las aplicaciones', 
      'icon': Icons.apps_rounded, 
      'color': Colors.blueAccent
    },
    {
      'title': 'Categorías', 
      'icon': Icons.category_rounded, 
      'color': Colors.pinkAccent
    },
    {
      'title': 'Métodos de retiro de Apps', 
      'icon': Icons.account_balance_wallet_rounded, 
      'color': Colors.green
    },
    {
      'title': 'Filtros', 
      'icon': Icons.tune_rounded, 
      'color': Colors.amber.shade800
    },
  ];

  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _cargarAnuncioPremio();
  }

  void _cargarAnuncioPremio() {
    const String adUnitIdPrueba = 'ca-app-pub-3940256099942544/5224354917';

    RewardedAd.load(
      adUnitId: adUnitIdPrueba,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          setState(() {
            _rewardedAd = ad;
            _isAdLoaded = true;
          });
          _configurarCallbacksAd();
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('El anuncio premiado falló al cargar: $error');
          setState(() {
            _isAdLoaded = false;
          });
        },
      ),
    );
  }

  void _configurarCallbacksAd() {
    _rewardedAd?.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (RewardedAd ad) {
        ad.dispose();
        _cargarAnuncioPremio();
      },
      onAdFailedToShowFullScreenContent: (RewardedAd ad, AdError error) {
        ad.dispose();
        _cargarAnuncioPremio();
      },
    );
  }

  Future<void> _verAnuncioYReclamar() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final userRef = FirebaseFirestore.instance.collection('usuarios').doc(currentUser.uid);

    try {
      final docSnapshot = await userRef.get();
      if (!docSnapshot.exists) return;

      final data = docSnapshot.data() as Map<String, dynamic>;
      final Timestamp? ultimoCheckIn = data['ultimoCheckInAnuncio'];

      if (ultimoCheckIn != null) {
        DateTime ultimaFecha = ultimoCheckIn.toDate();
        DateTime ahora = DateTime.now();

        if (ultimaFecha.year == ahora.year &&
            ultimaFecha.month == ahora.month &&
            ultimaFecha.day == ahora.day) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ya reclamaste tu recompensa de hoy. ¡Vuelve mañana! ⏳'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }

      if (_isAdLoaded && _rewardedAd != null) {
        _rewardedAd!.show(
          onUserEarnedReward: (AdWithoutView ad, RewardItem reward) async {
            const int expGanada = 20;
            DateTime ahora = DateTime.now();

            int nuevoNivelCalculado = 0;
            int nivelAnteriorDetectado = 0;
            bool subioDeNivel = false;

            await FirebaseFirestore.instance.runTransaction((transaction) async {
              final snapshot = await transaction.get(userRef);
              if (!snapshot.exists) return;

              int expActual = snapshot.data()?['experiencia'] ?? 0;
              nivelAnteriorDetectado = snapshot.data()?['nivel'] ?? snapshot.data()?['level'] ?? 0;
              
              int nuevaExp = expActual + expGanada;
              
              int rachaActual = snapshot.data()?['rachaCheckIn'] ?? 0;
              Timestamp? ultimoCheckInTimestamp = snapshot.data()?['ultimoCheckInAnuncio'];

              int nuevaRacha = 1;

              if (ultimoCheckInTimestamp != null) {
                DateTime ultimaFecha = ultimoCheckInTimestamp.toDate();
                
                DateTime fechaUltimaSinHora = DateTime(ultimaFecha.year, ultimaFecha.month, ultimaFecha.day);
                DateTime fechaHoySinHora = DateTime(ahora.year, ahora.month, ahora.day);

                int diferenciaDias = fechaHoySinHora.difference(fechaUltimaSinHora).inDays;

                if (diferenciaDias == 1) {
                  nuevaRacha = rachaActual + 1;
                } else if (diferenciaDias == 0) {
                  nuevaRacha = rachaActual == 0 ? 1 : rachaActual;
                } else {
                  nuevaRacha = 1;
                }
              }

              var progreso = NivelUtils.obtenerProgresoNivel(nuevaExp);
              nuevoNivelCalculado = progreso['nivel'];

              transaction.update(userRef, {
                'experiencia': nuevaExp,
                'level': nuevoNivelCalculado,
                'nivel': nuevoNivelCalculado,
                'rachaCheckIn': nuevaRacha,
                'ultimoCheckInAnuncio': FieldValue.serverTimestamp(),
                'anunciosVistosTotal': FieldValue.increment(1), // 👈 Se incluye dentro de la transacción
              });

              if (nuevoNivelCalculado > nivelAnteriorDetectado) {
                subioDeNivel = true;
              }
            });

            // Si subió de nivel, enviamos la notificación fuera de la transacción para mayor seguridad
            if (subioDeNivel) {
              await FirebaseFirestore.instance.collection('notificaciones').add({
                'userId': currentUser.uid,
                'titulo': '🎉 ¡Felicitaciones!',
                'mensaje': 'Has subido al nivel $nuevoNivelCalculado gracias a tu actividad diaria. ¡Sigue así!',
                'tipo': 'subida_nivel',
                'leido': false,
                'fecha': FieldValue.serverTimestamp(),
              });
            }

            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('¡Anuncio completado! Racha actualizada y +20 de EXP ⭐'),
                backgroundColor: Colors.green,
              ),
            );
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('El anuncio se está cargando, intenta de nuevo en unos segundos.'),
            backgroundColor: Colors.red,
          ),
        );
        _cargarAnuncioPremio();
      }
    } catch (e) {
      debugPrint("Error al validar el check-in diario: $e");
    }
  }

  @override
  void dispose() {
    _rewardedAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Center(
            child: Text(
              'Encuentra apps para Ganar dinero',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 128, 13, 148),
              ),
            ),
          ),
        ),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: opciones.length,
            itemBuilder: (context, index) {
              final opcion = opciones[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  // Icono con su propio contenedor circular y color distintivo
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (opcion['color'] as Color).withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      opcion['icon'], 
                      color: opcion['color'],
                      size: 24,
                    ),
                  ),
                  title: Text(
                    opcion['title'],
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800, // Letras con un tono más nítido
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: () {
                    String opcionSeleccionada = opcion['title'];

                    if (opcionSeleccionada == 'Todas las aplicaciones') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const AllAppsScreen()),
                      );
                    } else if (opcionSeleccionada == 'Categorías') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CategoriesScreen()), 
                      );
                    } else if (opcionSeleccionada == 'Métodos de retiro de Apps') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const WithdrawalScreen()), 
                      );
                    } else if (opcionSeleccionada == 'Filtros') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const FiltersScreen()), 
                      );
                    }
                  },
                ),
              );
            },
          ),
        ),

        // Contenedor compacto para el botón circular y el gif a un costado
        SizedBox(
          height: 100,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 1. El Gif queda a la izquierda
                Expanded(
                  child: Center(
                    child: Image.asset(
                      'assets/games/dinorain/dinoraininicio.gif',
                      height: 90,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const SizedBox.shrink(); 
                      },
                    ),
                  ),
                ),

                const SizedBox(width: 20),

                // 2. Botón circular con icono de celular a la derecha
                Transform.translate(
                  offset: const Offset(-18, 0), // 👈 Modifica el primer número si quieres moverlo a la izq (-) o der (+)
                  child: Tooltip(
                    message: 'Mis Apps Favoritas',
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const MisAppsScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(35),
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.deepOrange.withOpacity(0.12),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.deepOrange, width: 2),
                        ),
                        child: const Icon(
                          Icons.smartphone_rounded, // 👈 Icono de celular cambiado
                          color: Colors.deepOrange,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Botón de Check-in Diario con validación automática de racha
        StreamBuilder<DocumentSnapshot>(
          stream: FirebaseAuth.instance.currentUser != null
              ? FirebaseFirestore.instance.collection('usuarios').doc(FirebaseAuth.instance.currentUser!.uid).snapshots()
              : const Stream.empty(),
          builder: (context, snapshot) {
            int racha = 0;
            if (snapshot.hasData && snapshot.data!.exists) {
              var data = snapshot.data!.data() as Map<String, dynamic>?;
              if (data != null) {
                racha = data['rachaCheckIn'] ?? 0;
                
                // 👇 LLAMADA DE LA FUNCIÓN AQUÍ: Comprueba y limpia la racha si ya expiró el tiempo
                final userId = FirebaseAuth.instance.currentUser?.uid;
                if (userId != null) {
                  verificarYActualizarRachaSiExpiro(userId, data);
                }
              }
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              child: ElevatedButton(
                onPressed: _verAnuncioYReclamar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromRGBO(249, 225, 153, 1),
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 3,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_circle_fill,
                      color: Colors.orange.shade800,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Check-in Diario (+20 XP)',
                      style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade800,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.local_fire_department, color: Colors.amber, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            '$racha',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

// 📌 FUNCIÓN AUXILIAR DE VALIDACIÓN (Colócala al final del archivo, fuera de cualquier clase)
Future<void> verificarYActualizarRachaSiExpiro(String userId, Map<String, dynamic> userDoc) async {
  Timestamp? ultimoCheckInTimestamp = userDoc['ultimoCheckInAnuncio'];
  int rachaActual = userDoc['rachaCheckIn'] ?? 0;

  if (ultimoCheckInTimestamp == null || rachaActual == 0) return;

  DateTime ultimaFecha = ultimoCheckInTimestamp.toDate();
  DateTime ahora = DateTime.now();

  DateTime fechaUltimaSinHora = DateTime(ultimaFecha.year, ultimaFecha.month, ultimaFecha.day);
  DateTime fechaHoySinHora = DateTime(ahora.year, ahora.month, ahora.day);

  int diferenciaDias = fechaHoySinHora.difference(fechaUltimaSinHora).inDays;

  if (diferenciaDias > 1) {
    await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
      'rachaCheckIn': 0,
    });
  }
}