import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';
import 'package:url_launcher/url_launcher.dart';
import 'avisos_screen.dart';
import 'sorteos_screen.dart';
import 'profile_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;
  
  final TextEditingController _codigoController = TextEditingController();
  bool _isCanjeando = false;

  @override
  void initState() {
    super.initState();
    _cargarAnuncioPremio();
  }

  @override
  void dispose() {
    _rewardedAd?.dispose();
    _codigoController.dispose();
    super.dispose();
  }

  void _cargarAnuncioPremio() {
    RewardedAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/5224354917', 
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          setState(() {
            _rewardedAd = ad;
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (LoadAdError error) {
          setState(() {
            _rewardedAd = null;
            _isAdLoaded = false;
          });
        },
      ),
    );
  }

  Future<void> _lanzarURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo abrir el enlace: $urlString')),
        );
      }
    }
  }

  // 🆕 Lógica optimizada: Valida el código primero y lanza el anuncio antes de entregarlo
  Future<void> _canjearCodigoPromo() async {
    String codigoIngresado = _codigoController.text.trim().toUpperCase();
    if (codigoIngresado.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, ingresa un código válido.'), backgroundColor: Colors.orange),
      );
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    setState(() => _isCanjeando = true);

    try {
      // 1. Buscar el código en Firestore
      final codigoQuery = await FirebaseFirestore.instance
          .collection('codigos_promo')
          .where('codigo', isEqualTo: codigoIngresado)
          .limit(1)
          .get();

      if (codigoQuery.docs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ El código ingresado no existe.'), backgroundColor: Colors.red),
          );
        }
        setState(() => _isCanjeando = false);
        return;
      }

      final codigoDoc = codigoQuery.docs.first;
      final dataCodigo = codigoDoc.data();

      // 2. Validar si está activo
      bool activo = dataCodigo['activo'] ?? false;
      if (!activo) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('⚠️ Este código ya ha expirado o está inactivo.'), backgroundColor: Colors.orange),
          );
        }
        setState(() => _isCanjeando = false);
        return;
      }

      // 3. Validar fecha de expiración opcional
      if (dataCodigo.containsKey('fechaExpiracion') && dataCodigo['fechaExpiracion'] != null) {
        Timestamp fechaExp = dataCodigo['fechaExpiracion'];
        if (DateTime.now().isAfter(fechaExp.toDate())) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('⏰ Lo siento, este código ha caducado.'), backgroundColor: Colors.red),
            );
          }
          setState(() => _isCanjeando = false);
          return;
        }
      }

      // 4. Validar si el usuario ya usó este código
      final canjeRef = codigoDoc.reference.collection('usuarios_que_canjearon').doc(currentUser.uid);
      final canjeSnapshot = await canjeRef.get();

      if (canjeSnapshot.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ℹ️ Ya has canjeado este código anteriormente.'), backgroundColor: Colors.blue),
          );
        }
        setState(() => _isCanjeando = false);
        return;
      }

      int expPremio = dataCodigo['experienciaOtorgada'] ?? 10;
      final userRef = FirebaseFirestore.instance.collection('usuarios').doc(currentUser.uid);

      // 5. Mostrar el Anuncio Recompensado antes de otorgar el premio
      if (_isAdLoaded && _rewardedAd != null) {
        _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
          onAdDismissedFullScreenContent: (ad) {
            ad.dispose();
            _cargarAnuncioPremio();
            setState(() => _isCanjeando = false);
          },
          onAdFailedToShowFullScreenContent: (ad, error) {
            ad.dispose();
            _cargarAnuncioPremio();
            setState(() => _isCanjeando = false);
          },
        );

        _rewardedAd!.show(
          onUserEarnedReward: (AdWithoutView ad, RewardItem reward) async {
            // Se ejecuta cuando el usuario termina de ver el anuncio con éxito
            await FirebaseFirestore.instance.runTransaction((transaction) async {
              final userSnapshot = await transaction.get(userRef);
              if (!userSnapshot.exists) return;

              int expActual = userSnapshot.data()?['experiencia'] ?? 0;
              int nuevaExp = expActual + expPremio;

              Map<String, dynamic> datosNivel = NivelUtils.obtenerProgresoNivel(nuevaExp);
              int nuevoNivel = datosNivel['nivel'];

              transaction.update(userRef, {
                'experiencia': nuevaExp,
                'level': nuevoNivel,
                'nivel': nuevoNivel,
                'anunciosVistosTotal': FieldValue.increment(1), 
              });

              // Registrar que este usuario ya usó el código
              transaction.set(canjeRef, {'fechaCanje': FieldValue.serverTimestamp()});
            });

            _codigoController.clear();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('🎉 ¡Código canjeado con éxito! +$expPremio EXP ⭐'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          },
        );
        _rewardedAd = null;
        _isAdLoaded = false;
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('El anuncio se está cargando, intenta de nuevo en unos segundos.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        _cargarAnuncioPremio();
        setState(() => _isCanjeando = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al canjear: $e'), backgroundColor: Colors.red),
        );
      }
      setState(() => _isCanjeando = false);
    }
  }

  Future<void> _verAnuncioGanarExp(BuildContext context) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final userRef = FirebaseFirestore.instance.collection('usuarios').doc(currentUser.uid);

    final docSnapshot = await userRef.get();
    if (docSnapshot.exists) {
      final data = docSnapshot.data() as Map<String, dynamic>;
      if (data.containsKey('ultimoAnuncioExp')) {
        Timestamp ultimoTiempo = data['ultimoAnuncioExp'];
        DateTime ultimaFecha = ultimoTiempo.toDate();
        DateTime tiempoDisponibilidad = ultimaFecha.add(const Duration(hours: 1));
        DateTime ahora = DateTime.now();

        if (ahora.isBefore(tiempoDisponibilidad)) {
          Duration diferencia = tiempoDisponibilidad.difference(ahora);
          int minutosFaltantes = diferencia.inMinutes;
          int segundosFaltantes = diferencia.inSeconds % 60;

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Faltan $minutosFaltantes min y $segundosFaltantes seg para ver el siguiente anuncio.'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return; 
        }
      }
    }

    if (_isAdLoaded && _rewardedAd != null) {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _cargarAnuncioPremio(); 
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _cargarAnuncioPremio();
        },
      );

      _rewardedAd!.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) async {
          const int expGanada = 5; 

          await FirebaseFirestore.instance.runTransaction((transaction) async {
            final snapshot = await transaction.get(userRef);
            if (!snapshot.exists) return;

            int expActual = snapshot.data()?['experiencia'] ?? 0;
            int nuevaExp = expActual + expGanada;

            Map<String, dynamic> datosNivel = NivelUtils.obtenerProgresoNivel(nuevaExp);
            int nuevoNivel = datosNivel['nivel'];

            transaction.update(userRef, {
              'experiencia': nuevaExp,
              'level': nuevoNivel,
              'nivel': nuevoNivel,
              'ultimoAnuncioExp': FieldValue.serverTimestamp(), 
              'anunciosVistosTotal': FieldValue.increment(1),
            });
          });

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Has ganado +5 de EXP ⭐!'),
              backgroundColor: Colors.green,
            ),
          );
        },
      );
      _rewardedAd = null;
      _isAdLoaded = false;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El anuncio se está cargando, intenta de nuevo en unos segundos.'),
          backgroundColor: Colors.red,
        ),
      );
      _cargarAnuncioPremio();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Comunidad")),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        children: [
          // 🎨 Tarjetas principales con iconos coloridos y tipografía más suave
          _buildCommunityButton(context, "Avisos", Icons.notifications_rounded, Colors.orangeAccent, const AvisosScreen()),
          _buildCommunityButton(context, "Sorteos", Icons.card_giftcard_rounded, Colors.pinkAccent, const SorteosScreen()),
          _buildCommunityButton(context, "Tu espacio", Icons.person_rounded, Colors.deepPurpleAccent, const ProfileScreen()),
          
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.redeem, color: Colors.purple, size: 22),
                      SizedBox(width: 8),
                      Text(
                        "Canjear Código de EXP",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.purple),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _codigoController,
                          textCapitalization: TextCapitalization.characters,
                          style: const TextStyle(fontSize: 14),
                          decoration: InputDecoration(
                            hintText: "Escribe tu código aquí",
                            hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 38,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple[800],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _isCanjeando ? null : _canjearCodigoPromo,
                          child: _isCanjeando
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text("Canjear", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),  

          const Center(
            child: Text(
              "¡Síguenos en nuestras redes!",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSocialButton(
                icon: Icons.video_library_rounded,
                color: Colors.red,
                label: "YouTube",
                onPressed: () => _lanzarURL("https://www.youtube.com/@MoneyRain"),
              ),
              const SizedBox(width: 20),
              _buildSocialButton(
                icon: Icons.facebook,
                color: Colors.blue[800]!,
                label: "Facebook",
                onPressed: () => _lanzarURL("https://www.facebook.com/MoneyRain661"),
              ),
              const SizedBox(width: 20),
              _buildSocialButton(
                icon: Icons.camera_alt_rounded,
                color: Colors.purple,
                label: "Instagram",
                onPressed: () => _lanzarURL("https://www.instagram.com/angelmoneyrain/"),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Card(
            margin: const EdgeInsets.only(bottom: 10),
            color: Colors.amber[100], 
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.star_rounded, size: 24, color: Colors.orangeAccent),
              ),
              title: const Text(
                "Gana EXP", 
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
              ),
              subtitle: const Text(
                "Mira un anuncio y gana +5 EXP",
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 15, color: Colors.orangeAccent),
              onTap: () {
                _verAnuncioGanarExp(context);
              },
            ),
          ),
        ],
      ),
    );
  }

  // 🛠️ Widget actualizado para las tarjetas principales con fondo circular y letras estilizadas
  Widget _buildCommunityButton(BuildContext context, String title, IconData icon, Color color, Widget destination) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.only(bottom: 14), 
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 24, color: color), 
        ),
        title: Text(
          title, 
          style: TextStyle(
            fontSize: 16, 
            fontWeight: FontWeight.w600, // 👈 Letras más estilizadas y menos gruesas
            color: Colors.grey.shade800,
          ),
        ), 
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => destination),
          );
        },
      ),
    );
  }

  Widget _buildSocialButton({required IconData icon, required Color color, required String label, required VoidCallback onPressed}) {
    return Column(
      children: [
        InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.all(11), 
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 1.5),
            ),
            child: Icon(icon, color: color, size: 26), 
          ),
        ),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }
}