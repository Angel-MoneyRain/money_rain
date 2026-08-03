import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/comunidad/mis_retiros_screen.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart'; 
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AppDetalleScreen extends StatefulWidget {
  final Map<String, dynamic> appData;

  const AppDetalleScreen({super.key, required this.appData});

  @override
  State<AppDetalleScreen> createState() => _AppDetalleScreenState();
}

class _AppDetalleScreenState extends State<AppDetalleScreen> {
  int? _miCalificacion;

  @override
  void initState() {
    super.initState();
    _cargarCalificacionUsuario();
  }

  // ID unificado: Reemplaza espacios y guiones bajos por guiones medios
  String get _appId {
    String nombre = widget.appData['nombre'] ?? 'sin_nombre';
    String rawId = widget.appData['id'] ?? nombre;
    return rawId.toLowerCase().replaceAll(RegExp(r'[\s\_]+'), '-');
  }

  Future<void> _cargarCalificacionUsuario() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final docSnapshot = await FirebaseFirestore.instance
            .collection('apps')
            .doc(_appId)
            .collection('calificaciones')
            .doc(user.uid)
            .get();

        if (docSnapshot.exists && mounted) {
          setState(() {
            _miCalificacion = docSnapshot.data()?['estrellas'];
          });
        }
      }
    } catch (e) {
      print("Error al cargar calificación personal: $e");
    } finally {
      if (mounted) {
        setState(() {
        });
      }
    }
  }

  Future<void> _lanzarUrl(BuildContext context, String? urlString, String accionExpKey) async {
    if (urlString == null || urlString.isEmpty || urlString == 'https://google.com' || urlString == 'https://youtube.com') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esta aplicación aún no cuenta con un enlace disponible.')),
      );
      return;
    }

    final Uri url = Uri.parse(urlString);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      bool ganoExp = await NivelUtils.intentarOtorgarExpAccion(accionExpKey);
      
      if (ganoExp) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Has ganado +1 Punto de EXP por hoy! 🎉', style: TextStyle(color: Colors.white)),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el enlace.')),
      );
    }
  }

  Future<void> _calificarApp(int estrellas, double promedioActual, int totalActual) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes iniciar sesión para calificar.')),
      );
      return;
    }

    final appDocRef = FirebaseFirestore.instance.collection('apps').doc(_appId);
    final calificacionRef = appDocRef.collection('calificaciones').doc(user.uid);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final calificacionSnapshot = await transaction.get(calificacionRef);

        double nuevoPromedio;
        int nuevoTotal;
        int? calificacionAnterior;

        if (calificacionSnapshot.exists) {
          calificacionAnterior = calificacionSnapshot.data()?['estrellas'];
        }

        if (_miCalificacion == estrellas) {
          // El usuario quitó su calificación
          nuevoTotal = totalActual > 0 ? totalActual - 1 : 0;
          if (nuevoTotal == 0) {
            nuevoPromedio = 0.0;
          } else {
            nuevoPromedio = double.parse((((promedioActual * totalActual) - estrellas) / nuevoTotal).toStringAsFixed(1));
          }
          transaction.delete(calificacionRef);
        } else {
          if (calificacionAnterior == null) {
            // Voto nuevo
            nuevoTotal = totalActual + 1;
            nuevoPromedio = double.parse((((promedioActual * totalActual) + estrellas) / nuevoTotal).toStringAsFixed(1));
          } else {
            // Modifica su voto anterior
            nuevoTotal = totalActual;
            nuevoPromedio = double.parse((((promedioActual * totalActual) - calificacionAnterior + estrellas) / nuevoTotal).toStringAsFixed(1));
          }
          transaction.set(calificacionRef, {'estrellas': estrellas, 'fecha': FieldValue.serverTimestamp()});
        }

        // Actualizar datos globales en Firestore de forma instantánea
        transaction.set(appDocRef, {
          'calificacion_promedio': nuevoPromedio,
          'total_votos': nuevoTotal,
          'nombre': widget.appData['nombre'] ?? '',
        }, SetOptions(merge: true));

        if (mounted) {
          setState(() {
            _miCalificacion = (_miCalificacion == estrellas) ? null : estrellas;
          });
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_miCalificacion == null ? 'Has eliminado tu calificación.' : '¡Calificado con $estrellas estrellas! Gracias.')),
        );
      }
    } catch (e) {
      print("Error al guardar calificación: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hubo un error al guardar tu calificación.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String nombre = widget.appData['nombre'] ?? 'Sin nombre';
    var minimoRetiro = widget.appData['minimo_retiro'] ?? 0;
    bool ofreceReferidos = widget.appData['referidos'] ?? false;
    
    String estatusPaga = widget.appData['paga'] ?? 'Desconocido';
    String? codigoReferido = widget.appData['codigo_referido']; 
    
    List categorias = widget.appData['categorias'] ?? [];
    List metodosPago = widget.appData['metodos_pago'] ?? [];
    
    String linkApp = widget.appData['link_app'] ?? '';
    String linkVideo = widget.appData['link_video'] ?? '';
    String imagenUrl = widget.appData['imagen'] ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(nombre, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        // Usamos un Stream para escuchar los cambios en tiempo real desde Firestore
        stream: FirebaseFirestore.instance.collection('apps').doc(_appId).snapshots(),
        builder: (context, snapshot) {
          double promedioCalificacion = 0.0;
          int totalVotos = 0;

          if (snapshot.hasData && snapshot.data!.exists) {
            var data = snapshot.data!.data() as Map<String, dynamic>?;
            if (data != null) {
              promedioCalificacion = (data['calificacion_promedio'] ?? 0.0).toDouble();
              totalVotos = data['total_votos'] ?? 0;
            }
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            imagenUrl.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(14.0),
                                    child: Image.network(
                                      imagenUrl,
                                      width: 62,
                                      height: 62,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Container(
                                        width: 62, height: 62, color: Colors.grey[800],
                                        child: const Icon(Icons.broken_image, color: Colors.white54),
                                      ),
                                    ),
                                  )
                                : Container(
                                    width: 62, height: 62,
                                    decoration: BoxDecoration(color: Colors.grey[800], borderRadius: BorderRadius.circular(14.0)),
                                    child: const Icon(Icons.phone_android, size: 34, color: Colors.white),
                                  ),
                            const SizedBox(width: 14),
                            Flexible(
                              child: Text(
                                nombre,
                                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: Colors.white),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(255, 30, 30, 30),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ficha Técnica',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                            ),
                            const Divider(height: 12, color: Colors.white24),
                            
                            _buildFilaPersonalizada(
                              'Calificación:',
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star, color: Colors.amber, size: 19),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$promedioCalificacion',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  Text(
                                    ' ($totalVotos)',
                                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: List.generate(5, (index) {
                                      int estrellaNum = index + 1;
                                      bool seleccionada = _miCalificacion != null && estrellaNum <= _miCalificacion!;
                                      return InkWell(
                                        onTap: () => _calificarApp(estrellaNum, promedioCalificacion, totalVotos),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 2.5),
                                          child: Icon(
                                            seleccionada ? Icons.star : Icons.star_border,
                                            color: Colors.amberAccent,
                                            size: 24,
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                  const Text(
                                    'Califica solo después de haberla usado',
                                    style: TextStyle(color: Colors.grey, fontSize: 10, fontStyle: FontStyle.italic),
                                  ),
                                ],
                              ),
                            ),

                            _buildFilaPersonalizada(
                              'Categorías:', 
                              Text(categorias.join(', '), style: const TextStyle(color: Colors.white, fontSize: 14), textAlign: TextAlign.end)
                            ),
                            
                            _buildFilaPersonalizada(
                              '¿Paga?:', 
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10, height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: estatusPaga == 'Si' ? Colors.greenAccent : estatusPaga == 'No' ? Colors.redAccent : Colors.orangeAccent,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(estatusPaga, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 14)),
                                ],
                              ),
                            ),

                            _buildFilaPersonalizada(
                              'Mínimo retiro:', 
                              Text('\$ $minimoRetiro', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))
                            ),
                            
                            _buildFilaPersonalizada(
                              'Referidos:', 
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10, height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: ofreceReferidos ? Colors.greenAccent : Colors.redAccent,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(ofreceReferidos ? 'Sí' : 'No', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 14)),
                                ],
                              ),
                            ),

                            _buildFilaPersonalizada(
                              'Código:', 
                              (codigoReferido != null && codigoReferido.isNotEmpty)
                                  ? GestureDetector(
                                      onTap: () {
                                        Clipboard.setData(ClipboardData(text: codigoReferido));
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('¡Código "$codigoReferido" copiado! 📋'), backgroundColor: Colors.purple[700], duration: const Duration(seconds: 2)),
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Colors.purple.withOpacity(0.3),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: Colors.purpleAccent),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(codigoReferido, style: const TextStyle(color: Colors.purpleAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                                            const SizedBox(width: 4),
                                            const Icon(Icons.copy, size: 12, color: Colors.purpleAccent),
                                          ],
                                        ),
                                      ),
                                    )
                                  : const Text('No tiene', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic, fontSize: 14)),
                            ),

                            _buildFilaPersonalizada(
                              'Métodos pago:', 
                              Text(metodosPago.join(', '), style: const TextStyle(color: Colors.white, fontSize: 14), textAlign: TextAlign.end)
                            ),

                            _buildFilaPersonalizada(
                              'Comunidad:', 
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => MisRetirosScreen(filtroAppInicial: nombre),
                                    ),
                                  );
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Ver retiros',
                                      style: TextStyle(color: Colors.blueAccent[200], fontWeight: FontWeight.bold, decoration: TextDecoration.underline, fontSize: 14),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.arrow_forward_ios, size: 11, color: Colors.blueAccent),
                                  ],
                                ),
                              ),
                            ),

                            _buildFilaPersonalizada(
                              'Canal YT:', 
                              Text(
                                (widget.appData['en_canal'] ?? false) ? 'Sí' : 'No',
                                style: TextStyle(fontWeight: FontWeight.bold, color: (widget.appData['en_canal'] ?? false) ? Colors.green : Colors.redAccent, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        height: 45,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.purple[700], padding: EdgeInsets.zero),
                          onPressed: () => _lanzarUrl(context, linkApp, 'app_${_appId}'),
                          icon: const Icon(Icons.download, color: Colors.white, size: 20),
                          label: const Text('Ir a la Aplicación', style: TextStyle(color: Colors.white, fontSize: 15)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 45,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700], padding: EdgeInsets.zero),
                          onPressed: () => _lanzarUrl(context, linkVideo, 'video_${_appId}'),
                          icon: const Icon(Icons.play_arrow, color: Colors.white, size: 20),
                          label: const Text('Ver Video Explicativo (YouTube)', style: TextStyle(color: Colors.white, fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SafeArea(
                top: false,
                child: BannerAnuncioWidget(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilaPersonalizada(String titulo, Widget contenidoDerecha) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, color: Color.fromARGB(255, 99, 255, 140), fontSize: 14)),
          Flexible(child: contenidoDerecha),
        ],
      ),
    );
  }
}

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