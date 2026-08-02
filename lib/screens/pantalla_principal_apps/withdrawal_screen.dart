import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../utils/app_detalle_screen.dart';

enum CriterioOrden { nombreAZ, nombreZA, retiroMenorMayor, retiroMayorMenor }

class WithdrawalScreen extends StatelessWidget {
  const WithdrawalScreen({super.key});

  final List<Map<String, dynamic>> metodos = const [
    {
      'name': 'Paypal', 
      'icon': Icons.payment, 
      'color': Colors.blue,
      'descripcion': 'Apps para Ganar dinero y retirar directamente a tu cuenta de PayPal'
    },
    {
      'name': 'Criptomonedas', 
      'icon': Icons.currency_bitcoin, 
      'color': Colors.orange,
      'descripcion': 'Aplicaciones que te permiten retirar a Bitcoin, Dogecoin, Ethereum y más'
    },
    {
      'name': 'Mercado Pago', 
      'icon': Icons.account_balance_wallet, 
      'color': Colors.lightBlue,
      'descripcion': 'Retiros directos a tu cuenta de Mercado Pago desde estas Aplicaciones'
    },
    {
      'name': 'Diamantes Free Fire', 
      'icon': Icons.games, 
      'color': Colors.red,
      'descripcion': 'Consigue Diamantes para tu juego favorito con estas apps'
    },
    {
      'name': 'Tarjetas de Regalo', 
      'icon': Icons.card_giftcard, 
      'color': Colors.purple,
      'descripcion': 'Canjea tus ganancias por gift cards de distintas tiendas'
    },
    {
      'name': 'Recargas Telefónicas', 
      'icon': Icons.phone_android, 
      'color': Colors.green,
      'descripcion': 'Obtén saldo para tu operador móvil utilizando estas aplicaciones'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Métodos de Retiro de Apps', style: TextStyle(color: Color.fromARGB(255, 255, 255, 0))),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Color.fromARGB(255, 255, 255, 0)),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: metodos.length,
              itemBuilder: (context, index) {
                final metodo = metodos[index];
                return Card(
                  color: Colors.white,
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: metodo['color'].withOpacity(0.1),
                      child: Icon(metodo['icon'], color: metodo['color']),
                    ),
                    title: Text(
                      metodo['name'], 
                      style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        metodo['descripcion'] ?? 'Opciones de pago disponibles',
                        style: const TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AppsPorMetodoScreen(nombreMetodo: metodo['name']),
                        ),
                      );
                    },
                  ),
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

// Sub-pantalla con Ordenamiento integrado y Favoritos
class AppsPorMetodoScreen extends StatefulWidget {
  final String nombreMetodo;

  const AppsPorMetodoScreen({super.key, required this.nombreMetodo});

  @override
  State<AppsPorMetodoScreen> createState() => _AppsPorMetodoScreenState();
}

class _AppsPorMetodoScreenState extends State<AppsPorMetodoScreen> {
  CriterioOrden _ordenActual = CriterioOrden.nombreAZ;

  Future<void> _toggleFavorito(String appId, bool esFavorito) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final userRef = FirebaseFirestore.instance.collection('usuarios').doc(userId);

    if (esFavorito) {
      await userRef.update({
        'appsFavoritas': FieldValue.arrayRemove([appId]),
      });
    } else {
      await userRef.update({
        'appsFavoritas': FieldValue.arrayUnion([appId]),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';

    Query consulta = FirebaseFirestore.instance
        .collection('apps')
        .where('metodos_pago', arrayContains: widget.nombreMetodo);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.nombreMetodo, style: const TextStyle(color: Colors.white)),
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
                  stream: consulta.snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: Colors.purple));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text('No hay aplicaciones con este método de retiro.', style: TextStyle(color: Colors.black54)));
                    }

                    final apps = snapshot.data!.docs;

                    apps.sort((a, b) {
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
                      itemCount: apps.length,
                      itemBuilder: (context, index) {
                        var appDoc = apps[index];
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