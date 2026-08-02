import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/comunidad/retiro_modal.dart';
import 'package:money_rain/screens/info/comunidad_info_screen.dart';
import 'package:money_rain/screens/utils/app_detalle_screen.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';
import 'package:connectivity_plus/connectivity_plus.dart'; // (O el paquete de conectividad que uses, o manejo por try-catch de Firebase)

class MisRetirosScreen extends StatefulWidget {
  final String? filtroAppInicial;
  const MisRetirosScreen({super.key, this.filtroAppInicial});

  @override
  State<MisRetirosScreen> createState() => _MisRetirosScreenState();
}

class _MisRetirosScreenState extends State<MisRetirosScreen> {
  int _selectedIndex = 0;
  // Mapa para guardar los datos de los usuarios ya consultados y no repetir llamadas
  final Map<String, Map<String, dynamic>> _cacheUsuarios = {};
  // Caché en memoria para las apps y evitar lecturas repetidas a Firestore
  final Map<String, Map<String, dynamic>> _cacheApps = {};

  // NUEVAS VARIABLES PARA FILTROS Y ADMOB
  String? _filtroAppSeleccionada;
  final TextEditingController _searchUsuarioController = TextEditingController();
  String _filtroUsuarioTexto = '';
  BannerAd? _bannerAd;
  bool _isBannerAdReady = false;

  // LISTA DE CORREOS ADMINISTRADORES (Puedes agregar los que gustes)
  final List<String> _correosAdmins = [
    "angello274619@gmail.com",
    "tu_correo@admin.com",
    "otro_admin@admin.com",
  ];

  Future<Map<String, dynamic>> _obtenerDatosUsuario(String userId) async {
    // Si ya lo consultamos antes, lo devolvemos al instante de la memoria RAM (Cero lag)
    if (_cacheUsuarios.containsKey(userId)) {
      return _cacheUsuarios[userId]!;
    }

    // Si no está en caché, lo vamos a buscar a Firestore una sola vez
    try {
      var doc = await FirebaseFirestore.instance.collection('usuarios').doc(userId).get();
      if (doc.exists && doc.data() != null) {
        var data = doc.data() as Map<String, dynamic>;
        _cacheUsuarios[userId] = data; // Lo guardamos en caché
        return data;
      }
    } catch (e) {
      print("Error al obtener usuario: $e");
    }

    return {};
  }

  Future<Map<String, dynamic>> _obtenerDatosApp(String nombreApp) async {
    if (_cacheApps.containsKey(nombreApp)) {
      return _cacheApps[nombreApp]!;
    }

    try {
      var query = await FirebaseFirestore.instance
          .collection('apps')
          .where('nombre', isEqualTo: nombreApp)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        var data = query.docs.first.data();
        _cacheApps[nombreApp] = data;
        return data;
      }
    } catch (e) {
      print("Error al obtener app: $e");
    }

    return {};
  }

  // =========================================================================
  // WIDGET AUXILIAR DE LA BARRA DE FILTROS (BÚSQUEDA Y LIMPIEZA)
  // =========================================================================
  
  Widget _buildBarraFiltros() {
    return Column(
      children: [
        // 1. Aviso superior si venimos filtrando una app específica desde su ficha técnica
        if (_filtroAppSeleccionada != null && _filtroAppSeleccionada!.isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.purple.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.purpleAccent),
            ),
            child: Row(
              children: [
                const Icon(Icons.filter_list, size: 18, color: Colors.purpleAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Filtrando por: $_filtroAppSeleccionada",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _filtroAppSeleccionada = null; // Quita el filtro y muestra todo de la comunidad
                    });
                  },
                  icon: const Icon(Icons.close, size: 16, color: Colors.redAccent),
                  label: const Text("Ver todas", style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(50, 30)),
                ),
              ],
            ),
          ),

        // 2. Tu barra de búsqueda de texto original intacta
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: TextField(
            controller: _searchUsuarioController,
            onChanged: (valor) {
              setState(() {
                _filtroUsuarioTexto = valor.trim().toLowerCase();
              });
            },
            decoration: InputDecoration(
              hintText: "Buscar por app o usuario...",
              prefixIcon: const Icon(Icons.search, color: Colors.purple),
              suffixIcon: _searchUsuarioController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchUsuarioController.clear();
                        setState(() {
                          _filtroUsuarioTexto = '';
                        });
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ],
    );
  }
  
  @override
  void initState() {
    super.initState();
    
    // Si venimos de la ficha técnica con una app, la filtramos y abrimos la pestaña de Comunidad (1)
    if (widget.filtroAppInicial != null && widget.filtroAppInicial!.isNotEmpty) {
      _filtroAppSeleccionada = widget.filtroAppInicial;
      _selectedIndex = 1; 
    }

    _cargarBannerAd();
  }

  void _cargarBannerAd() {
    // Si ya había un banner activo, lo destruimos primero para evitar conflictos
    _bannerAd?.dispose();
    _bannerAd = null;
    _isBannerAdReady = false;

    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', // Tu ID de anuncio
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) {
            setState(() => _isBannerAdReady = true);
          }
        },
        onAdFailedToLoad: (ad, err) {
          ad.dispose();
          if (mounted) {
            setState(() => _isBannerAdReady = false);
          }
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _searchUsuarioController.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedIndex == 0 ? "Mis Retiros" : "Pruebas de la Comunidad"),
        actions: [
          // 🆕 Botón de información añadido aquí
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: "Información de la comunidad",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ComunidadInfoScreen()),
              );
            },
          ),
          // Tu botón original de subir foto intacto
          IconButton(
            icon: const Icon(Icons.add_a_photo),
            onPressed: () async {
              if (user == null) return;

              bool esAdmin = _correosAdmins.contains(user.email);
              if (!esAdmin) {
                bool puedeSubir = await _verificarLimiteDiario(user.uid);
                if (!puedeSubir) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Límite alcanzado: Solo puedes subir 1 imagen al día, sube de nivel para poder subir más."),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                  return;
                }
              }

              if (context.mounted) {
                _mostrarModalSubirRetiro(context);
              }
            },
          )
        ],
      ),
      body: user == null
          ? const Center(child: Text("No autenticado"))
          : Column(
              children: [
                // Muestra la barra de búsqueda/filtros solo si estás en la pestaña Comunidad (1)
                if (_selectedIndex == 1) _buildBarraFiltros(),

                // Lista de retiros ocupando todo el espacio disponible
                Expanded(
                  child: _selectedIndex == 0 
                      ? _buildListaRetiros(user.uid, esPersonal: true)   
                      : _buildListaRetiros(user.uid, esPersonal: false),
                ),
              ],
            ),
      // Mantenemos tu BottomNavigationBar clásico limpio y seguro
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // El banner de anuncios bien acomodado justo arriba de la barra de navegación
          if (_isBannerAdReady && _bannerAd != null)
            Container(
              color: Colors.black, // O el color de fondo que combine con tu app
              width: double.infinity,
              height: _bannerAd!.size.height.toDouble(),
              alignment: Alignment.center,
              child: AdWidget(ad: _bannerAd!),
            ),
          BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.person),
                label: 'Mis Retiros',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.public),
                label: 'Comunidad',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<bool> _verificarLimiteDiario(String userId) async {
    final now = DateTime.now();
    final inicioDelDia = DateTime(now.year, now.month, now.day);

    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('retiros')
        .where('userId', isEqualTo: userId)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicioDelDia))
        .get();

    return querySnapshot.docs.isEmpty;
  }

  Widget _buildListaRetiros(String userId, {required bool esPersonal}) {
    Query query = FirebaseFirestore.instance.collection('retiros');
    
    if (esPersonal) {
      query = query.where('userId', isEqualTo: userId);
    } else {
      query = query.where('compartidoPublicamente', isEqualTo: true);
      // Si el usuario llegó aquí filtrando una app desde su ficha técnica:
      if (_filtroAppSeleccionada != null && _filtroAppSeleccionada!.isNotEmpty) {
        query = query.where('appName', isEqualTo: _filtroAppSeleccionada);
      }
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              esPersonal ? "Aún no tienes retiros registrados" : "No hay retiros compartidos en la comunidad",
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
          );
        }

        var docs = snapshot.data!.docs;

        // =========================================================================
        // FILTRADO INTELIGENTE EN TIEMPO REAL (Por texto escrito en la barra)
        // =========================================================================
        if (!esPersonal && _filtroUsuarioTexto.isNotEmpty) {
          docs = docs.where((doc) {
            var data = doc.data() as Map<String, dynamic>;
            String appName = (data['appName'] ?? '').toString().toLowerCase();
            String userEmail = (data['userEmail'] ?? '').toString().toLowerCase();
            
            // Si lo que escribiste coincide con el nombre de la app o con el correo/usuario
            return appName.contains(_filtroUsuarioTexto) || userEmail.contains(_filtroUsuarioTexto);
          }).toList();

          if (docs.isEmpty) {
            return const Center(
              child: Text(
                "No se encontraron resultados con ese filtro",
                style: TextStyle(color: Colors.grey, fontSize: 15),
              ),
            );
          }
        }

        // Ordenar por fecha (más reciente primero)
        docs.sort((a, b) {
          var dataA = a.data() as Map<String, dynamic>;
          var dataB = b.data() as Map<String, dynamic>;
          Timestamp? fechaA = dataA['fecha'] as Timestamp?;
          Timestamp? fechaB = dataB['fecha'] as Timestamp?;
          if (fechaA == null || fechaB == null) return 0;
          return fechaB.compareTo(fechaA);
        });

        return ListView.builder(
          key: PageStorageKey(esPersonal ? 'personal' : 'comunidad'), // <-- ¡Esto evita que la lista pierda su posición y salte!
          cacheExtent: 1000, // <--- Esto mantiene precargadas las tarjetas cercanas y evita brincos
          itemCount: docs.length,
          padding: const EdgeInsets.all(10),
          itemBuilder: (context, index) {
            var docId = docs[index].id;
            var data = docs[index].data() as Map<String, dynamic>;
            String appName = data['appName'] ?? 'Aplicación';
            String base64Image = data['imageBase64'] ?? '';
            String userEmail = data['userEmail'] ?? 'Anónimo';
            String docUserId = data['userId'] ?? '';
            bool esPublico = data['compartidoPublicamente'] ?? false;

            Image? imagenMostrada;
            try {
              if (base64Image.isNotEmpty) {
                imagenMostrada = Image.memory(base64Decode(base64Image), fit: BoxFit.contain);
              }
            } catch (e) {
              imagenMostrada = null;
            }

            bool esMiPost = docUserId == userId;

            return RepaintBoundary( // <--- 1. Aislar el pintado de la tarjeta para evitar parpadeos globales
              child: Card(
                margin: const EdgeInsets.only(bottom: 15),
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // =========================================================================
                    // 1. CABECERA DINÁMICA SEGÚN LOS DATOS DEL USUARIO EN FIRESTORE
                    // =========================================================================
                    FutureBuilder<Map<String, dynamic>>(
                      future: _obtenerDatosUsuario(docUserId), // <--- Aquí llamas a tu función con caché
                      builder: (context, snapshot) {
                        // Si todavía está cargando por primera vez...
                        if (!snapshot.hasData) {
                          return const SizedBox(
                            height: 55, 
                            child: Center(child: CircularProgressIndicator())
                          );
                        }

                        // Obtenemos los datos del mapa directamente
                        var userData = snapshot.data!;
                        
                        // Si el mapa está vacío, ponemos valores por defecto
                        String nombreMostrado = userData['nombreUsuario'] ?? userData['nombre'] ?? userData['name'] ?? userEmail;
                        String? avatarUrl = userData['avatarUrl'];
                        String? bannerUrl = userData['bannerUrl'];

                        // Validamos el banner del usuario
                        final bool tieneBannerCustom = bannerUrl != null && bannerUrl.isNotEmpty;
                        final bool esBannerWeb = tieneBannerCustom && bannerUrl.startsWith('http');

                        // Validamos el avatar del usuario
                        final bool tieneAvatarCustom = avatarUrl != null && avatarUrl.isNotEmpty;
                        final bool esAvatarWeb = tieneAvatarCustom && avatarUrl.startsWith('http');

                        return Stack(
                          children: [
                            // Banner dinámico del usuario
                            SizedBox(
                              height: 55,
                              width: double.infinity,
                              child: Container(
                                color: Colors.purple.shade900,
                                child: tieneBannerCustom
                                    ? (esBannerWeb
                                        ? Image.network(bannerUrl, fit: BoxFit.cover, errorBuilder: (c, e, s) => const SizedBox())
                                        : Image.asset(bannerUrl, fit: BoxFit.cover, errorBuilder: (c, e, s) => const SizedBox()))
                                    : null,
                              ),
                            ),
                            Container(
                              height: 55,
                              width: double.infinity,
                              color: Colors.black.withOpacity(0.3),
                            ),

                            // Contenido de la cabecera (Avatar dinámico y Nombre)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Colors.white,
                                    backgroundImage: tieneAvatarCustom
                                        ? (esAvatarWeb
                                            ? NetworkImage(avatarUrl) as ImageProvider
                                            : AssetImage(avatarUrl))
                                        : null,
                                    child: !tieneAvatarCustom
                                        ? const Icon(Icons.person, color: Colors.purple)
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nombreMostrado,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                            fontSize: 14,
                                            shadows: [Shadow(blurRadius: 2, color: Colors.black, offset: Offset(1, 1))],
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const Text(
                                          "Comprobante de pago",
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11,
                                            shadows: [Shadow(blurRadius: 2, color: Colors.black, offset: Offset(1, 1))],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Botones de acción (Eliminar o Reportar)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (esMiPost)
                                        IconButton(
                                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                                          constraints: const BoxConstraints(),
                                          padding: const EdgeInsets.all(4),
                                          onPressed: () async {
                                            bool? confirmar = await showDialog(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                title: const Text("Eliminar comprobante"),
                                                content: const Text("¿Estás seguro de eliminar esta prueba de pago?"),
                                                actions: [
                                                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
                                                  TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Eliminar", style: TextStyle(color: Colors.red))),
                                                ],
                                              ),
                                            );

                                            if (confirmar == true) {
                                              await FirebaseFirestore.instance.collection('retiros').doc(docId).delete();
                                            }
                                          },
                                        ),

                                      if (!esMiPost && !esPersonal)
                                        IconButton(
                                          icon: const Icon(Icons.flag, color: Colors.orangeAccent),
                                          constraints: const BoxConstraints(),
                                          padding: const EdgeInsets.all(4),
                                          tooltip: "Reportar publicación",
                                          onPressed: () async {
                                            bool? confirmarReporte = await showDialog(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                title: const Text("¿Reportar publicación?"),
                                                content: const Text("Estás a punto de reportar este comprobante."),
                                                actions: [
                                                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
                                                  TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Reportar", style: TextStyle(color: Colors.red))),
                                                ],
                                              ),
                                            );

                                            if (confirmarReporte == true) {
                                              await _enviarReporte(docId, FirebaseAuth.instance.currentUser!.uid, docUserId);
                                            }
                                          },
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    // =========================================================================
                    // 2. BARRA CON EL LOGO Y NOMBRE DE LA APP (OPTIMIZADO CON CACHÉ)
                    // =========================================================================
                    FutureBuilder<Map<String, dynamic>>(
                      future: _obtenerDatosApp(appName),
                      builder: (context, appSnapshot) {
                        // Si aún está cargando por primera vez, mostramos una barrita limpia
                        if (!appSnapshot.hasData) {
                          return Container(
                            height: 44,
                            color: Colors.grey[50],
                          );
                        }

                        var datosAppCompleta = appSnapshot.data!;
                        String? logoAppUrl = datosAppCompleta['imagen'];

                        return InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AppDetalleScreen(appData: datosAppCompleta.isNotEmpty ? datosAppCompleta : {'nombre': appName}),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            color: Colors.grey[50],
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: logoAppUrl != null && logoAppUrl.isNotEmpty
                                      ? Image.network(
                                          logoAppUrl,
                                          width: 28,
                                          height: 28,
                                          fit: BoxFit.cover,
                                          errorBuilder: (c, e, s) => const Icon(Icons.monetization_on, color: Colors.amber, size: 28),
                                        )
                                      : const Icon(Icons.monetization_on, color: Colors.amber, size: 28),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          appName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: Colors.blueAccent,
                                            decoration: TextDecoration.underline,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.grey),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    const Divider(height: 1, thickness: 1),

                    // =========================================================================
                    // 3. IMAGEN DEL COMPROBANTE
                    // =========================================================================
                    if (imagenMostrada != null)
                      GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => Dialog(
                              backgroundColor: Colors.transparent,
                              insetPadding: const EdgeInsets.all(10),
                              child: Stack(
                                alignment: Alignment.topRight,
                                children: [
                                  Container(
                                    width: double.infinity,
                                    height: double.infinity,
                                    alignment: Alignment.center,
                                    child: InteractiveViewer(
                                      panEnabled: true,
                                      boundaryMargin: const EdgeInsets.all(20),
                                      minScale: 0.5,
                                      maxScale: 4.0,
                                      child: Image.memory(
                                        base64Decode(base64Image),
                                        cacheWidth: 800, // <--- Únicamente agregamos esto aquí
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close, color: Colors.white, size: 30),
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        child: Container(
                          constraints: const BoxConstraints(maxHeight: 320),
                          width: double.infinity,
                          color: Colors.black12,
                          child: imagenMostrada,
                        ),
                      )
                    else
                      Container(
                        height: 150,
                        color: Colors.grey[300],
                        child: const Center(child: Text("Imagen no disponible")),
                      ),
                    
                    // =========================================================================
                    // 🆕 3.1. FILA DE LIKES Y DISLIKES (Pégalo aquí)
                    // =========================================================================
                    Builder(
                      builder: (context) {
                        List<dynamic> likes = data['likes'] ?? [];
                        List<dynamic> dislikes = data['dislikes'] ?? [];
                        bool yaDioLike = likes.contains(userId);
                        bool yaDioDislike = dislikes.contains(userId);

                        // Los botones solo deben estar activos/visibles en la pestaña de comunidad o si es post público
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: Row(
                            children: [
                              IconButton(
                                icon: Icon(Icons.thumb_up, color: yaDioLike ? Colors.purple : Colors.grey, size: 20),
                                onPressed: () async {
                                  DocumentReference retiroRef = FirebaseFirestore.instance.collection('retiros').doc(docId);
                                  DocumentReference autorRef = FirebaseFirestore.instance.collection('usuarios').doc(docUserId);

                                  if (yaDioLike) {
                                    await retiroRef.update({
                                      'likes': FieldValue.arrayRemove([userId])
                                    });
                                    await autorRef.update({
                                      'totalLikes': FieldValue.increment(-1)
                                    });
                                  } else {
                                    await retiroRef.update({
                                      'likes': FieldValue.arrayUnion([userId]),
                                      'dislikes': FieldValue.arrayRemove([userId])
                                    });
                                    await autorRef.update({
                                      'totalLikes': FieldValue.increment(1),
                                      if (yaDioDislike) 'totalDislikes': FieldValue.increment(-1),
                                    });
                                  }
                                },
                              ),
                              Text('${likes.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(width: 16),
                              IconButton(
                                icon: Icon(Icons.thumb_down, color: yaDioDislike ? Colors.red : Colors.grey, size: 20),
                                onPressed: () async {
                                  DocumentReference retiroRef = FirebaseFirestore.instance.collection('retiros').doc(docId);
                                  DocumentReference autorRef = FirebaseFirestore.instance.collection('usuarios').doc(docUserId);

                                if (yaDioDislike) {
                                    await retiroRef.update({
                                      'dislikes': FieldValue.arrayRemove([userId])
                                    });
                                    await autorRef.update({
                                      'totalDislikes': FieldValue.increment(-1)
                                    });
                                  } else {
                                    await retiroRef.update({
                                      'dislikes': FieldValue.arrayUnion([userId]),
                                      'likes': FieldValue.arrayRemove([userId])
                                    });
                                    await autorRef.update({
                                      'totalDislikes': FieldValue.increment(1),
                                      if (yaDioLike) 'totalLikes': FieldValue.increment(-1),
                                    });
                                  }
                                },
                              ),
                              Text('${dislikes.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        );
                      },
                    ),

                    // =========================================================================
                    // 4. SWITCH DE VISIBILIDAD
                    // =========================================================================
                    if (esMiPost)
                      SwitchListTile(
                        title: const Text("Mostrar en comunidad", style: TextStyle(fontSize: 14)),
                        value: esPublico,
                        onChanged: (nuevoValor) async {
                          await FirebaseFirestore.instance.collection('retiros').doc(docId).update({
                            'compartidoPublicamente': nuevoValor,
                          });
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _enviarReporte(String docIdRetiro, String miUserId, String autorPostId) async {
    try {
      // 1. Verificamos si este usuario ya reportó este comprobante antes
      var reporteExistente = await FirebaseFirestore.instance
          .collection('reportes')
          .where('retiroId', isEqualTo: docIdRetiro)
          .where('reportadoPorId', isEqualTo: miUserId)
          .get();

      if (reporteExistente.docs.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Ya has reportado esta publicación anteriormente."),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return; 
      }

      // 2. Buscamos el nombre de usuario actual en Firestore para que el reporte salga a su nombre real
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(miUserId)
          .get();

      String nombreReportador = "Usuario Anónimo";
      if (userDoc.exists) {
        var dataUser = userDoc.data() as Map<String, dynamic>?;
        nombreReportador = dataUser?['nombreUsuario'] ?? 'Usuario Anónimo';
      }

      // 3. Guardamos el reporte usando exclusivamente las variables correctas
      await FirebaseFirestore.instance.collection('reportes').add({
        'retiroId': docIdRetiro,                // ID correcto del retiro que se está reportando
        'reportadoPorId': miUserId,             // Tu UID (quien presiona el botón)
        'reportadoPorNombre': nombreReportador, // Tu nombre real obtenido de Firestore
        'autorId': autorPostId,                 // El UID real del dueño del comprobante
        'fecha': FieldValue.serverTimestamp(),
        'estado': 'pendiente',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Reporte enviado con éxito. Gracias por ayudar a cuidar la comunidad."),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error al enviar reporte: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _mostrarModalSubirRetiro(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Mostrar un indicador de carga opcional si gustas, o validar directo:
    try {
      // 1. Validar conexión a internet intentando consultar Firestore con timeout o verificando conectividad.
      // Firebase Firestore lanza errores específicos cuando no hay red y se intenta forzar una lectura de red,
      // pero para estar 100% seguros, validaremos si hay conexión activa con connectivity_plus o mediante un try-catch estricto:
      
      var connectivityResult = await (Connectivity().checkConnectivity());
      if (connectivityResult.contains(ConnectivityResult.none)) {
        if (!context.mounted) return;
        _mostrarAlertaSinInternet(context);
        return; // Detenemos aquí si no hay red
      }

      // 2. Consultar nivel y datos del usuario en Firestore
      var userDoc = await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).get();
      int nivelActual = userDoc.data()?['nivel'] ?? 0;

      // 3. REGLA NIVEL 0: Bloqueo total
      if (nivelActual == 0) {
        if (!context.mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("¡Nivel 0 Bloqueado! 🔒"),
            content: const Text(
              "Aún estás en Nivel 0 y no puedes subir comprobantes.\n\n"
              "¡Sube al Nivel 1 realizando tu check-in diario o viendo anuncios en la app para desbloquear esta función!",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Entendido"),
              ),
            ],
          ),
        );
        return; // No abre el modal
      }

      // 4. REGLA LÍMITE DIARIO (🎯 ¡Optimizado con NivelUtils!)
      int limitePermitido = NivelUtils.obtenerLimiteDiario(nivelActual);

      DateTime ahora = DateTime.now();
      DateTime inicioDelDia = DateTime(ahora.year, ahora.month, ahora.day);

      var retirosHoyQuery = await FirebaseFirestore.instance
          .collection('retiros')
          .where('userId', isEqualTo: user.uid)
          .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicioDelDia))
          .get();

      int fotosSubidasHoy = retirosHoyQuery.docs.length;

      if (fotosSubidasHoy >= limitePermitido) {
        if (!context.mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Límite diario alcanzado ⚠️"),
            content: Text(
              "Has alcanzado tu límite de $limitePermitido fotos permitidas para hoy en tu Nivel $nivelActual.\n\n"
              "¡Sube de nivel para desbloquear más envíos diarios!",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Entendido"),
              ),
            ],
          ),
        );
        return; // No abre el modal
      }

      // 5. Si pasa todas las validaciones, abrimos el modal normalmente
      if (!context.mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (context) => const FormularioSubirRetiroModal(),
      );

    } catch (e) {
      // Si ocurre un error de red o Firebase no responde por falta de internet
      if (!context.mounted) return;
      _mostrarAlertaSinInternet(context);
    }
  }

  // Método auxiliar para mostrar la alerta de falta de red
  void _mostrarAlertaSinInternet(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Sin conexión a internet 📡"),
        content: const Text(
          "Se requiere una conexión a internet activa para poder subir comprobantes de pago y validar tus límites diarios.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Entendido"),
          ),
        ],
      ),
    );
  }
}