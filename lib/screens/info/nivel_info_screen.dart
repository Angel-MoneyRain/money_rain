import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class NivelInfoScreen extends StatefulWidget {
  const NivelInfoScreen({super.key});

  @override
  State<NivelInfoScreen> createState() => _NivelInfoScreenState();
}

class _NivelInfoScreenState extends State<NivelInfoScreen> {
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
          debugPrint('El banner de nivel info falló al cargar: $error');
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
        title: const Text('Sistema de Niveles y Beneficios', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 24.0),
              children: [
                // Sección: ¿Por qué subir de nivel? (Abierta por defecto o todas cerradas para máxima limpieza)
                _BuildSectionCard(
                  titulo: '¿Por qué subir de nivel?',
                  icon: Icons.trending_up,
                  color: Colors.purple,
                  initiallyExpanded: true, // La primera abierta para que el usuario sepa que se pueden expandir
                  children: const [
                    _BulletPoint(text: 'Oportunidad de participar en más SORTEOS'),
                    _BulletPoint(text: 'Puedes subir más pruebas de pago'),
                    _BulletPoint(text: 'Nuevos Avatar y Banner para personalizar tu perfil'),
                    _BulletPoint(text: 'Puedes cambiar nombre de Usuario'),
                    _BulletPoint(text: 'Y más beneficios próximamente'),
                  ],
                ),
                const SizedBox(height: 12),

                // Sección: ¿Cómo subo de nivel?
                _BuildSectionCard(
                  titulo: '¿Cómo subo de nivel?',
                  icon: Icons.bolt,
                  color: const Color.fromARGB(255, 246, 147, 0),
                  children: const [
                    _ActionRow(actionText: 'Check in diario', expText: '+20 exp'),
                    _ActionRow(actionText: 'Ver anuncio c/hora', expText: '+5 exp'),
                    _ActionRow(actionText: 'Subir prueba de pago', expText: '+50 exp'),
                    _ActionRow(actionText: 'Entrar al link de la app (Ficha técnica)', expText: '+1 exp'),
                    _ActionRow(actionText: 'Entrar al link de YT (Ficha técnica)', expText: '+1 exp'),
                    _ActionRow(actionText: 'Cada 100 puntos en minijuegos', expText: '+1 exp'),
                    _ActionRow(actionText: 'Ingresando Códigos de EXP: Los consigues en los vídeos/en vivos del canal, en redes sociales y más)', expText: 'Aleatorio'),
                  ],
                ),
                const SizedBox(height: 12),

                // Sección: Beneficios por Nivel
                _BuildSectionCard(
                  titulo: '¿Qué beneficios obtengo en cada nivel?',
                  icon: Icons.star,
                  color: const Color.fromARGB(255, 0, 188, 28),
                  children: const [
                    _NivelItem(
                      nivel: 'Nivel 0', 
                      beneficios: [
                        'Puedes participar en el Sorteo semanal de 1 Dólar a Paypal',
                        'Uso general de la App'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 1', 
                      beneficios: [
                        'Puedes subir 1 comprobante de pago al día',
                        'Desbloquea Avatars y Banners de perfil',
                        'Más los beneficios anteriores'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 2', 
                      beneficios: [
                        '1 Cambio extra de nombre de usuario',
                        'Más los beneficios anteriores'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 3', 
                      beneficios: [
                        'Puedes participar en el Sorteo semanal de 2 Dólares a Paypal',
                        'Puedes subir 2 comprobantes de pago al día',
                        'Más los beneficios anteriores'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 4', 
                      beneficios: [
                        'Desbloquea nuevos Avatars y Banners de perfil',
                        '1 Cambio extra de nombre de usuario',
                        'Más los beneficios anteriores'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 5', 
                      beneficios: [
                        'Puedes subir 3 comprobantes de pago al día',
                        'Más los beneficios anteriores'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 6', 
                      beneficios: [
                        '1 Cambio extra de nombre de usuario',
                        'Más los beneficios anteriores'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 7', 
                      beneficios: [
                        'Puedes participar en el Sorteo semanal de 3 Dólares a Paypal',
                        'Puedes subir 4 comprobantes de pago al día',
                        'Más los beneficios anteriores'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 8', 
                      beneficios: [
                        '1 Cambio extra de nombre de usuario',
                        'Desbloquea nuevos Avatars y Banners de perfil',
                        'Más los beneficios anteriores'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 9', 
                      beneficios: [
                        'Puedes subir 4 comprobantes de pago al día',
                        'Más los beneficios anteriores'
                      ],
                    ),
                    _NivelItem(
                      nivel: 'Nivel 10', 
                      beneficios: [
                        'Puedes subir comprobantes de pago ilimitados al día',
                        'Puedes participar en el Sorteo semanal de 3 Dólares a Paypal',
                        'Más los beneficios anteriores'
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Sección: Experiencia requerida por Nivel
                _BuildSectionCard(
                  titulo: 'Experiencia requerida por Nivel',
                  icon: Icons.military_tech,
                  color: Colors.blueAccent,
                  children: const [
                    _ActionRow(actionText: 'Nivel 0 → Nivel 1', expText: '50 EXP'),
                    _ActionRow(actionText: 'Nivel 1 → Nivel 2', expText: '150 EXP'),
                    _ActionRow(actionText: 'Nivel 2 → Nivel 3', expText: '350 EXP'),
                    _ActionRow(actionText: 'Nivel 3 → Nivel 4', expText: '800 EXP'),
                    _ActionRow(actionText: 'Nivel 4 → Nivel 5', expText: '1,800 EXP'),
                    _ActionRow(actionText: 'Nivel 5 → Nivel 6', expText: '3,500 EXP'),
                    _ActionRow(actionText: 'Nivel 6 → Nivel 7', expText: '7,000 EXP'),
                    _ActionRow(actionText: 'Nivel 7 → Nivel 8', expText: '15,000 EXP'),
                    _ActionRow(actionText: 'Nivel 8 → Nivel 9', expText: '35,000 EXP'),
                    _ActionRow(actionText: 'Nivel 9 → Nivel 10', expText: '70,000 EXP'),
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
                  : const Center(
                      child: Text(
                        "Cargando anuncio...",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget auxiliar rediseñado con ExpansionTile para hacerlo retráctil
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
      clipBehavior: Clip.antiAlias, // Asegura que el contenido respete los bordes al expandir
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent), // Quita las líneas divisorias por defecto del ExpansionTile
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          leading: Icon(icon, color: color),
          title: Text(
            titulo,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          iconColor: color,
          collapsedIconColor: color,
          childrenPadding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
          children: [
            const Divider(height: 1, color: Colors.black12),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

// Mantenemos la función de compatibilidad por si acaso
Widget _buildSectionCard({
  required String titulo,
  required IconData icon,
  required Color color,
  required List<Widget> children,
}) {
  return _BuildSectionCard(titulo: titulo, icon: icon, color: color, children: children);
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
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.black87, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final String actionText;
  final String expText;

  const _ActionRow({required this.actionText, required this.expText});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Expanded(
            child: Text(
              actionText,
              style: const TextStyle(color: Colors.black87, fontSize: 14),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            expText,
            style: const TextStyle(
              color: Colors.orange, 
              fontWeight: FontWeight.bold, 
              fontSize: 14
            ),
          ),
        ],
      ),
    );
  }
}

class _NivelItem extends StatelessWidget {
  final String nivel;
  final List<String> beneficios;

  const _NivelItem({required this.nivel, required this.beneficios});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            nivel,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.purple,
            ),
          ),
          const SizedBox(height: 4),
          ...beneficios.map((b) => Padding(
                padding: const EdgeInsets.only(left: 12.0, bottom: 4.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('- ', style: TextStyle(color: Colors.grey)),
                    Expanded(
                      child: Text(
                        b,
                        style: const TextStyle(color: Colors.black87, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}