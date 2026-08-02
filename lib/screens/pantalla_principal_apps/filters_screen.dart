import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../utils/app_detalle_screen.dart';

enum CriterioOrden { nombreAZ, nombreZA, retiroMenorMayor, retiroMayorMenor }

class FiltersScreen extends StatefulWidget {
  const FiltersScreen({super.key});

  @override
  State<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  final Map<String, bool> filtros = {
    'Pagando': false,
    'Normales': false,
    'Juegos': false,
    'Caminata': false,
    'Encuestas y Ofertas': false,
    'Pasivas': false,
    'Entra a Diario': false,
    'Criptomonedas': false,
    'Paypal': false,
    'Diamantes Free Fire': false,
    'Mercado Pago': false,
    'Recargas Telefónicas': false,
    'Tarjetas de Regalo': false,
    // NUEVOS FILTROS AÑADIDOS
    'Ofrece Referidos': false,
    'En el canal de YT MoneyRain': false,
  };

  // Método para desmarcar todos los filtros
  void _limpiarFiltros() {
    setState(() {
      filtros.updateAll((key, value) => false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Filtros de Aplicaciones', style: TextStyle(color: Color.fromARGB(255, 255, 255, 0))),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Color.fromARGB(255, 255, 255, 0)),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt_off, color: Color.fromARGB(255, 255, 255, 0)),
            tooltip: 'Limpiar filtros',
            onPressed: _limpiarFiltros,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8.0),
              children: filtros.keys.map((String key) {
                return CheckboxListTile(
                  title: Text(key, style: const TextStyle(color: Colors.black87)),
                  value: filtros[key],
                  activeColor: Colors.purple[800],
                  checkColor: Colors.white,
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
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple[700],
                minimumSize: const Size(double.infinity, 50),
              ),
              onPressed: () {
                List<String> filtrosSeleccionados = filtros.entries
                    .where((entry) => entry.value)
                    .map((entry) => entry.key)
                    .toList();

                if (filtrosSeleccionados.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Por favor, selecciona al menos un filtro.')),
                  );
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ResultadosFiltroScreen(filtrosActivos: filtrosSeleccionados),
                  ),
                );
              },
              child: const Text('Aplicar Filtros', style: TextStyle(color: Colors.white, fontSize: 18)),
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

// Pantalla de Resultados con Ordenamiento y Favoritos
class ResultadosFiltroScreen extends StatefulWidget {
  final List<String> filtrosActivos;

  const ResultadosFiltroScreen({super.key, required this.filtrosActivos});

  @override
  State<ResultadosFiltroScreen> createState() => _ResultadosFiltroScreenState();
}

class _ResultadosFiltroScreenState extends State<ResultadosFiltroScreen> {
  CriterioOrden _ordenActual = CriterioOrden.nombreAZ;

  Future<void> _toggleFavorito(String appId, bool esFavorito) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final userRef = FirebaseFirestore.instance.collection('usuarios').doc(userId);

    if (esFavorito) {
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
      appBar: AppBar(
        title: const Text('Apps Encontradas', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          PopupMenuButton<CriterioOrden>(
            icon: const Icon(Icons.sort, color: Colors.white),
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
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('usuarios').doc(userId).snapshots(),
              builder: (context, userSnapshot) {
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
                      return _construirMensajeVacio('No hay aplicaciones registradas en la base de datos.');
                    }

                    final todosLosDocs = snapshot.data!.docs;

                    final appsFiltradas = todosLosDocs.where((doc) {
                      var data = doc.data() as Map<String, dynamic>;
                      List categoriasApp = data['categorias'] ?? [];
                      List metodosApp = data['metodos_pago'] ?? [];
                      
                      // Mapeo exacto según tus campos de Firestore que vimos en la imagen:
                      bool checkInApp = data['check_in'] ?? false;
                      bool ofreceReferidosApp = data['referidos'] ?? false; // Campo boolean 'referidos'
                      String estadoPagaApp = (data['paga'] ?? '').toString(); // Campo string 'paga' ("Si", "No", "Desconocido")
                      bool estadoEnCanalApp = data['en_canal'] ?? false; // Leyéndolo como booleano

                      List<String> elementosTextoApp = [
                        ...categoriasApp.map((e) => e.toString()),
                        ...metodosApp.map((e) => e.toString()),
                      ];

                      bool cumpleTodo = true;

                      for (String filtro in widget.filtrosActivos) {
                        if (filtro == 'Entra a Diario') {
                          if (!checkInApp) {
                            cumpleTodo = false;
                            break;
                          }
                        } else if (filtro == 'Ofrece Referidos') {
                          // Si el filtro está activo, exigimos que el booleano 'referidos' sea true
                          if (!ofreceReferidosApp) {
                            cumpleTodo = false;
                            break;
                          }
                        } else if (filtro == 'Pagando') {
                          // Si el filtro es 'Pagando', verificamos que el string sea exactamente "Si"
                          if (estadoPagaApp.toLowerCase() != 'si') {
                            cumpleTodo = false;
                            break;
                          }
                        } else if (filtro == 'En el canal de YT MoneyRain') {
                          // Si el filtro es 'En el Canal', exigimos que el booleano 'en_canal' sea true
                          if (!estadoEnCanalApp) {
                            cumpleTodo = false;
                            break;
                          }
                        } else {
                          if (!elementosTextoApp.contains(filtro)) {
                            cumpleTodo = false;
                            break;
                          }
                        }
                      }

                      return cumpleTodo;
                    }).toList();

                    if (appsFiltradas.isEmpty) {
                      return _construirMensajeVacio('No hay una app que contenga todos esos elementos seleccionados.');
                    }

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
                      padding: const EdgeInsets.all(12),
                      itemCount: appsFiltradas.length,
                      itemBuilder: (context, index) {
                        var appDoc = appsFiltradas[index];
                        String appId = appDoc.id;
                        var appData = appDoc.data() as Map<String, dynamic>;

                        String nombre = appData['nombre'] ?? 'Sin nombre';
                        String imagenUrl = appData['imagen'] ?? '';
                        var minimoRetiro = appData['minimo_retiro'] ?? 0;
                        bool esFavorito = appsFavoritas.contains(appId);

                        return Card(
                          color: Colors.white,
                          elevation: 2,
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

  Widget _construirMensajeVacio(String mensaje) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 64, color: Colors.black38),
            const SizedBox(height: 16),
            Text(mensaje, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

// Widget Banner AdMob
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