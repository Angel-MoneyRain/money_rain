import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/utils/app_detalle_screen.dart';
import 'package:money_rain/services/notification_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class MisAppsScreen extends StatefulWidget {
  const MisAppsScreen({super.key});

  @override
  State<MisAppsScreen> createState() => _MisAppsScreenState();
}

class _MisAppsScreenState extends State<MisAppsScreen> {
  bool alarmaGeneralActiva = false;
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _pedirPermisoNotificacion();
    _cargarEstadoNotificaciones();
    _verificarYResetearCheckInsUsuario();
    _crearBannerAd();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  // Inicializamos el Banner de Anuncios con el ID de prueba oficial de Google
  void _crearBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', // ID de prueba oficial para Banner en Android
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          setState(() {
            _isBannerAdLoaded = true;
          });
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          ad.dispose();
        },
      ),
    )..load();
  }

  Future<void> _pedirPermisoNotificacion() async {
    final status = await Permission.notification.status;
    if (!status.isGranted) {
      await Permission.notification.request();
    }
  }

  Future<void> _cargarEstadoNotificaciones() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    
    DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('usuarios').doc(userId).get();
    if (userDoc.exists) {
      var data = userDoc.data() as Map<String, dynamic>;
      if (data.containsKey('notificacionesActivadas')) {
        setState(() {
          alarmaGeneralActiva = data['notificacionesActivadas'];
          if (alarmaGeneralActiva) {
            NotificationService.programarNotificacionesDiariasFijas();
          }
        });
      }
    }
  }

  Future<void> _verificarYResetearCheckInsUsuario() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final prefs = await SharedPreferences.getInstance();
    String hoy = DateTime.now().toString().split(' ')[0]; 
    String? ultimaFecha = prefs.getString('fechaUltimoCheck_$userId');

    if (ultimaFecha != hoy) {
      await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
        'checkInsDiarios': {},
      });
      await prefs.setString('fechaUltimoCheck_$userId', hoy);
    }
  }

  Future<void> _lanzarLinkApp(BuildContext context, String? urlString) async {
    if (urlString == null || urlString.isEmpty || urlString == 'https://google.com') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esta aplicación aún no cuenta con un enlace disponible.')),
      );
      return;
    }

    final Uri url = Uri.parse(urlString);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el enlace.')),
        );
      }
    }
  }

  Future<void> _eliminarDeFavoritos(BuildContext context, String appId, String nombreApp) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar de favoritos'),
        content: Text('¿Deseas quitar a "$nombreApp" de tus apps guardadas?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
        'appsFavoritas': FieldValue.arrayRemove([appId]),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"$nombreApp" fue eliminada de tus favoritos.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String userId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text("Mis Apps & Recordatorios")),
      body: Column(
        children: [
          // Tarjeta superior mejorada: más estilizada, con color y tipografía clara
          Container(
            margin: const EdgeInsets.all(12.0),
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            decoration: BoxDecoration(
              color: Colors.deepOrange.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.deepOrange.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications_active_rounded, color: Colors.deepOrange, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Recordatorios Diarios",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.deepOrange),
                      ),
                      SizedBox(height: 2),
                      Text(
                        "Se te avisará a las 9:00 AM y 6:00 PM",
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: alarmaGeneralActiva,
                  activeColor: Colors.deepOrange,
                  onChanged: (bool value) async {
                    setState(() => alarmaGeneralActiva = value);
                    final userId = FirebaseAuth.instance.currentUser!.uid;
                    await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                      'notificacionesActivadas': value,
                    });
                    
                    if (value) {
                      await NotificationService.programarNotificacionesDiariasFijas();
                    } else {
                      await NotificationService.cancelarAlarmasDiarias();
                    }
                  },
                ),
              ],
            ),
          ),
          
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('usuarios').doc(userId).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                var userDoc = snapshot.data!.data() as Map<String, dynamic>? ?? {};
                List<dynamic> appsFavoritas = userDoc['appsFavoritas'] ?? [];
                Map<String, dynamic> checkInsDiarios = userDoc['checkInsDiarios'] ?? {};

                if (appsFavoritas.isEmpty) {
                  return const Center(
                    child: Text(
                      "Aún no has guardado ninguna app en favoritos.",
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  );
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('apps').snapshots(),
                  builder: (context, appSnapshot) {
                    if (!appSnapshot.hasData) return const Center(child: CircularProgressIndicator());

                    var todasLasApps = appSnapshot.data!.docs;

                    return ListView.builder(
                      itemCount: appsFavoritas.length,
                      itemBuilder: (context, index) {
                        String appId = appsFavoritas[index];
                        var appDoc = todasLasApps.cast<QueryDocumentSnapshot?>().firstWhere(
                          (doc) => doc!.id == appId, 
                          orElse: () => null
                        );

                        var appData = (appDoc != null && appDoc.data() != null) 
                            ? (appDoc.data() as Map<dynamic, dynamic>).cast<String, dynamic>() 
                            : <String, dynamic>{};

                        String nombreReal = appData['nombre'] ?? "App no encontrada";
                        String imagenUrl = appData['imagen'] ?? '';
                        String linkApp = appData['link_app'] ?? '';
                        bool checkInHecho = checkInsDiarios[appId] ?? false;

                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              if (appDoc != null) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AppDetalleScreen(appData: appData),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Los detalles de esta app no están disponibles.')),
                                );
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8.0),
                                    child: imagenUrl.isNotEmpty
                                        ? Image.network(
                                            imagenUrl,
                                            width: 50,
                                            height: 50,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) => _errorImagenContainer(),
                                          )
                                        : _errorImagenContainer(),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nombreReal,
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        GestureDetector(
                                          onTap: () => _eliminarDeFavoritos(context, appId, nombreReal),
                                          child: const Text(
                                            "Quitar de favoritas",
                                            style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.w500),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.rocket_launch_rounded, color: Colors.deepOrange, size: 24),
                                    tooltip: 'Ir a la App',
                                    onPressed: () => _lanzarLinkApp(context, linkApp),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.check_circle,
                                      color: checkInHecho ? Colors.green : Colors.grey,
                                      size: 28,
                                    ),
                                    tooltip: 'Marcar check-in',
                                    onPressed: () async {
                                      await FirebaseFirestore.instance
                                          .collection('usuarios')
                                          .doc(userId)
                                          .update({
                                            'checkInsDiarios.$appId': !checkInHecho,
                                          });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      // Banner de anuncios inferior protegido para que no lo tapen los botones del celular
      bottomNavigationBar: _isBannerAdLoaded && _bannerAd != null
          ? SafeArea(
              child: Container(
                alignment: Alignment.center,
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _errorImagenContainer() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: const Icon(Icons.phone_android, color: Colors.grey),
    );
  }
}