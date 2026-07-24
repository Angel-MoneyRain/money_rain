import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'avisos_screen.dart';

class NotificationsPanel extends StatelessWidget {
  const NotificationsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Text("Notificaciones", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Divider(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // Escuchamos la colección 'notificaciones'
              stream: FirebaseFirestore.instance.collection('notificaciones').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                final docs = snapshot.data!.docs;
                print("DEBUG: Se encontraron ${docs.length} documentos."); // <--- AGREGA ESTO
                if (docs.isEmpty) return const Center(child: Text("Sin notificaciones nuevas"));

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var doc = docs[index]; // Obtenemos el documento completo
                    var data = doc.data() as Map<String, dynamic>;
                    var id = doc.id; // ¡Este es el ID necesario!
                    return _buildNotificationTile(context, data, id);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Helper para cambiar el ícono según el tipo
  IconData _getIconForType(String? type) {
    switch (type) {
      case 'sorteo': return Icons.card_giftcard;
      case 'nivel': return Icons.stars;
      default: return Icons.notifications;
    }
  }

  Widget _buildNotificationTile(BuildContext context, Map<String, dynamic> data, String id) {

    bool esNoLeido = data['leido'] == false || data['leido'] == null;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      // APLICAMOS EL COLOR DE RESALTADO AQUÍ:
      color: esNoLeido ? Colors.blue[50] : Colors.white,
      child: ListTile(
        leading: Stack(
          alignment: Alignment.topRight,
          children: [
            Icon(_getIconForType(data['tipo']), color: Colors.purple),
            // Usamos la variable 'esLeido' para el punto rojo
            if (esNoLeido)
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        title: Text(
          data['titulo'] ?? 'Nueva notificación',
          style: TextStyle(fontWeight: esNoLeido ? FontWeight.bold : FontWeight.normal),
        ),
        subtitle: Text(data['mensaje'] ?? ''),
        onTap: () async {
          // Marcamos como leído
          await FirebaseFirestore.instance.collection('notificaciones')
            .doc(id)
            .update({'leido': true});

          if (data['tipo'] == 'aviso' && data['avisoId'] != null) {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AvisosScreen(avisoIdDestino: data['avisoId']),
              ),
            );
          }
        },
      ),
    );
  }
}