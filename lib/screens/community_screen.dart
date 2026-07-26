import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';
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

  @override
  void initState() {
    super.initState();
    _cargarAnuncioPremio();
  }

  void _cargarAnuncioPremio() {
    RewardedAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/5224354917', // Reemplaza con tu ID real de AdMob cuando publiques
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

  Future<void> _verAnuncioAyudaProyecto() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final userRef = FirebaseFirestore.instance.collection('usuarios').doc(currentUser.uid);

    if (_isAdLoaded && _rewardedAd != null) {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _cargarAnuncioPremio(); // Recarga el siguiente anuncio
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _cargarAnuncioPremio();
        },
      );

      _rewardedAd!.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) async {
          const int expGanada = 5; // 5 EXP por ver anuncio de apoyo

          await FirebaseFirestore.instance.runTransaction((transaction) async {
            final snapshot = await transaction.get(userRef);
            if (!snapshot.exists) return;

            int expActual = snapshot.data()?['experiencia'] ?? 0;
            int nuevaExp = expActual + expGanada;

            // 🎯 ¡Aquí está el cambio! Usamos la única fuente de verdad
            Map<String, dynamic> datosNivel = NivelUtils.obtenerProgresoNivel(nuevaExp);
            int nuevoNivel = datosNivel['nivel'];

            transaction.update(userRef, {
              'experiencia': nuevaExp,
              'level': nuevoNivel,
              'nivel': nuevoNivel,
            });
          });

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Gracias por apoyar el proyecto! Has ganado +5 de EXP ⭐'),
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
  void dispose() {
    _rewardedAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Comunidad")),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildCommunityButton(context, "Avisos", Icons.notifications, const AvisosScreen()),
          _buildCommunityButton(context, "Sorteos", Icons.card_giftcard, const SorteosScreen()),
          _buildCommunityButton(context, "Tu espacio", Icons.person, const ProfileScreen()),
          
          // Nuevo botón de Apoyo al Proyecto ubicado al final
          // Botón de Apoyo al Proyecto destacado en amarillo al final
          const SizedBox(height: 200),  //Ayuda a bajar el botón

          Card(
            margin: const EdgeInsets.only(bottom: 16),
            color: Colors.amber[100], // Fondo amarillo claro muy atractivo
            elevation: 3,
            child: ListTile(
              leading: const Icon(Icons.volunteer_activism, size: 30, color: Colors.orangeAccent),
              title: const Text(
                "Ayuda al proyecto y gana XP", 
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              subtitle: const Text(
                "Mira un anuncio para apoyar la app y recibe +5 EXP",
                style: TextStyle(color: Colors.black54),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, color: Colors.orangeAccent),
              onTap: () {
                _verAnuncioAyudaProyecto();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommunityButton(BuildContext context, String title, IconData icon, Widget destination) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        leading: Icon(icon, size: 30, color: Colors.purple[800]),
        title: Text(title, style: const TextStyle(fontSize: 18)),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => destination),
          );
        },
      ),
    );
  }
}