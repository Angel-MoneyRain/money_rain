import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';

class AdminSorteosScreen extends StatelessWidget {
  const AdminSorteosScreen({super.key});

  Future<void> _ejecutarSorteo(BuildContext context, String campoBoletosSorteo, String tituloSorteo) async {
    // 1. Mostramos el indicador de carga
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const Center(child: CircularProgressIndicator()),
    );

    try {
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('usuarios')
          .where(campoBoletosSorteo, isGreaterThan: 0)
          .get();

      // 2. Validamos si el widget principal sigue activo antes de quitar el indicador de carga
      if (!context.mounted) return;
      Navigator.of(context).pop(); // Cierra el indicador de carga

      List<DocumentSnapshot> participantes = querySnapshot.docs;
      int totalUsuariosParticipantes = participantes.length;

      if (totalUsuariosParticipantes == 0) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No hay participantes con boletos para el $tituloSorteo.')),
        );
        return;
      }

      List<Map<String, dynamic>> tombola = [];

      for (var doc in participantes) {
        var data = doc.data() as Map<String, dynamic>;
        int boletos = data[campoBoletosSorteo] ?? 0;
        String nombreUsuario = data['nombreUsuario'] ?? data['email'] ?? 'Usuario sin nombre';
        String userId = doc.id;

        for (int i = 0; i < boletos; i++) {
          tombola.add({
            'id': userId,
            'nombre': nombreUsuario,
            'boletos': boletos,
          });
        }
      }

      if (tombola.isEmpty) return;

      final random = Random();
      int indiceGanador = random.nextInt(tombola.length);
      var ganador = tombola[indiceGanador];

      // 3. Validamos contexto antes de abrir el diálogo del ganador
      if (!context.mounted) return;

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text("🎉 ¡Ganador del $tituloSorteo!"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("🏆 Ganador: ${ganador['nombre']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text("🆔 ID de usuario: ${ganador['id']}"),
              Text("🎟️ Boletos acumulados: ${ganador['boletos']}"),
              const SizedBox(height: 8),
              Text("👥 Total de participantes: $totalUsuariosParticipantes"),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(), // Usamos dialogContext de forma segura
              child: const Text("Cerrar"),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              icon: const Icon(Icons.notifications_active),
              label: const Text("Notificar Ganador"),
              onPressed: () async {
                // 1. Notificación PRIVADA exclusiva para el ganador
                await FirebaseFirestore.instance.collection('notificaciones').add({
                  'userId': ganador['id'],
                  'titulo': '🎉 ¡Felicidades! Ganaste el Sorteo de $tituloSorteo',
                  'mensaje': 'Fuiste el ganador del sorteo. Toca aquí para enviar tu correo de PayPal y reclamar tu premio.',
                  'tipo': 'premio_ganado',
                  'leido': false,
                  'fecha': FieldValue.serverTimestamp(),
                });

                // 2. Notificación PÚBLICA para la comunidad
                await FirebaseFirestore.instance.collection('notificaciones').add({
                  'userId': 'todos',
                  'titulo': '🏆 ¡Sorteo Finalizado!',
                  'mensaje': '¡Felicidades a ${ganador['nombre']} por haber ganado el Sorteo de $tituloSorteo anunciado en el en vivo de hoy!',
                  'tipo': 'anuncio_general',
                  'leido': false,
                  'fecha': FieldValue.serverTimestamp(),
                });

                // 3. Crear un registro independiente en la subcolección 'premios_pendientes' del usuario
                await FirebaseFirestore.instance
                    .collection('usuarios')
                    .doc(ganador['id'])
                    .collection('premios_pendientes')
                    .add({
                  'premio': tituloSorteo,
                  'pagado': false,
                  'pagoNotificado': false,
                  'fechaGanado': FieldValue.serverTimestamp(),
                });

                // 4. Aseguramos un campo indicador en el usuario raíz
                await FirebaseFirestore.instance.collection('usuarios').doc(ganador['id']).update({
                  'tienePremioPendiente': true,
                });

                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop(); // Cerramos el diálogo del ganador de forma segura

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("🎉 ¡Ganador notificado y premio registrado con éxito!")),
                );
              },
            ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      // Si ocurre un error, nos aseguramos de cerrar el indicador de carga si seguía abierto
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al realizar el sorteo: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Panel de Sorteos (Admin)"),
        backgroundColor: Colors.amber[800],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Text(
            "Selecciona el sorteo que deseas realizar:",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.purple),
          ),
          const SizedBox(height: 16),
          
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
            icon: const Icon(Icons.card_giftcard),
            label: const Text("Sortear \$1 Dólar PayPal"),
            onPressed: () => _ejecutarSorteo(context, 'boletos_sorteo_1', '\$1 Dólar PayPal'),
          ),
          const SizedBox(height: 12),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
            icon: const Icon(Icons.card_giftcard),
            label: const Text("Sortear \$2 Dólares PayPal"),
            onPressed: () => _ejecutarSorteo(context, 'boletos_sorteo_2', '\$2 Dólares PayPal'),
          ),
          const SizedBox(height: 12),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
            icon: const Icon(Icons.card_giftcard),
            label: const Text("Sortear \$3 Dólares PayPal"),
            onPressed: () => _ejecutarSorteo(context, 'boletos_sorteo_3', '\$3 Dólares PayPal'),
          ),
          const SizedBox(height: 12),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
            icon: const Icon(Icons.card_giftcard),
            label: const Text("Sortear \$5 Dólares PayPal (Gran Meta)"),
            onPressed: () => _ejecutarSorteo(context, 'boletos_sorteo_4', '\$5 Dólares PayPal (Gran Meta)'),
          ),
          const SizedBox(height: 12),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber[800], foregroundColor: Colors.white),
            icon: const Icon(Icons.star),
            label: const Text("Sortear Sorteo Especial"),
            onPressed: () => _ejecutarSorteo(context, 'boletos_sorteo_especial', 'Sorteo Especial'),
          ),

          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700], foregroundColor: Colors.white),
            icon: const Icon(Icons.list_alt),
            label: const Text("Ver Ganadores Pendientes de Pago"),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AdminGanadoresScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class AdminGanadoresScreen extends StatelessWidget {
  const AdminGanadoresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ganadores y Pagos"),
        backgroundColor: Colors.green[700],
      ),
      // Consultamos a todos los usuarios
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('usuarios').snapshots(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData) return const Center(child: CircularProgressIndicator());

          var userDocs = userSnapshot.data!.docs;

          return ListView(
            children: userDocs.map((userDoc) {
              var userData = userDoc.data() as Map<String, dynamic>;
              String userId = userDoc.id;
              String nombre = userData['nombreUsuario'] ?? 'Usuario';
              String correoCobro = userData['infoCobroGanador'] ?? 'Sin cuenta de cobro registrada';
              
              // 🆕 Extraemos los reportes y sorteos ganados del perfil del usuario
              int cantidadReportes = userData['cantidadReportes'] ?? 0;
              int sorteosGanados = userData['sorteosGanados'] ?? 0;

              // AQUÍ AÑADIMOS EL ORDENAMIENTO POR FECHA (Más recientes primero)
              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('usuarios')
                    .doc(userId)
                    .collection('premios_pendientes')
                    .orderBy('fechaGanado', descending: true)
                    .snapshots(),
                builder: (context, premiosSnapshot) {
                  if (!premiosSnapshot.hasData) return const SizedBox.shrink();

                  var premiosDocs = premiosSnapshot.data!.docs;
                  if (premiosDocs.isEmpty) return const SizedBox.shrink();

                  // Mapeamos cada premio pendiente en una tarjeta independiente
                  return Column(
                    children: premiosDocs.map((premioDoc) {
                      var premioData = premioDoc.data() as Map<String, dynamic>;
                      String premioId = premioDoc.id;
                      String premio = premioData['premio'] ?? 'Sorteo';
                      bool pagoNotificado = premioData['pagoNotificado'] ?? false;
                      bool yaPagado = premioData['pagado'] ?? false;

                      // EXTRAEMOS Y FORMATEAMOS LA FECHA DE GANADO
                      Timestamp? fechaTimestamp = premioData['fechaGanado'] as Timestamp?;
                      String fechaFormateada = "Fecha no disponible";
                      if (fechaTimestamp != null) {
                        DateTime fecha = fechaTimestamp.toDate();
                        fechaFormateada = "${fecha.day}/${fecha.month}/${fecha.year} a las ${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}";
                      }

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        elevation: 3,
                        color: yaPagado ? Colors.grey[200] : Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  yaPagado ? "✅ [PAGADO] $nombre ($premio)" : "🏆 $nombre ($premio)",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: yaPagado ? Colors.grey[700] : Colors.black,
                                  ),
                                ),
                                // 🆕 Subtítulo actualizado con Reportes, Sorteos Ganados y Cuenta de PayPal
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            "📧 Cuenta/PayPal: $correoCobro",
                                            style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.blueAccent),
                                          ),
                                        ),
                                        // 🆕 Botón rápido para copiar la cuenta con un toque
                                        if (userData.containsKey('infoCobroGanador'))
                                          IconButton(
                                            icon: const Icon(Icons.copy, size: 18, color: Colors.grey),
                                            tooltip: "Copiar cuenta",
                                            constraints: const BoxConstraints(),
                                            padding: EdgeInsets.zero,
                                            onPressed: () {
                                              Clipboard.setData(ClipboardData(text: correoCobro));
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text("📋 Cuenta copiada al portapapeles"),
                                                  duration: Duration(seconds: 1),
                                                ),
                                              );
                                            },
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text("🆔 ID: $userId"),
                                    Text("🚨 Reportes: $cantidadReportes | 🏆 Sorteos ganados previos: $sorteosGanados", 
                                      style: const TextStyle(color: Colors.black87)),
                                    Text("📅 Ganado el: $fechaFormateada"),
                                  ],
                                ),
                                isThreeLine: true,
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_forever, color: Colors.red),
                                  tooltip: "Eliminar este premio",
                                  onPressed: () async {
                                    bool? confirmar = await showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text("¿Eliminar registro de premio?"),
                                        content: Text("Esto borrará este premio específico de $nombre."),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
                                          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Eliminar", style: TextStyle(color: Colors.red))),
                                        ],
                                      ),
                                    );

                                    if (confirmar == true) {
                                      await FirebaseFirestore.instance
                                          .collection('usuarios')
                                          .doc(userId)
                                          .collection('premios_pendientes')
                                          .doc(premioId)
                                          .delete();

                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text("🗑️ Premio eliminado del historial.")),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ),
                              const Divider(),
                              Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 8.0,
                                runSpacing: 4.0,
                                children: [
                                  if (!yaPagado)
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.orange[800],
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: const Icon(Icons.error_outline, size: 18),
                                      label: const Text("Corregir Datos"),
                                      onPressed: () async {
                                        await FirebaseFirestore.instance.collection('notificaciones').add({
                                          'userId': userId,
                                          'titulo': '⚠️ Error en tus datos de pago',
                                          'mensaje': 'Los datos de PayPal que enviaste para el Sorteo de $premio parecen incorrectos. Vuelve a ingresarlos.',
                                          'tipo': 'premio_ganado',
                                          'leido': false,
                                          'fecha': FieldValue.serverTimestamp(),
                                        });

                                        await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                                          'infoCobroGanador': FieldValue.delete(),
                                        });
                                        
                                        await premioDoc.reference.update({
                                          'pagoNotificado': false,
                                        });

                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text("⚠️ Notificación de corrección enviada.")),
                                          );
                                        }
                                      },
                                    ),

                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: pagoNotificado ? Colors.grey : Colors.blue,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.send_rounded, size: 18),
                                    label: Text(pagoNotificado ? "Pago Notificado" : "Avisar Pago"),
                                    onPressed: (pagoNotificado || yaPagado)
                                        ? null
                                        : () async {
                                            await FirebaseFirestore.instance.collection('notificaciones').add({
                                              'userId': userId,
                                              'titulo': '💸 ¡Pago Realizado!',
                                              'mensaje': 'Tu premio del Sorteo de $premio ya ha sido enviado a tu cuenta de PayPal.',
                                              'tipo': 'pago_enviado',
                                              'leido': false,
                                              'fecha': FieldValue.serverTimestamp(),
                                            });

                                            await premioDoc.reference.update({
                                              'pagoNotificado': true,
                                            });

                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text("📢 Notificación de pago enviada.")),
                                              );
                                            }
                                          },
                                  ),

                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: yaPagado ? Colors.grey : Colors.green[700],
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: Icon(yaPagado ? Icons.history : Icons.check_circle, size: 18),
                                    label: Text(yaPagado ? "Completado" : "Finalizar Pago"),
                                    onPressed: yaPagado
                                        ? null
                                        : () async {
                                            var userRef = FirebaseFirestore.instance.collection('usuarios').doc(userId);
                                            var userSnap = await userRef.get();
                                            int sorteosActuales = 0;
                                            if (userSnap.exists && userSnap.data()!.containsKey('sorteosGanados')) {
                                              sorteosActuales = userSnap.data()!['sorteosGanados'] ?? 0;
                                            }

                                            await premioDoc.reference.update({
                                              'pagado': true,
                                              'fechaPago': FieldValue.serverTimestamp(),
                                            });

                                            await userRef.update({
                                              'sorteosGanados': sorteosActuales + 1,
                                            });

                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text("✅ Pago registrado y sumado al perfil con éxito.")),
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
                    }).toList(),
                  );
                },
              );
            }).toList(),
          );
        },
      ),
    );
  }
}