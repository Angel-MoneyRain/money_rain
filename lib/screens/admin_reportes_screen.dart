import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminReportesScreen extends StatelessWidget {
  const AdminReportesScreen({super.key});

  // Función para ver la imagen en pantalla completa con zoom
  void _mostrarImagenCompleta(BuildContext context, Uint8List imagenBytes) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.black,
          insetPadding: const EdgeInsets.all(10),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Permite hacer zoom y mover la imagen libremente con los dedos
              InteractiveViewer(
                panEnabled: true,
                boundaryMargin: const EdgeInsets.all(20),
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.memory(
                  imagenBytes,
                  fit: BoxFit.contain, // Muestra la imagen completa sin recortar
                ),
              ),
              // Botón flotante superior para cerrar la vista
              Positioned(
                top: 10,
                right: 10,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Panel de Moderación"),
        backgroundColor: Colors.purple,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Escuchamos los reportes pendientes en tiempo real
        stream: FirebaseFirestore.instance
            .collection('reportes')
            .where('estado', isEqualTo: 'pendiente')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "¡Todo limpio por aquí! No hay reportes pendientes.",
                style: TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            );
          }

          final reportes = snapshot.data!.docs;

          return ListView.builder(
            itemCount: reportes.length,
            itemBuilder: (context, index) {
              var reporte = reportes[index];
              var reporteData = reporte.data() as Map<String, dynamic>;
              String reporteId = reporte.id;
              String retiroId = reporteData['retiroId'] ?? '';
              String reportadoPor = reporteData['reportadoPorNombre'] ?? 'Usuario';
              String autorPost = reporteData['autorDelPost'] ?? 'Desconocido';

              // Consultamos el documento del retiro para obtener la imagen Base64 y el nombre de la app
              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('retiros').doc(retiroId).get(),
                builder: (context, retiroSnapshot) {
                  if (!retiroSnapshot.hasData) {
                    return const Card(
                      child: ListTile(
                        leading: CircularProgressIndicator(),
                        title: Text("Cargando detalles del reporte..."),
                      ),
                    );
                  }

                  var retiroDoc = retiroSnapshot.data!;
                  // Si el retiro ya fue borrado previamente, el documento no existe
                  if (!retiroDoc.exists) {
                    return Card(
                      color: Colors.grey[200],
                      child: ListTile(
                        title: const Text("Comprobante ya eliminado"),
                        subtitle: Text("Reportado por: $reportadoPor"),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            // Borramos el reporte huérfano
                            await FirebaseFirestore.instance.collection('reportes').doc(reporteId).delete();
                          },
                        ),
                      ),
                    );
                  }

                  var retiroData = retiroDoc.data() as Map<String, dynamic>;
                  String base64Image = retiroData['imageBase64'] ?? '';
                  String appName = retiroData['appName'] ?? 'Aplicación';

                  Uint8List? imagenBytes;
                  try {
                    if (base64Image.isNotEmpty) {
                      imagenBytes = base64Decode(base64Image);
                    }
                  } catch (e) {
                    imagenBytes = null;
                  }

                  return Card(
                    margin: const EdgeInsets.all(10),
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "App: $appName",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Chip(
                                label: Text("Autor: $autorPost"),
                                backgroundColor: Colors.amber[100],
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text("Reportado por: $reportadoPor", style: const TextStyle(color: Colors.redAccent)),
                          const SizedBox(height: 12),

                          // Visualización de la imagen del comprobante con toque interactivo
                          Center(
                            child: imagenBytes != null
                                ? GestureDetector(
                                    onTap: () => _mostrarImagenCompleta(context, imagenBytes!),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.memory(
                                            imagenBytes,
                                            height: 200,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        // Indicador visual para que se note que se puede presionar y ampliar
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withOpacity(0.6),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.zoom_in, color: Colors.white, size: 18),
                                              SizedBox(width: 4),
                                              Text(
                                                "Toca para ver completa",
                                                style: TextStyle(color: Colors.white, fontSize: 12),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : Container(
                                    height: 150,
                                    width: double.infinity,
                                    color: Colors.grey[300],
                                    child: const Center(child: Text("Imagen no disponible")),
                                  ),
                          ),
                          const SizedBox(height: 12),

                          // Botones de acción para el administrador
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              // Botón para descartar el reporte (el comprobante es válido)
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(foregroundColor: Colors.grey[700]),
                                icon: const Icon(Icons.check),
                                label: const Text("Descartar reporte"),
                                onPressed: () async {
                                  // Marcamos el reporte como revisado/ignorado o lo borramos
                                  await FirebaseFirestore.instance.collection('reportes').doc(reporteId).delete();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text("Reporte descartado")),
                                    );
                                  }
                                },
                              ),
                              const SizedBox(width: 10),

                              // Botón para eliminar el comprobante falso/inapropiado
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                icon: const Icon(Icons.delete_forever, color: Colors.white),
                                label: const Text("Eliminar post", style: TextStyle(color: Colors.white)),
                                onPressed: () async {
                                  // 1. Borramos el comprobante de la colección 'retiros'
                                  await FirebaseFirestore.instance.collection('retiros').doc(retiroId).delete();
                                  // 2. Borramos el reporte de la colección 'reportes'
                                  await FirebaseFirestore.instance.collection('reportes').doc(reporteId).delete();

                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text("Comprobante eliminado con éxito")),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}