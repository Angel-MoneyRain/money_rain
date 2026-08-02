import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:money_rain/screens/entretenimiento/juego_culebrita_screen.dart';
import 'package:money_rain/screens/entretenimiento/juego_pacman_screen.dart';
import 'package:money_rain/screens/info/entretenimiento_info_screen.dart';
import 'juego_salto_screen.dart';

class EntretenimientoScreen extends StatelessWidget {
  const EntretenimientoScreen({super.key});

  // Función para mostrar la tabla de mejores puntajes (Leaderboard)
  void _mostrarTablaDeLideres(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.leaderboard, color: Colors.amber),
              SizedBox(width: 8),
              Text('Mejores Puntajes'),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: DefaultTabController(
              length: 3,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const TabBar(
                    labelColor: Colors.purple,
                    unselectedLabelColor: Colors.grey,
                    tabs: [
                      Tab(text: 'Dino Salto'),
                      Tab(text: 'Come y Escapa'),
                      Tab(text: 'Culebrita'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 300,
                    child: TabBarView(
                      children: [
                        _LeaderboardList(campoRecord: 'recordSalto'),
                        _LeaderboardList(campoRecord: 'recordLaberinto'),
                        _LeaderboardList(campoRecord: 'recordCulebrita'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Zona de Entretenimiento',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20), // 👈 Título en blanco
        ),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.purple[800],
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
        // 🆕 Botón de información añadido a un costado del TOP
        IconButton(
          icon: const Icon(Icons.info_outline, color: Colors.white),
          tooltip: "Información de la Zona de Entretenimiento",
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const EntretenimientoInfoScreen()),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: InkWell(
            onTap: () => _mostrarTablaDeLideres(context),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.2),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.amber, width: 1),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.emoji_events, color: Colors.amber, size: 20),
                  SizedBox(width: 4),
                  Text(
                    'TOP',
                    style: TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '¡Elige un juego, diviértete y gana EXP!',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color.fromARGB(221, 0, 136, 7)),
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
                        'Dino Salto',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color.fromARGB(255, 157, 26, 180)),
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
                        'Come y Escapa',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color.fromARGB(255, 157, 26, 180)),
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
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color.fromARGB(255, 157, 26, 180)),
                      ),
                      subtitle: const Padding(
                        padding: EdgeInsets.only(top: 6.0),
                        child: Text('Guía a la serpiente, come sin chocar y bate tu récord.', style: TextStyle(color: Colors.grey)),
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

                  // Widget del Dinosaurio Bailando con manejo de error si aún no se sube el asset
                  SizedBox(
                    height: 110,
                    child: Center(
                      child: Image.asset(
                        'assets/games/dinorain/dinoraininicio1.gif',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox.shrink(); 
                        },
                      ),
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

// Widget auxiliar para consultar y ordenar los puntajes directamente de la colección 'usuarios'
class _LeaderboardList extends StatelessWidget {
  final String campoRecord;

  const _LeaderboardList({required this.campoRecord});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      // Ordena de forma descendente tomando el campo de récord correspondiente y limita a los mejores 10
      stream: FirebaseFirestore.instance
          .collection('usuarios')
          .orderBy(campoRecord, descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('Aún no hay récords registrados.'));
        }

        var docs = snapshot.data!.docs;

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            String nombre = data['nombreUsuario'] ?? data['nombre'] ?? data['name'] ?? 'Usuario';
            int record = data[campoRecord] ?? 0;

            // Evitar mostrar usuarios con 0 puntos
            if (record <= 0) return const SizedBox.shrink();

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
              child: Row(
                children: [
                  // Posición (Puesto)
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: index == 0 ? Colors.amber : Colors.purple[100],
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: index == 0 ? Colors.white : Colors.purple[800],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // Nombre del usuario (Expanded para que abarque todo el ancho disponible posible)
                  Expanded(
                    child: Text(
                      nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Puntos con un verde suave (no tan brillante)
                  Text(
                    '$record pts',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold, 
                      color: Color(0xFF2E7D32), // Verde bosque suave (agradable a la vista)
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}