import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; // Importa esta librería para formatear fechas

class AvisosScreen extends StatefulWidget { // Cambia StatelessWidget a StatefulWidget
  final String? avisoIdDestino; 
  const AvisosScreen({super.key, this.avisoIdDestino});

  @override
  State<AvisosScreen> createState() => _AvisosScreenState();
}

class _AvisosScreenState extends State<AvisosScreen> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Avisos", style: TextStyle(fontWeight: FontWeight.bold, )),
        backgroundColor: Colors.purple[800],
        foregroundColor: const Color.fromARGB(255, 255, 255, 255),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Ordenamos por fecha para que el más nuevo salga primero
        stream: FirebaseFirestore.instance.collection('avisos').orderBy('fecha', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Error al cargar"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var doc = docs[index];
              var data = doc.data() as Map<String, dynamic>;
              bool esResaltado = (doc.id == widget.avisoIdDestino);
              String fechaFormateada = "Sin fecha";
              if (data['fecha'] != null) {
                DateTime fecha = (data['fecha'] as Timestamp).toDate();
                fechaFormateada = DateFormat('dd/MM/yyyy HH:mm').format(fecha);
              }
              return Card(
                color: esResaltado ? Colors.yellow[100] : null,
                elevation: 4,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.announcement, color: esResaltado ? Colors.orange : Colors.purple[700]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              data['titulo'] ?? 'Sin título',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Text(data['contenido'] ?? '', style: const TextStyle(fontSize: 15)),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Text(fechaFormateada, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}