import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class ComunidadInfoScreen extends StatefulWidget {
  const ComunidadInfoScreen({super.key});

  @override
  State<ComunidadInfoScreen> createState() => _ComunidadInfoScreenState();
}

class _ComunidadInfoScreenState extends State<ComunidadInfoScreen> {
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
        title: const Text('Comunidad Verificada', style: TextStyle(color: Colors.white)),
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
                  titulo: '¿Qué es la Comunidad Verificada?',
                  icon: Icons.public,
                  color: Colors.purple,
                  initiallyExpanded: true,
                  children: const [
                    _BulletPoint(text: 'Un espacio donde los usuarios comparten sus comprobantes de pago reales obtenidos a través de las aplicaciones recomendadas.'),
                    _BulletPoint(text: 'Puedes filtrar los comprobantes por aplicación específica o buscar por usuario para verificar la veracidad.'),
                  ],
                ),
                const SizedBox(height: 12),
                _BuildSectionCard(
                  titulo: 'Normas y Dinámica de Participación',
                  icon: Icons.verified_user,
                  color: Colors.green,
                  children: const [
                    _BulletPoint(text: 'Debes alcanzar el Nivel 1 o superior para comenzar a subir tus propios comprobantes de pago.'),
                    _BulletPoint(text: 'Existe un límite diario de publicaciones basado estrictamente en tu nivel actual para mantener orden.'),
                    _BulletPoint(text: 'Solo se permiten comprobantes de pago reales.'),
                    _BulletPoint(text: 'Esta permitido editar las imagenes solo para poner tu código de referido si es que tienes uno.'),
                    _BulletPoint(text: 'Contamos con un sistema de reportes activo para cuidar la integridad y seguridad de toda la comunidad.'),
                    _BulletPoint(text: 'Puedes interactuar dando "Me gusta" o "No me gusta" a las publicaciones de otros miembros.'),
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

// ==========================================
// Widgets auxiliares locales para la vista
// ==========================================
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