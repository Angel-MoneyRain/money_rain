import 'package:flutter/material.dart';

class AppsInfoScreen extends StatelessWidget {
  const AppsInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Información sobre las Apps', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildInfoCard(
            titulo: 'Guía y Consideraciones',
            icon: Icons.info_outline,
            color: Colors.purple,
            children: [
              _buildBulletItem(Icons.search, 'Aquí encontrarás información de apps para ganar dinero.'),
              _buildBulletItem(Icons.description, 'Cada app tiene su ficha técnica con información general sobre estás, además cuentan con sus respectivos links de descarga y vídeos explicativos.'),
              _buildBulletItem(Icons.trending_down, 'No te harás rico ni ganarás fácil ni rápido con estás, son apps para obtener ingresos extra.'),
              _buildBulletItem(Icons.warning_amber_rounded, 'Aunque las apps tengan en su estatus si estan pagando, se debe tener en mente que algunas apps dejan de pagar de la nada y no siempre nos podemos enterar al momento, pues algunos desarrolladores no dan aviso.'),
              _buildBulletItem(Icons.live_tv, 'En los Sábados de Noticias en vivo en el canal de Youtube usualmente estamos probando nuevas apps, ahí puedes hacer recomendaciones.'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBulletItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.purple),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required String titulo,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 10),
                Text(
                  titulo,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
                ),
              ],
            ),
            const Divider(height: 24, color: Colors.black12),
            ...children,
          ],
        ),
      ),
    );
  }
}