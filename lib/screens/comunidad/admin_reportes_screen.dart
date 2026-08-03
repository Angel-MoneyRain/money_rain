import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminReportesScreen extends StatefulWidget {
  const AdminReportesScreen({super.key});

  @override
  State<AdminReportesScreen> createState() => _AdminReportesScreenState();
}

class _AdminReportesScreenState extends State<AdminReportesScreen> {
  int _currentIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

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
              InteractiveViewer(
                panEnabled: true,
                boundaryMargin: const EdgeInsets.all(20),
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.memory(imagenBytes, fit: BoxFit.contain),
              ),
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

  void _confirmarYBanear(BuildContext context, String userId, String nombreUsuario, bool isBanned) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isBanned ? "Desbanear usuario" : "⚠️ ¿Estás seguro de banear?"),
        content: Text(
          isBanned 
              ? "El usuario $nombreUsuario volverá a tener acceso a la app."
              : "Esto marcará la cuenta de $nombreUsuario como baneada.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: isBanned ? Colors.green : Colors.red),
            onPressed: () async {
              await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                'banned': !isBanned,
              });
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(isBanned ? "Usuario desbaneado con éxito" : "Cuenta baneada correctamente")),
                );
              }
            },
            child: Text(isBanned ? "Desbanear" : "Sí, Banear", style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _mostrarDetallesUsuario(BuildContext context, String userId, Map<String, dynamic> userData) {
    String nombre = userData['nombreUsuario'] ?? 'Sin nombre';
    String correo = userData['email'] ?? userData['correo'] ?? 'Sin correo';
    bool isBanned = userData['banned'] ?? false;
    int experiencia = userData['experiencia'] ?? 0;
    int nivel = userData['nivel'] ?? 0;
    int rachaActual = userData['rachaCheckIn'] ?? 0;
    int rachaMaxima = userData['rachaMaxima'] ?? rachaActual;
    int cantidadReportes = userData['cantidadReportes'] ?? 0;
    int sorteosGanados = userData['sorteosGanados'] ?? 0;
    int totalLikes = userData['totalLikes'] ?? 0;
    int totalDislikes = userData['totalDislikes'] ?? 0;

    int recordCulebrita = userData['recordCulebrita'] ?? 0;
    int recordLaberinto = userData['recordLaberinto'] ?? 0;
    int recordSalto = userData['recordSalto'] ?? 0;

    // 📺 Campo de anuncios vistos (busca 'anunciosVistosTotal' o 'anunciosVistos')
    int anunciosVistos = userData['anunciosVistosTotal'] ?? userData['anunciosVistos'] ?? 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Perfil: $nombre"),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("🆔 ID: $userId", style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text("📧 Correo: $correo", style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
              const Divider(),
              Text("⭐ Nivel: $nivel"),
              Text("⚡ Experiencia: $experiencia XP"),
              Text("🔥 Racha Actual: $rachaActual días"),
              Text("🏆 Récord Check-In: $rachaMaxima días", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
              Text("🎁 Sorteos Ganados: $sorteosGanados", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
              Text("👍 Total Likes: $totalLikes", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.purple)),
              Text("👎 Total Dislikes: $totalDislikes", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
              Text("🚨 Total de Reportes: $cantidadReportes", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
              const Divider(),
              const Text("🕹️ Récords de Minijuegos:", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("🐍 Culebrita: $recordCulebrita pts"),
              Text("🌀 Laberinto: $recordLaberinto pts"),
              Text("🦘 Salto: $recordSalto pts"),
              const Divider(),
              Text("💳 Cuenta de Cobro: ${userData['infoCobroGanador'] ?? 'No registrada'}"),
              const SizedBox(height: 10),
              // 📺 Añadido hasta abajo de la tarjeta de datos
              Text("📺 Anuncios Vistos Totales: $anunciosVistos", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text("Estado: ", style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    isBanned ? "BANEADO 🚫" : "ACTIVO ✅",
                    style: TextStyle(color: isBanned ? Colors.red : Colors.green, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cerrar"),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: isBanned ? Colors.green : Colors.red),
            icon: Icon(isBanned ? Icons.check_circle : Icons.block, size: 18),
            label: Text(isBanned ? "Desbanear" : "Banear Cuenta"),
            onPressed: () {
              Navigator.pop(context);
              _confirmarYBanear(context, userId, nombre, isBanned);
            },
          ),
        ],
      ),
    );
  }

  void _mostrarTotalAnunciosModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.analytics_outlined, color: Colors.purple),
            SizedBox(width: 8),
            Text("Estadísticas de la App", style: TextStyle(fontSize: 18)),
          ],
        ),
        content: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('usuarios').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            int totalAnunciosGlobal = 0;
            for (var doc in snapshot.data!.docs) {
              var data = doc.data() as Map<String, dynamic>;
              int anunciosUser = data['anunciosVistosTotal'] ?? data['anunciosVistos'] ?? 0;
              totalAnunciosGlobal += anunciosUser;
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Total global de anuncios visualizados por la comunidad:",
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    "$totalAnunciosGlobal",
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cerrar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentIndex == 0 ? "Panel de Moderación" : "Gestión de Usuarios"),
        backgroundColor: Colors.purple,
        actions: [
          // 👁️ Botón discreto con icono de ojito en el AppBar
          IconButton(
            icon: const Icon(Icons.visibility_outlined),
            tooltip: "Estadísticas",
            onPressed: () => _mostrarTotalAnunciosModal(context),
          ),
        ],
      ),
      body: _currentIndex == 0 ? _buildReportesTab() : _buildUsuariosTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.purple,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.report_problem), label: "Reportes"),
          BottomNavigationBarItem(icon: Icon(Icons.supervised_user_circle), label: "Usuarios / Baneo"),
        ],
      ),
    );
  }

  Widget _buildReportesTab() {
    return StreamBuilder<QuerySnapshot>(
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
            String autorReporteId = reporteData['reportadoPorId'] ?? reporteData['userId'] ?? '';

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
                if (!retiroDoc.exists) {
                  return Card(
                    color: Colors.grey[200],
                    child: ListTile(
                      title: const Text("Comprobante ya eliminado"),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          await FirebaseFirestore.instance.collection('reportes').doc(reporteId).delete();
                        },
                      ),
                    ),
                  );
                }

                var retiroData = retiroDoc.data() as Map<String, dynamic>;
                String base64Image = retiroData['imageBase64'] ?? '';
                String appName = retiroData['appName'] ?? 'Aplicación';
                
                String finalAutorId = reporteData['autorId'] ?? retiroData['userId'] ?? '';
                String autorRetiroRespaldo = retiroData['userEmail'] ?? retiroData['userName'] ?? '';

                Uint8List? imagenBytes;
                try {
                  if (base64Image.isNotEmpty) {
                    imagenBytes = base64Decode(base64Image);
                  }
                } catch (e) {
                  imagenBytes = null;
                }

                return FutureBuilder<List<DocumentSnapshot?>>(
                  future: Future.wait([
                    finalAutorId.isNotEmpty 
                        ? FirebaseFirestore.instance.collection('usuarios').doc(finalAutorId).get() 
                        : Future<DocumentSnapshot?>.value(null),
                    autorReporteId.isNotEmpty 
                        ? FirebaseFirestore.instance.collection('usuarios').doc(autorReporteId).get() 
                        : Future<DocumentSnapshot?>.value(null),
                  ]),
                  builder: (context, snapshotsResults) {
                    String nombreAutorReal = "Desconocido";
                    String nombreReportadorReal = reporteData['reportadoPorNombre'] ?? 'Usuario';

                    if (snapshotsResults.hasData) {
                      var userAutorSnap = snapshotsResults.data![0];
                      if (userAutorSnap != null && userAutorSnap.exists) {
                        var userData = userAutorSnap.data() as Map<String, dynamic>;
                        nombreAutorReal = userData['nombreUsuario'] ?? userData['email'] ?? userData['correo'] ?? '';
                      }
                      if (nombreAutorReal.isEmpty || nombreAutorReal == "Desconocido") {
                        nombreAutorReal = autorRetiroRespaldo.isNotEmpty ? autorRetiroRespaldo : (reporteData['autorDelPost'] ?? 'Desconocido');
                      }

                      var userReportadorSnap = snapshotsResults.data![1];
                      if (userReportadorSnap != null && userReportadorSnap.exists) {
                        var reportadorData = userReportadorSnap.data() as Map<String, dynamic>;
                        nombreReportadorReal = reportadorData['nombreUsuario'] ?? reportadorData['email'] ?? reportadorData['correo'] ?? 'Usuario';
                      }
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
                            Text(
                              "📱 App: $appName",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "🚨 Reportado por: $nombreReportadorReal",
                              style: const TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Chip(
                                label: Text(
                                  "👤 Autor del post: $nombreAutorReal",
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                backgroundColor: Colors.amber[100],
                              ),
                            ),
                            const SizedBox(height: 10),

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

                            Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 6.0,
                              runSpacing: 4.0,
                              children: [
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orange[800],
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.warning_amber_rounded, size: 16),
                                  label: const Text("Advertir"),
                                  onPressed: finalAutorId.isEmpty ? null : () async {
                                    await FirebaseFirestore.instance.collection('notificaciones').add({
                                      'userId': finalAutorId,
                                      'titulo': '⚠️ Advertencia de Moderación',
                                      'mensaje': 'No debes subir imagenes que no sean pruebas de pago o tu cuenta será baneada',
                                      'tipo': 'advertencia',
                                      'leido': false,
                                      'fecha': FieldValue.serverTimestamp(),
                                    });
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text("⚠️ Notificación de advertencia enviada.")),
                                      );
                                    }
                                  },
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(foregroundColor: Colors.grey[700]),
                                  icon: const Icon(Icons.check, size: 16),
                                  label: const Text("Descartar"),
                                  onPressed: () async {
                                    await FirebaseFirestore.instance.collection('reportes').doc(reporteId).delete();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text("Reporte descartado")),
                                      );
                                    }
                                  },
                                ),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700]),
                                  icon: const Icon(Icons.delete_forever, color: Colors.white, size: 16),
                                  label: const Text("Eliminar post", style: TextStyle(color: Colors.white)),
                                  onPressed: () async {
                                    var retiroDocSnap = await FirebaseFirestore.instance.collection('retiros').doc(retiroId).get();
                                    if (retiroDocSnap.exists) {
                                      var rData = retiroDocSnap.data() as Map<String, dynamic>;
                                      List<dynamic> currentLikes = rData['likes'] ?? [];
                                      List<dynamic> currentDislikes = rData['dislikes'] ?? [];
                                      
                                      if (finalAutorId.isNotEmpty) {
                                        await FirebaseFirestore.instance.collection('usuarios').doc(finalAutorId).update({
                                          'totalLikes': FieldValue.increment(-currentLikes.length),
                                          'totalDislikes': FieldValue.increment(-currentDislikes.length),
                                        });
                                      }
                                    }
                                    await FirebaseFirestore.instance.collection('retiros').doc(retiroId).delete();
                                    await FirebaseFirestore.instance.collection('reportes').doc(reporteId).delete();

                                    if (finalAutorId.isNotEmpty) {
                                      var userRef = FirebaseFirestore.instance.collection('usuarios').doc(finalAutorId);
                                      var userSnap = await userRef.get();
                                      
                                      int reportesActuales = 0;
                                      if (userSnap.exists && userSnap.data() != null && userSnap.data()!.containsKey('cantidadReportes')) {
                                        reportesActuales = userSnap.data()!['cantidadReportes'] ?? 0;
                                      }

                                      await userRef.set({
                                        'cantidadReportes': reportesActuales + 1,
                                      }, SetOptions(merge: true));

                                      await FirebaseFirestore.instance.collection('notificaciones').add({
                                        'userId': finalAutorId,
                                        'titulo': '❌ Publicación Eliminada',
                                        'mensaje': 'Tu comprobante en $appName ha sido eliminado por los moderadores.',
                                        'tipo': 'post_eliminado',
                                        'leido': false,
                                        'fecha': FieldValue.serverTimestamp(),
                                      });
                                    }

                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text("Post eliminado y reporte sumado en Firebase con éxito.")),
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
        );
      },
    );
  }

  Widget _buildUsuariosTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: "Buscar usuario por nombre o correo...",
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value.trim().toLowerCase();
              });
            },
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('usuarios').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

              final docs = snapshot.data!.docs;

              final usuariosFiltrados = docs.where((doc) {
                var data = doc.data() as Map<String, dynamic>;
                String nombre = (data['nombreUsuario'] ?? '').toString().toLowerCase();
                String correo = (data['email'] ?? data['correo'] ?? '').toString().toLowerCase();
                return nombre.contains(_searchQuery) || correo.contains(_searchQuery);
              }).toList();

              if (usuariosFiltrados.isEmpty) {
                return const Center(child: Text("No se encontraron usuarios."));
              }

              return ListView.builder(
                itemCount: usuariosFiltrados.length,
                itemBuilder: (context, index) {
                  var userDoc = usuariosFiltrados[index];
                  var userData = userDoc.data() as Map<String, dynamic>;
                  String userId = userDoc.id;
                  String nombre = userData['nombreUsuario'] ?? 'Sin nombre';
                  String correo = userData['email'] ?? userData['correo'] ?? 'Sin correo';
                  bool isBanned = userData['banned'] ?? false;
                  int cantidadReportes = userData['cantidadReportes'] ?? 0;
                  int sorteosGanados = userData['sorteosGanados'] ?? 0;

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    color: isBanned ? Colors.red[50] : Colors.white,
                    child: ListTile(
                      title: Text(nombre, style: TextStyle(fontWeight: FontWeight.bold, color: isBanned ? Colors.red : Colors.black)),
                      subtitle: Text("Correo: $correo\nSorteos: $sorteosGanados | Reportes: $cantidadReportes"),
                      isThreeLine: true,
                      trailing: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isBanned ? Colors.green : Colors.red,
                        ),
                        onPressed: () => _mostrarDetallesUsuario(context, userId, userData),
                        child: Text(isBanned ? "Ver / Desbanear" : "Ver Perfil"),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}