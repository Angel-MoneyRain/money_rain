import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../utils/app_detalle_screen.dart';

// Opciones de ordenamiento
enum CriterioOrden { nombreAZ, nombreZA, retiroMenorMayor, retiroMayorMenor }

class AllAppsScreen extends StatefulWidget {
  const AllAppsScreen({super.key});

  @override
  State<AllAppsScreen> createState() => _AllAppsScreenState();
}

class _AllAppsScreenState extends State<AllAppsScreen> {
  CriterioOrden _ordenActual = CriterioOrden.nombreAZ;
  
  // Controlador y variable para la barra de búsqueda en tiempo real
  final TextEditingController _searchController = TextEditingController();
  String _filtroTexto = '';

  @override
  void initState() {
    super.initState();
    // Escuchamos cada cambio de texto para refrescar la lista instantáneamente
    _searchController.addListener(() {
      setState(() {
        _filtroTexto = _searchController.text.toLowerCase().trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Método para agregar o quitar de favoritas en Firestore
  Future<void> _toggleFavorito(String appId, bool esFavorito) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final userRef = FirebaseFirestore.instance.collection('usuarios').doc(userId);

    if (esFavorito) {
      // Si ya era favorito, lo quitamos
      await userRef.update({
        'appsFavoritas': FieldValue.arrayRemove([appId]),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Eliminado de favoritos'),
          duration: Duration(milliseconds: 1200),
        ),
      );
    } else {
      // Si no era favorito, lo agregamos
      await userRef.update({
        'appsFavoritas': FieldValue.arrayUnion([appId]),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Añadido a favoritos'),
          duration: Duration(milliseconds: 1200),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: Colors.white,
      // AppBar con StreamBuilder para mostrar "Todas las Apps (cantidad)" en tiempo real
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('apps').snapshots(),
          builder: (context, snapshot) {
            int totalApps = snapshot.hasData ? snapshot.data!.docs.length : 0;

            return AppBar(
              title: Text(
                totalApps > 0 ? 'Todas las Apps ($totalApps)' : 'Todas las Apps', 
                style: const TextStyle(
                  color: Color.fromARGB(255, 255, 255, 0), 
                  fontWeight: FontWeight.bold, 
                  fontSize: 20, // 👈 Texto un poco más grande para aprovechar mejor el espacio
                ),
              ),
              backgroundColor: Colors.purple[800],
              iconTheme: const IconThemeData(color: Color.fromARGB(255, 255, 255, 0)),
              actions: [
                PopupMenuButton<CriterioOrden>(
                  icon: const Icon(Icons.sort, color: Color.fromARGB(255, 255, 255, 0)),
                  onSelected: (CriterioOrden resultado) {
                    setState(() {
                      _ordenActual = resultado;
                    });
                  },
                  itemBuilder: (BuildContext context) => <PopupMenuEntry<CriterioOrden>>[
                    const PopupMenuItem<CriterioOrden>(value: CriterioOrden.nombreAZ, child: Text('Nombre: A - Z')),
                    const PopupMenuItem<CriterioOrden>(value: CriterioOrden.nombreZA, child: Text('Nombre: Z - A')),
                    const PopupMenuItem<CriterioOrden>(value: CriterioOrden.retiroMenorMayor, child: Text('Mínimo de Retiro: Menor a Mayor')),
                    const PopupMenuItem<CriterioOrden>(value: CriterioOrden.retiroMayorMenor, child: Text('Mínimo de Retiro: Mayor a Menor')),
                  ],
                ),
              ],
            );
          },
        ),
      ),
      body: Column(
        children: [
          // ==========================================
          // BARRITA DE BÚSQUEDA EN TIEMPO REAL
          // ==========================================
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar aplicación...',
                prefixIcon: const Icon(Icons.search, color: Colors.purple),
                suffixIcon: _filtroTexto.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide(color: Colors.purple.shade700, width: 1.5),
                ),
              ),
            ),
          ),

          // ==========================================
          // LISTA DE APPS (CON STREAM DEL USUARIO PARA LOS CORAZONES)
          // ==========================================
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('usuarios').doc(userId).snapshots(),
              builder: (context, userSnapshot) {
                // Obtenemos la lista de favoritos actual del usuario
                var userDocData = userSnapshot.hasData && userSnapshot.data!.exists 
                    ? userSnapshot.data!.data() as Map<String, dynamic> 
                    : {};
                List<dynamic> appsFavoritas = userDocData['appsFavoritas'] ?? [];

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('apps').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: Colors.purple));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text('No hay aplicaciones registradas.', style: TextStyle(color: Colors.black54)));
                    }

                    final todosLosDocs = snapshot.data!.docs;

                    // 1. Filtramos primero por el texto que escriba el usuario
                    final appsFiltradas = todosLosDocs.where((doc) {
                      var data = doc.data() as Map<String, dynamic>;
                      String nombreApp = (data['nombre'] ?? '').toString().toLowerCase();
                      return nombreApp.contains(_filtroTexto);
                    }).toList();

                    if (appsFiltradas.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: Text(
                            'No se encontraron aplicaciones con ese nombre.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black54, fontSize: 16),
                          ),
                        ),
                      );
                    }

                    // 2. Aplicamos la lógica de ordenamiento seleccionada
                    appsFiltradas.sort((a, b) {
                      var dataA = a.data() as Map<String, dynamic>;
                      var dataB = b.data() as Map<String, dynamic>;

                      if (_ordenActual == CriterioOrden.nombreAZ) {
                        String nA = (dataA['nombre'] ?? '').toString().toLowerCase();
                        String nB = (dataB['nombre'] ?? '').toString().toLowerCase();
                        return nA.compareTo(nB);
                      } else if (_ordenActual == CriterioOrden.nombreZA) {
                        String nA = (dataA['nombre'] ?? '').toString().toLowerCase();
                        String nB = (dataB['nombre'] ?? '').toString().toLowerCase();
                        return nB.compareTo(nA);
                      } else if (_ordenActual == CriterioOrden.retiroMenorMayor) {
                        double rA = double.tryParse(dataA['minimo_retiro'].toString()) ?? 0.0;
                        double rB = double.tryParse(dataB['minimo_retiro'].toString()) ?? 0.0;
                        return rA.compareTo(rB);
                      } else {
                        double rA = double.tryParse(dataA['minimo_retiro'].toString()) ?? 0.0;
                        double rB = double.tryParse(dataB['minimo_retiro'].toString()) ?? 0.0;
                        return rB.compareTo(rA);
                      }
                    });

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      itemCount: appsFiltradas.length,
                      itemBuilder: (context, index) {
                        var appDoc = appsFiltradas[index];
                        String appId = appDoc.id;
                        var appData = appDoc.data() as Map<String, dynamic>;
                        
                        String nombre = appData['nombre'] ?? 'Sin nombre';
                        String imagenUrl = appData['imagen'] ?? '';
                        var minimoRetiro = appData['minimo_retiro'] ?? 0;

                        // Verificamos si esta app está en la lista de favoritos del usuario
                        bool esFavorito = appsFavoritas.contains(appId);

                        return Card(
                          color: Colors.white,
                          elevation: appData['elevation'] ?? 2,
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: imagenUrl.isNotEmpty
                                  ? Image.network(
                                      imagenUrl,
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                      errorBuilder: (c, e, s) => const Icon(Icons.broken_image, color: Colors.grey),
                                    )
                                  : Container(
                                      width: 50,
                                      height: 50,
                                      color: Colors.grey[200],
                                      child: const Icon(Icons.phone_android, color: Colors.grey),
                                    ),
                            ),
                            title: Text(nombre, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
                            subtitle: Text('Mínimo retiro: $minimoRetiro \$', style: const TextStyle(color: Colors.purple, fontSize: 12)),
                            // Botón de Corazón interactivo
                            trailing: IconButton(
                              icon: Icon(
                                esFavorito ? Icons.favorite : Icons.favorite_border,
                                color: esFavorito ? Colors.red : Colors.grey,
                              ),
                              onPressed: () => _toggleFavorito(appId, esFavorito),
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AppDetalleScreen(appData: appData),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          const SafeArea(
            top: false,
            child: BannerAnuncioWidget(),
          ),
        ],
      ),
    );
  }
}

// Widget de Anuncio AdMob Reutilizable
class BannerAnuncioWidget extends StatefulWidget {
  const BannerAnuncioWidget({super.key});

  @override
  State<BannerAnuncioWidget> createState() => _BannerAnuncioWidgetState();
}

class _BannerAnuncioWidgetState extends State<BannerAnuncioWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111',
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) => setState(() => _isLoaded = true),
        onAdFailedToLoad: (ad, err) => ad.dispose(),
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoaded && _bannerAd != null) {
      return Container(
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }
    return const SizedBox(height: 50, child: Center(child: Text('Cargando anuncio...', style: TextStyle(color: Colors.grey, fontSize: 12))));
  }
}