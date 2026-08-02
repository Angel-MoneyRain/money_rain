import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class SorteosInfoScreen extends StatefulWidget {
  const SorteosInfoScreen({super.key});

  @override
  State<SorteosInfoScreen> createState() => _SorteosInfoScreenState();
}

class _SorteosInfoScreenState extends State<SorteosInfoScreen> {
  late BannerAd _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111',
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) => setState(() => _isBannerLoaded = true),
        onAdFailedToLoad: (Ad ad, error) {
          ad.dispose();
          debugPrint('Error al cargar banner: $error');
        },
      ),
    );
    _bannerAd.load();
  }

  @override
  void dispose() {
    _bannerAd.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Información de Sorteos', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _BuildSectionCard(
                  titulo: 'Información importante sobre los Sorteos',
                  icon: Icons.info_outline,
                  color: Colors.purple,
                  initiallyExpanded: true,
                  children: [
                    _buildBulletItem(Icons.event, 'Los sorteos son todos los sábados en los en vivos del canal.'),
                    _buildBulletItem(Icons.refresh, 'Los boletos acumulados se reinician cada domingo.'),
                    _buildBulletItem(Icons.notifications_active, 'Tienes 1 semana para reclamar tu premio si ganas (revisa tus notificaciones).'),
                    _buildBulletItem(Icons.people, 'A más usuarios participantes, más sorteos se realizarán en los en vivo.'),
                    _buildBulletItem(Icons.local_activity, '¡Más boletos significan más probabilidades de ganar. Mucha suerte!'),
                  ],
                ),
              ],
            ),
          ),
          SafeArea(
            child: Container(
              height: 50,
              width: double.infinity,
              color: Colors.black12,
              child: _isBannerLoaded
                  ? SizedBox(
                      height: _bannerAd.size.height.toDouble(),
                      width: _bannerAd.size.width.toDouble(),
                      child: AdWidget(ad: _bannerAd),
                    )
                  : const Center(child: Text("Cargando anuncio...", style: TextStyle(fontSize: 12, color: Colors.grey))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.purple),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget auxiliar de tarjeta
class _BuildSectionCard extends StatelessWidget {
  final String titulo;
  final IconData icon;
  final Color color;
  final List<Widget> children;
  final bool initiallyExpanded;

  const _BuildSectionCard({
    required this.titulo,
    required this.icon,
    required this.color,
    required this.children,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: Icon(icon, color: color),
        title: Text(titulo, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        iconColor: color,
        collapsedIconColor: color,
        childrenPadding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
        children: [
          const Divider(height: 1, color: Colors.black12),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}