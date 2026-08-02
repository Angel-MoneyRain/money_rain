import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:url_launcher/url_launcher.dart'; // Descomenta esto si usas url_launcher para abrir los links

class SoporteInfoScreen extends StatefulWidget {
  const SoporteInfoScreen({super.key});

  @override
  State<SoporteInfoScreen> createState() => _SoporteInfoScreenState();
}

class _SoporteInfoScreenState extends State<SoporteInfoScreen> {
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

  // Función auxiliar opcional para abrir enlaces externos
  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
     if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
       throw Exception('No se pudo lanzar $url');
     }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Soporte y Contacto', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                // 1. Tarjeta de Ayuda y Reportes
                _BuildSectionCard(
                  titulo: '¿Necesitas ayuda o reportar un error?',
                  icon: Icons.support_agent,
                  color: Colors.purple,
                  initiallyExpanded: true,
                  children: [
                    _buildBulletItem(Icons.bug_report, 'Si encuentras algún fallo técnico o problema con tus puntos, repórtalo directamente al correo electronico.'),
                    _buildBulletItem(Icons.email_outlined, 'Atención personalizada para resolver dudas sobre tus recompensas o la app.'),
                  ],
                ),
                const SizedBox(height: 12),

                // 2. Tarjeta expandible de Redes Oficiales (con texto informativo)
                _BuildSectionCard(
                  titulo: 'Redes Oficiales',
                  icon: Icons.share,
                  color: Colors.blue,
                  initiallyExpanded: false,
                  children: [
                    _buildBulletItem(Icons.live_tv, 'Síguenos en las transmisiones en vivo para enterarte de los ganadores de los sorteos, códigos de EXP, noticias y más.'),
                    _buildBulletItem(Icons.notifications, 'Entérate de las últimas actualizaciones, nuevas apps recomendadas y avisos de la comunidad.'),
                  ],
                ),
                const SizedBox(height: 30),

                // 3. Título y botones de redes sociales afuera y hasta abajo para los links
                const Center(
                  child: Text(
                    '¡Visita nuestras redes!',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildSocialIconButton(
                      icon: Icons.video_library,
                      color: Colors.red,
                      label: 'YouTube',
                      onTap: () {
                        _launchUrl('https://www.youtube.com/@MoneyRain');
                      },
                    ),
                    const SizedBox(width: 20),
                    _buildSocialIconButton(
                      icon: Icons.facebook,
                      color: Colors.blue[800]!,
                      label: 'Facebook',
                      onTap: () {
                        _launchUrl('https://www.facebook.com/MoneyRain661');
                      },
                    ),
                    const SizedBox(width: 20),
                    _buildSocialIconButton(
                      icon: Icons.camera_alt,
                      color: Colors.pink,
                      label: 'Instagram',
                      onTap: () {
                        _launchUrl('https://www.instagram.com/angelmoneyrain/');
                      },
                    ),
                    const SizedBox(width: 20),
                    _buildSocialIconButton(
                      icon: Icons.email,
                      color: Colors.orange[800]!,
                      label: 'Correo',
                      onTap: () {
                        _launchUrl('mailto:moneyrainoficial@hotmail.com');
                      },
                    ),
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

  // Widget auxiliar para cada botón circular de red social con enlace
  Widget _buildSocialIconButton({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Column(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: color.withOpacity(0.1),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w500)),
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