import 'package:flutter/material.dart';
import 'package:money_rain/screens/info/SoporteInfoScreen.dart';
import 'package:money_rain/screens/info/apps_info_screen.dart'; // Importa la nueva pantalla
import 'package:money_rain/screens/info/comunidad_info_screen.dart';
import 'package:money_rain/screens/info/entretenimiento_info_screen.dart';
import 'package:money_rain/screens/info/nivel_info_screen.dart';
import 'package:money_rain/screens/info/sorteos_info_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class SobreLaAppScreen extends StatelessWidget {
  const SobreLaAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sobre la App',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.purple[800],
        automaticallyImplyLeading: false, 
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 10),
            
            // Logo o Icono principal desde Assets (Ajusta la ruta según tu estructura)
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/logos/MoneyRainLogo2.jpeg', // Cambia esta ruta por la de tu imagen en assets
                height: 90,
                width: 90,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback por si la ruta no coincide aún
                  return CircleAvatar(
                    radius: 45,
                    backgroundColor: Colors.purple[100],
                    child: const Icon(Icons.monetization_on, size: 50, color: Colors.purple),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            
            // Nombre y Versión
            const Text(
              'MoneyRain',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.purple,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Versión 1.0.0',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 15),

            // Tarjeta de Descripción General (Retráctil / Expandible)
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                initiallyExpanded: false, // Inicia cerrada para ahorrar espacio
                leading: const Icon(Icons.info_outline, color: Colors.purple),
                title: const Text(
                  '¿De qué trata la aplicación?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple,
                  ),
                ),
                iconColor: Colors.purple,
                collapsedIconColor: Colors.purple,
                childrenPadding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
                children: const [
                  Divider(height: 1, color: Colors.black12),
                  SizedBox(height: 12),
                  Text(
                    'MoneyRain es una plataforma diseñada para que descubras las mejores aplicaciones para generar ingresos extras, participes en dinámicas y sorteos semanales, y te diviertas jugando. ¡Todo en un mismo lugar y de forma completamente transparente!',
                    style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Secciones informativas tipo lista / tarjetas
            
            // 1. Nueva Tarjeta: Información sobre las Apps
            ListTile(
              leading: const Icon(Icons.phone_android, color: Colors.teal),
              title: const Text('Información sobre las Apps'),
              subtitle: const Text('Guía, consideraciones y fichas técnicas...'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AppsInfoScreen()),
                );
              },
            ),

            // 2. Tarjeta de Sorteos y Premios
            ListTile(
              leading: const Icon(Icons.card_giftcard, color: Colors.purple),
              title: const Text('Sorteos y Premios'),
              subtitle: const Text('Información importante sobre los sorteos semanales...'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SorteosInfoScreen()),
                );
              },
            ),

            // 3. Tarjeta de Niveles y su Dinámica
            ListTile(
              leading: const Icon(Icons.trending_up, color: Colors.orange),
              title: const Text('Niveles y Beneficios'),
              subtitle: const Text('Conoce cómo subir de experiencia y sus recompensas'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const NivelInfoScreen()),
                );
              },
            ),

            // 4. Tarjeta de Comunidad Verificada
            ListTile(
              leading: const Icon(Icons.public, color: Colors.blue),
              title: const Text('Comunidad Verificada'),
              subtitle: const Text('Comparte y revisa comprobantes de pago reales'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ComunidadInfoScreen()),
                );
              },
            ),

            // 5. Tarjeta de Zona de Entretenimiento
            ListTile(
              leading: const Icon(Icons.videogame_asset, color: Colors.green),
              title: const Text('Zona de Entretenimiento'),
              subtitle: const Text('Juega, compite en el TOP y gana EXP'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const EntretenimientoInfoScreen()),
                );
              },
            ),

            // 6. Soporte y Contacto
            ListTile(
              leading: const Icon(Icons.help_outline, color: Colors.blue),
              title: const Text('Soporte y Contacto'),
              subtitle: const Text('Canales de ayuda oficial y redes sociales'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SoporteInfoScreen()),
                );
              },
            ),

            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: Colors.purple),
              title: const Text('Política de Privacidad'),
              subtitle: const Text('Consulta cómo protegemos tus datos'),
              trailing: const Icon(Icons.open_in_new, size: 16),
              onTap: () async {
                final Uri url = Uri.parse('https://angel-moneyrain.github.io/moneyrain-privacy/');
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                }
              },
            ),

            const SizedBox(height: 30),
            
            // Pie de página o créditos
            const Text(
              'Desarrollado con pasión para la comunidad.\n© 2026 Money Rain.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}