import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/entretenimiento_screen.dart';
import 'package:money_rain/screens/login_screen.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';
import 'community_screen.dart';
import 'notifications_panel.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  late BannerAd _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    checkAuth();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        verificarNombreUsuario(context, user.uid);
      }
    });

    // Inicializar el Banner de AdMob de prueba
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', // ID oficial de prueba para Banner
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        verificarNombreUsuario(context, user.uid);
      }
    });
  }

  @override
  void dispose() {
    _bannerAd.dispose(); // Liberar memoria del banner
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

  // Lista de pantallas
  final List<Widget> _pages = <Widget>[
    AppsScreen(),
    const CommunityScreen(),
    const Center(child: Text('Sobre la app')), // (Si "Sobre" está aquí provisional, luego también puedes crearle su archivo)
    const EntretenimientoScreen(), // <--- Aquí llamas a la nueva pantalla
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
                  return data['leido'] != true;
                }).length;
              }

              return Stack(
                alignment: Alignment.topRight,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications, color: Colors.white),
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                        ),
                        builder: (context) => const NotificationsPanel(),
                      );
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
          
          // Barra de nivel dinámica conectada a Firestore (usando NivelUtils)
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

              // Llamada directa a tu archivo de utilidades centralizado
              var progreso = NivelUtils.obtenerProgresoNivel(expTotal);
              int nivelActual = progreso['nivel'];
              double porcentajeBarra = progreso['porcentaje'];
              int expActualNivel = progreso['expActualNivel'];
              bool esMaximo = progreso['esMaximo'];
              int expSiguienteNivel = esMaximo ? 4000 : progreso['expSiguienteNivel'];

              return Padding(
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
                    // Texto con la cantidad exacta de EXP
                    Text(
                      '$expActualNivel / ${esMaximo ? 'MAX' : expSiguienteNivel}',
                      style: const TextStyle(fontSize: 8, color: Colors.white70),
                    ),
                  ],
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
          BottomNavigationBarItem(icon: Icon(Icons.info), label: 'Sobre'),
          BottomNavigationBarItem(icon: Icon(Icons.sports_esports), label: 'Entretenimiento'),
        ],
      ),
    );
  }
}

// AQUÍ EMPIEZA LA PANTALLA DE APPS QUE PEDISTE
// 1. Esta es la clase del Widget principal
class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

// 2. Esta es la clase del Estado que ya estabas escribiendo
class _AppsScreenState extends State<AppsScreen> {
  // Opciones actualizadas según requerimientos previos
  final List<Map<String, dynamic>> opciones = [
    {'title': 'Todas las aplicaciones', 'icon': Icons.apps_outlined},
    {'title': 'Categorías', 'icon': Icons.category_outlined},
    {'title': 'Métodos de retiro', 'icon': Icons.payments_outlined},
    {'title': 'Filtros', 'icon': Icons.filter_list},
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

            await FirebaseFirestore.instance.runTransaction((transaction) async {
              final snapshot = await transaction.get(userRef);
              if (!snapshot.exists) return;

              int expActual = snapshot.data()?['experiencia'] ?? 0;
              int nuevaExp = expActual + expGanada;

              // === AQUÍ USAMOS TU UTILIDAD CENTRALIZADA ===
              var progreso = NivelUtils.obtenerProgresoNivel(nuevaExp);
              int nuevoNivel = progreso['nivel'];

              transaction.update(userRef, {
                'experiencia': nuevaExp,
                'level': nuevoNivel,       // Cubre si tu app lee 'level'
                'nivel': nuevoNivel,       // Cubre si tu app lee 'nivel'
                'ultimoCheckInAnuncio': FieldValue.serverTimestamp(),
              });
            });

            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('¡Anuncio completado! Has ganado +20 de EXP ⭐'),
                backgroundColor: Colors.green,
              ),
            );
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('El anuncio se está cargando, intenta de novo en unos segundos.'),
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
    const Color colorMoneyRain = Color(0xFFFFD700);

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: opciones.length,
            itemBuilder: (context, index) {
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: Icon(opciones[index]['icon'], color: Colors.purple[800]),
                  title: Text(
                    opciones[index]['title'],
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: () {
                    String opcionSeleccionada = opciones[index]['title'];

                    // Dependiendo de la opción, navegamos a su respectiva pantalla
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
                    } else if (opcionSeleccionada == 'Métodos de retiro') {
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: ElevatedButton.icon(
            onPressed: _verAnuncioYReclamar,
            icon: const Icon(
              Icons.play_circle_fill,
              color: Colors.black87,
            ),
            label: const Text(
              'Check-in Diario (Ver anuncio)',
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor:  const Color.fromRGBO(249, 225, 153, 1),
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 3,
            ),
          ),
        ),
      ],
    );
  }
}

class AllAppsScreen extends StatelessWidget {
  const AllAppsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Todas las aplicaciones')),
      body: StreamBuilder<DocumentSnapshot>(
        // 1. Escuchamos al usuario para saber sus favoritos
        stream: FirebaseFirestore.instance.collection('usuarios').doc(FirebaseAuth.instance.currentUser!.uid).snapshots(),
        builder: (context, userSnapshot) {
          // Si aún no carga el usuario, mostramos carga
          if (!userSnapshot.hasData) return const Center(child: CircularProgressIndicator());

          // Obtenemos la lista de favoritos del usuario
          var userDoc = userSnapshot.data!.data() as Map<String, dynamic>? ?? {};
          List<dynamic> favoritas = userDoc['appsFavoritas'] ?? [];

          // 2. Aquí empieza TU CÓDIGO ACTUAL
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('apps').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text('Error al cargar datos'));
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final data = snapshot.requireData;

              return ListView.builder(
                itemCount: data.size,
                itemBuilder: (context, index) {
                  var app = data.docs[index];
                  String nombre = app['nombre'] ?? 'Sin nombre';
                  List categorias = app['categorias'] ?? [];
                  var minimoRetiro = app['minimo_retiro'] ?? 0;
                  String appId = app.id; // ¡ID necesario para marcar favorito!

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: ListTile(
                      leading: const Icon(Icons.apps, color: Colors.purple),
                      title: Text(nombre),
                      subtitle: Text('Categorías: ${categorias.join(', ')}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('\$$minimoRetiro'),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: Icon(
                              // Lógica: si el ID está en la lista, corazón lleno, si no, vacío
                              favoritas.contains(appId) ? Icons.favorite : Icons.favorite_border,
                              color: Colors.red,
                            ),
                            onPressed: () {
                              // Acción: Agregar o quitar de Firebase
                              final userId = FirebaseAuth.instance.currentUser!.uid;
                              if (favoritas.contains(appId)) {
                                FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                                  'appsFavoritas': FieldValue.arrayRemove([appId]),
                                });
                              } else {
                                FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                                  'appsFavoritas': FieldValue.arrayUnion([appId]),
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      onTap: () => print('Seleccionaste: $nombre'),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  // He añadido 'Normales' al inicio de la lista
  final List<Map<String, dynamic>> categories = const [
    {'name': 'Normales', 'icon': Icons.star_border, 'color': Colors.amber},
    {'name': 'Juegos', 'icon': Icons.videogame_asset, 'color': Colors.orange},
    {'name': 'Caminata', 'icon': Icons.directions_walk, 'color': Colors.green},
    {'name': 'Encuestas', 'icon': Icons.assignment, 'color': Colors.blue},
    {'name': 'Pasivas', 'icon': Icons.show_chart, 'color': Colors.purple},
    {'name': 'Check-in', 'icon': Icons.calendar_today, 'color': Colors.red},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorías'),
        backgroundColor: Colors.purple[800], // Mantenemos el estilo de tu marca
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, 
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.5,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          return Card(
            elevation: 3,
            child: InkWell(
              onTap: () {
                print('Entrando a: ${categories[index]['name']}');
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(categories[index]['icon'], size: 40, color: categories[index]['color']),
                  const SizedBox(height: 8),
                  Text(categories[index]['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
class WithdrawalScreen extends StatelessWidget {
  const WithdrawalScreen({super.key});

  // Lista exacta según tus indicaciones
  final List<Map<String, dynamic>> metodos = const [
    {'name': 'Criptomonedas', 'icon': Icons.currency_bitcoin, 'color': Colors.orange},
    {'name': 'Paypal', 'icon': Icons.payment, 'color': Colors.blue},
    {'name': 'Diamantes Free Fire', 'icon': Icons.games, 'color': Colors.red},
    {'name': 'Mercado Pago', 'icon': Icons.account_balance_wallet, 'color': Colors.lightBlue},
    {'name': 'Recargas Telefónicas', 'icon': Icons.phone_android, 'color': Colors.green},
    {'name': 'Tarjetas de Regalo', 'icon': Icons.card_giftcard, 'color': Colors.purple},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Métodos de Retiro'),
        backgroundColor: Colors.purple[800],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(10),
        itemCount: metodos.length,
        itemBuilder: (context, index) {
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: metodos[index]['color'].withOpacity(0.1),
                child: Icon(metodos[index]['icon'], color: metodos[index]['color']),
              ),
              title: Text(metodos[index]['name']),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                print('Retirar vía: ${metodos[index]['name']}');
              },
            ),
          );
        },
      ),
    );
  }
}class FiltersScreen extends StatefulWidget {
  const FiltersScreen({super.key});

  @override
  State<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  // Lista de filtros combinados
  final Map<String, bool> filtros = {
    'Normales': false,
    'Juegos': false,
    'Caminata': false,
    'Encuestas y Ofertas': false,
    'Pasivas': false,
    'Entra a Diario': false,
    'Criptomonedas': false,
    'PayPal': false,
    'Diamantes Free Fire': false,
    'Mercado Pago': false,
    'Recargas Telefónicas': false,
    'Tarjetas de Regalo': false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Filtros'),
        backgroundColor: Colors.purple[800],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: filtros.keys.map((String key) {
                return CheckboxListTile(
                  title: Text(key),
                  value: filtros[key],
                  activeColor: Colors.purple[800],
                  onChanged: (bool? value) {
                    setState(() {
                      filtros[key] = value!;
                    });
                  },
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple[800],
                minimumSize: const Size(double.infinity, 50),
              ),
              onPressed: () {
                // Aquí aplicaremos la lógica de filtrado
                print('Filtros seleccionados: ${filtros.entries.where((e) => e.value).map((e) => e.key)}');
                Navigator.pop(context); // Volver atrás después de filtrar
              },
              child: const Text('Aplicar Filtros', style: TextStyle(color: Colors.white, fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }
}