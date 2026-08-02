import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class EntretenimientoInfoScreen extends StatefulWidget {
  const EntretenimientoInfoScreen({super.key});

  @override
  State<EntretenimientoInfoScreen> createState() => _EntretenimientoInfoScreenState();
}

class _EntretenimientoInfoScreenState extends State<EntretenimientoInfoScreen> {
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
        onAdLoaded: (Ad ad) {
          setState(() {
            _isBannerLoaded = true;
          });
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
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
        title: const Text('Zona de Entretenimiento', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: const [
                _BuildSectionCard(
                  titulo: '¿Cómo funciona la Zona de Juegos?',
                  icon: Icons.videogame_asset,
                  color: Colors.purple,
                  initiallyExpanded: true,
                  children: [
                    _BulletPoint(text: 'Diviértete jugando títulos clásicos y retro como Dino Salto, Come y Escapa o Culebrita Retro.'),
                    _BulletPoint(text: 'Cada partida registra tu mejor puntuación en tiempo real en la tabla global.'),
                  ],
                ),
                SizedBox(height: 12),
                _BuildSectionCard(
                  titulo: '¿Qué se puede ganar y cómo?',
                  icon: Icons.emoji_events,
                  color: Color.fromARGB(255, 249, 188, 3),
                  children: [
                    _BulletPoint(text: 'Acumula puntos superando tus propios récords dentro de los minijuegos.'),
                    _BulletPoint(text: 'Al finalizar tu partida, puedes ver un anuncio de recompensa para reclamar Experiencia (EXP) basada en tu puntaje obtenido (Cada 100 puntos = +1 EXP).'),
                    _BulletPoint(text: 'La experiencia ganada te ayuda a subir de nivel automáticamente y desbloquear más beneficios en la app.'),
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
}

// Widgets auxiliares para mantener el diseño idéntico al de tus otras pantallas de info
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
          ...children, // <-- ¡Esta línea es la que faltaba para que aparezca la información!
        ],
      ),
    );
  }
}

class _BulletPoint extends StatelessWidget {
  final String text;
  const _BulletPoint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Expanded(child: Text(text, style: const TextStyle(color: Colors.black87, fontSize: 14))),
        ],
      ),
    );
  }
}