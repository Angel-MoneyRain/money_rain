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
              stream: FirebaseFirestore.instance.collection('notificaciones').orderBy('fecha', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) return const Center(child: Text("Sin notificaciones nuevas"));

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    return _buildNotificationTile(context, data);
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

  Widget _buildNotificationTile(BuildContext context, Map<String, dynamic> data) {
  return Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: Icon(_getIconForType(data['tipo']), color: Colors.purple),
      title: Text(data['titulo'] ?? 'Nueva notificación'),
      subtitle: Text(data['mensaje'] ?? ''),
      onTap: () async {
        if (data['tipo'] == 'aviso' && data['avisoId'] != null) {
          // 1. Buscamos el aviso completo en Firestore usando el ID
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AvisosScreen(avisoIdDestino: data['avisoId']),
            ),
          );
        }
      },
    )
  );
}
}