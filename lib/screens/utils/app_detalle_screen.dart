import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/comunidad/mis_retiros_screen.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart'; 
import 'package:url_launcher/url_launcher.dart';

class AppDetalleScreen extends StatelessWidget {
  final Map<String, dynamic> appData;

  const AppDetalleScreen({super.key, required this.appData});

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

  @override
  Widget build(BuildContext context) {
    String nombre = appData['nombre'] ?? 'Sin nombre';
    var minimoRetiro = appData['minimo_retiro'] ?? 0;
    bool ofreceReferidos = appData['referidos'] ?? false;
    
    String estatusPaga = appData['paga'] ?? 'Desconocido';
    String? codigoReferido = appData['codigo_referido']; 
    
    List categorias = appData['categorias'] ?? [];
    List metodosPago = appData['metodos_pago'] ?? [];
    
    String linkApp = appData['link_app'] ?? '';
    String linkVideo = appData['link_video'] ?? '';
    String imagenUrl = appData['imagen'] ?? '';

    String idUnico = nombre.replaceAll(RegExp(r'\s+'), '_').toLowerCase();

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(nombre, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo y nombre con su tamaño original y generoso
                  Center(
                    child: Column(
                      children: [
                        imagenUrl.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(16.0),
                                child: Image.network(
                                  imagenUrl,
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: 80,
                                      height: 80,
                                      color: const Color.fromARGB(255, 66, 66, 66),
                                      child: const Icon(Icons.broken_image, color: Colors.white54),
                                    );
                                  },
                                ),
                              )
                            : Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: const Color.fromARGB(255, 66, 66, 66),
                                  borderRadius: BorderRadius.circular(16.0),
                                ),
                                child: const Icon(Icons.phone_android, size: 40, color: Colors.white),
                              ),
                        const SizedBox(height: 12),
                        Text(
                          nombre,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Contenedor de la Ficha Técnica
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
                        const Divider(height: 14, color: Colors.white24),
                        
                        // 1. Categorías
                        _buildFilaPersonalizada(
                          'Categorías:', 
                          Text(categorias.join(', '), style: const TextStyle(color: Colors.white), textAlign: TextAlign.end)
                        ),
                        
                        // 2. ¿Paga?
                        _buildFilaPersonalizada(
                          '¿Paga?:', 
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: estatusPaga == 'Si' 
                                      ? Colors.greenAccent 
                                      : estatusPaga == 'No' 
                                          ? Colors.redAccent 
                                          : Colors.orangeAccent,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(estatusPaga, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),

                        // 3. Mínimo de retiro
                        _buildFilaPersonalizada(
                          'Mínimo de retiro:', 
                          Text('\$ $minimoRetiro', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                        ),
                        
                        // 4. Ofrece referidos
                        _buildFilaPersonalizada(
                          'Ofrece referidos:', 
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: ofreceReferidos ? Colors.greenAccent : Colors.redAccent,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                ofreceReferidos ? 'Sí' : 'No', 
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)
                              ),
                            ],
                          ),
                        ),

                        // 5. Código de referido
                        _buildFilaPersonalizada(
                          'Código de referido:', 
                          (codigoReferido != null && codigoReferido.isNotEmpty)
                              ? GestureDetector(
                                  onTap: () {
                                    Clipboard.setData(ClipboardData(text: codigoReferido));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('¡Código "$codigoReferido" copiado! 📋'),
                                        backgroundColor: Colors.purple[700],
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.purple.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: Colors.purpleAccent),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(codigoReferido, style: const TextStyle(color: Colors.purpleAccent, fontWeight: FontWeight.bold)),
                                        const SizedBox(width: 5),
                                        const Icon(Icons.copy, size: 13, color: Colors.purpleAccent),
                                      ],
                                    ),
                                  ),
                                )
                              : const Text('No tiene', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
                        ),

                        // 6. Métodos de pago
                        _buildFilaPersonalizada(
                          'Métodos de pago:', 
                          Text(metodosPago.join(', '), style: const TextStyle(color: Colors.white), textAlign: TextAlign.end)
                        ),

                        // 7. Pruebas de pago
                        _buildFilaPersonalizada(
                          'Pruebas de pago:', 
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
                                  'Ver comunidad',
                                  style: TextStyle(
                                    color: Colors.blueAccent[200],
                                    fontWeight: FontWeight.bold,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.arrow_forward_ios, size: 11, color: Colors.blueAccent),
                              ],
                            ),
                          ),
                        ),

                        // 8. En el canal
                        _buildFilaPersonalizada(
                          'En el canal de YT MoneyRain:', 
                          Text(
                            (appData['en_canal'] ?? false) ? 'Sí' : 'No',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: (appData['en_canal'] ?? false) ? Colors.green : Colors.redAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Botones de acción compactos (altura de 44)
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple[700],
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => _lanzarUrl(context, linkApp, 'app_$idUnico'),
                      icon: const Icon(Icons.download, color: Colors.white, size: 20),
                      label: const Text('Ir a la Aplicación', style: TextStyle(color: Colors.white, fontSize: 15)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[700],
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => _lanzarUrl(context, linkVideo, 'video_$idUnico'),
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
      ),
    );
  }

  Widget _buildFilaPersonalizada(String titulo, Widget contenidoDerecha) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, color: Color.fromARGB(255, 99, 255, 140))),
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
        onAdLoaded: (ad) {
          setState(() {
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          ad.dispose();
        },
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
    return const SizedBox(
      height: 50,
      child: Center(
        child: Text(
          'Cargando anuncio...',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ),
    );
  }
}