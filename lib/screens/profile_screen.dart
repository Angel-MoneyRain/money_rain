import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Perfil")),
      body: StreamBuilder<QuerySnapshot>(
        // Escuchamos la colección 'avisos' en Firestore
        stream: FirebaseFirestore.instance.collection('avisos').orderBy('fecha', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          
          final avisos = snapshot.data!.docs;

          if (avisos.isEmpty) {
            return const Center(child: Text("No hay avisos por el momento."));
          }

          return ListView.builder(
            itemCount: avisos.length,
            itemBuilder: (context, index) {
              var aviso = avisos[index];
              return Card(
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  title: Text(aviso['titulo']),
                  subtitle: Text(aviso['contenido']),
                  leading: const Icon(Icons.notifications_active, color: Colors.amber),
                ),
              );
            },
          );
        },
      ),
    );
  }
}