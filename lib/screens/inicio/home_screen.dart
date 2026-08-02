import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/info/sobre_la_app_screen.dart';
import 'package:money_rain/screens/info/nivel_info_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:money_rain/screens/pantalla_principal_apps/apps_screen.dart';
import 'package:money_rain/screens/entretenimiento/entretenimiento_screen.dart';
import 'package:money_rain/screens/inicio/login_screen.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';
import 'package:money_rain/services/notification_service.dart';
import 'package:money_rain/screens/comunidad/mis_apps_screen.dart';
import '../comunidad/community_screen.dart';
import 'notifications_panel.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  late BannerAd _bannerAd;
  bool _isBannerLoaded = false;

  List<String> _ocultasLocalesHome = [];

  @override
  void initState() {
    super.initState();
    checkAuth();
    _cargarPreferenciasHome();
    _registrarTokenFCM();

    NotificationService.init(onNotificationTap: (details) {
      if (details.payload == 'ir_a_mis_apps') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MisAppsScreen()),
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        verificarNombreUsuario(context, user.uid);
      }
    });

    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', 
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          setState(() {
            _isBannerLoaded = true;
          });
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          ad.dispose();
          debugPrint('El banner falló al cargar: $error');
        },
      ),
    );
    _bannerAd.load();
  }

  Future<void> _registrarTokenFCM() async {
    try {
      FirebaseMessaging messaging = FirebaseMessaging.instance;
      NotificationSettings settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        String? token = await messaging.getToken();
        User? user = FirebaseAuth.instance.currentUser;
        
        if (token != null && user != null) {
          await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).update({
            'fcmToken': token,
          });
        }
      }
    } catch (e) {
      print("No se pudo registrar el token FCM: $e");
    }
  }

  Future<void> _cargarPreferenciasHome() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _ocultasLocalesHome = prefs.getStringList('ocultas_locales') ?? [];
    });
  }

  @override
  void dispose() {
    _bannerAd.dispose();
    super.dispose();
  }

  void checkAuth() {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      print("¡Conexión exitosa! El usuario es: ${user.email}");
    } else {
      print("Aún no hay nadie logueado");
    }
  }

  Future<void> verificarNombreUsuario(BuildContext context, String userId) async {
    final userDoc = await FirebaseFirestore.instance.collection('usuarios').doc(userId).get();

    if (!userDoc.exists || userDoc.data()?['nombreUsuario'] == null || (userDoc.data()?['nombreUsuario'] as String).isEmpty) {
      if (context.mounted) {
        _mostrarDialogoCrearNombre(context, userId);
      }
    }
  }

  void _mostrarDialogoCrearNombre(BuildContext context, String userId) {
    final TextEditingController controladorNombre = TextEditingController();
    final user = FirebaseAuth.instance.currentUser;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          title: const Text("Elige tu Nombre de Usuario"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Este nombre aparecerá en tus comprobantes y en la comunidad."),
              const SizedBox(height: 15),
              TextField(
                controller: controladorNombre,
                decoration: const InputDecoration(
                  labelText: "Nombre de usuario",
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () async {
                String nuevoNombre = controladorNombre.text.trim();
                if (nuevoNombre.length < 3) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("El nombre debe tener al menos 3 caracteres")),
                  );
                  return;
                }

                var existeNombre = await FirebaseFirestore.instance
                    .collection('usuarios')
                    .where('nombreUsuario', isEqualTo: nuevoNombre)
                    .get();

                if (existeNombre.docs.isNotEmpty) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Ese nombre ya está en uso, elige otro.")),
                    );
                  }
                  return;
                }

                await FirebaseFirestore.instance.collection('usuarios').doc(userId).set({
                  'userId': userId,
                  'email': user?.email ?? '',
                  'nombreUsuario': nuevoNombre,
                  'nivel': 1,
                  'experiencia': 0,
                }, SetOptions(merge: true));

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("¡Nombre guardado con éxito!")),
                  );
                }
              },
              child: const Text("Guardar y Continuar"),
            ),
          ],
        ),
      ),
    );
  }

  final List<Widget> _pages = <Widget>[
    AppsScreen(),
    const CommunityScreen(),
    const EntretenimientoScreen(),
    const SobreLaAppScreen(), 
  ];
  
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final String currentUserId = currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.purple[800],
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.logout, color: Colors.white),
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
            if (!context.mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LoginScreen()),
            );
          },
        ),
        title: Text(
          'MoneyRain',
          style: GoogleFonts.dancingScript(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: Colors.yellowAccent,
          ),
        ),
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('notificaciones').snapshots(),
            builder: (context, snapshot) {
              int noLeidas = 0;
              if (snapshot.hasData) {
                noLeidas = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String? notifUserId = data['userId'];
                  String id = doc.id;

                  bool esParaMi = notifUserId == null || notifUserId == 'todos' || notifUserId == currentUserId;
                  bool noEstaOculta = !_ocultasLocalesHome.contains(id);

                  // Verificamos si este usuario específico ya leyó la notificación en su campo 'leidoPor'
                  List<dynamic> leidoPor = data['leidoPor'] ?? [];
                  bool yaLaLeyoUsuario = leidoPor.contains(currentUserId);

                  return esParaMi && noEstaOculta && !yaLaLeyoUsuario;
                }).length;
              }

              return Stack(
                alignment: Alignment.topRight,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications, color: Colors.white),
                    onPressed: () async {
                      await showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                        ),
                        builder: (context) => const NotificationsPanel(),
                      );
                      _cargarPreferenciasHome();
                    },
                  ),
                  if (noLeidas > 0)
                    const Padding(
                      padding: EdgeInsets.only(top: 12, right: 12),
                      child: CircleAvatar(
                        radius: 5,
                        backgroundColor: Colors.red,
                      ),
                    ),
                ],
              );
            },
          ),
          
          StreamBuilder<DocumentSnapshot>(
            stream: currentUserId.isNotEmpty
                ? FirebaseFirestore.instance.collection('usuarios').doc(currentUserId).snapshots()
                : const Stream.empty(),
            builder: (context, userSnapshot) {
              int expTotal = 0;
              if (userSnapshot.hasData && userSnapshot.data!.exists) {
                var userData = userSnapshot.data!.data() as Map<String, dynamic>? ?? {};
                expTotal = userData['experiencia'] ?? 0;
              }

              var progreso = NivelUtils.obtenerProgresoNivel(expTotal);
              int nivelActual = progreso['nivel'];
              double porcentajeBarra = progreso['porcentaje'];
              int expActualNivel = progreso['expActualNivel'];
              bool esMaximo = progreso['esMaximo'];
              int expSiguienteNivel = esMaximo ? 4000 : progreso['expSiguienteNivel'];

              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NivelInfoScreen()),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Nivel $nivelActual',
                        style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        width: 90,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5),
                          color: Colors.white24,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: porcentajeBarra,
                            backgroundColor: Colors.transparent,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.greenAccent),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$expActualNivel / ${esMaximo ? 'MAX' : expSiguienteNivel} EXP',
                        style: const TextStyle(fontSize: 8, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: _pages[_selectedIndex],
          ),
          Container(
            height: 50,
            width: double.infinity,
            color: Colors.black12,
            child: _isBannerLoaded
                ? SizedBox(
                    height: _bannerAd.size.height.toDouble(),
                    width: _bannerAd.size.width.toDouble(),
                    child: AdWidget(ad: _bannerAd),
                  )
                : const Center(
                    child: Text(
                      "Cargando anuncio...",
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
          ),
        ],
      ),
      
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.purple[800],
        selectedItemColor: Colors.yellowAccent,
        unselectedItemColor: Colors.white70,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.apps), label: 'Apps'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Comunidad'),
          BottomNavigationBarItem(icon: Icon(Icons.sports_esports), label: 'Entretenimiento'),
          BottomNavigationBarItem(icon: Icon(Icons.info), label: 'Sobre'),
        ],
      ),
    );
  }
}