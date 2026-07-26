import 'package:flutter/material.dart';
import 'package:money_rain/screens/juego_culebrita_screen.dart';
import 'package:money_rain/screens/juego_pacman_screen.dart';
import 'juego_salto_screen.dart';

class EntretenimientoScreen extends StatelessWidget {
  const EntretenimientoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zona de Entretenimiento'),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.purple[800],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '¡Elige un juego, diviértete y gana recompensas!',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView(
                children: [
                  // Tarjeta 1: Salto Veloz
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.amber.withOpacity(0.2),
                        child: const Icon(Icons.directions_run, size: 32, color: Colors.amber),
                      ),
                      title: const Text(
                        'Salto Veloz',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Padding(
                        padding: EdgeInsets.only(top: 6.0),
                        child: Text('Salta los obstáculos y obtén la mayor puntuación.', style: TextStyle(color: Colors.grey)),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const JuegoSaltoScreen()),
                        );
                      },
                    ),
                  ),

                  // Tarjeta 2: Laberinto Retro
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.indigo.withOpacity(0.2),
                        child: const Icon(Icons.videogame_asset, size: 32, color: Colors.indigo),
                      ),
                      title: const Text(
                        'Laberinto Retro',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Padding(
                        padding: EdgeInsets.only(top: 6.0),
                        child: Text('Recolecta los puntos y escapa del fantasma.', style: TextStyle(color: Colors.grey)),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const JuegoPacmanScreen()),
                        );
                      },
                    ),
                  ),

                  // Tarjeta 3: Culebrita Retro
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.green.withOpacity(0.2),
                        child: const Icon(Icons.electric_bolt, size: 32, color: Colors.greenAccent),
                      ),
                      title: const Text(
                        'Culebrita Retro',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6.0),
                        child: const Text('Guía a la serpiente, come sin chocar y bate tu récord.', style: TextStyle(color: Colors.grey)),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const JuegoCulebritaScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}