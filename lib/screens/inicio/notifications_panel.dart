import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../comunidad/avisos_screen.dart';

class NotificationsPanel extends StatefulWidget {
  const NotificationsPanel({super.key});

  @override
  State<NotificationsPanel> createState() => _NotificationsPanelState();
}

class _NotificationsPanelState extends State<NotificationsPanel> {
  List<String> _notificacionesOcultasLocales = [];

  @override
  void initState() {
    super.initState();
    _cargarDatosLocales();
  }

  Future<void> _cargarDatosLocales() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _notificacionesOcultasLocales = prefs.getStringList('ocultas_locales') ?? [];
    });
  }

  // Método para marcar como leído individualmente en Firestore usando un array 'leidoPor'
  Future<void> _marcarComoLeidaEnFirestore(String id, String userId) async {
    if (userId.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('notificaciones').doc(id).update({
        'leidoPor': FieldValue.arrayUnion([userId])
      });
    } catch (e) {
      debugPrint("Error al marcar como leída: $e");
    }
  }

  Future<void> _eliminarDeMiVista(String id) async {
    if (!_notificacionesOcultasLocales.contains(id)) {
      setState(() {
        _notificacionesOcultasLocales.add(id);
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('ocultas_locales', _notificacionesOcultasLocales);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Text("Notificaciones", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Divider(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('notificaciones')
                  .orderBy('fecha', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                final allDocs = snapshot.data!.docs;

                final docs = allDocs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String? notifUserId = data['userId'];
                  String id = doc.id;

                  bool esParaMi = notifUserId == null || notifUserId == 'todos' || notifUserId == currentUserId;
                  bool noEstaOculta = !_notificacionesOcultasLocales.contains(id);

                  return esParaMi && noEstaOculta;
                }).toList();

                if (docs.isEmpty) return const Center(child: Text("Sin notificaciones nuevas"));

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var doc = docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    var id = doc.id;
                    return _buildNotificationTile(context, data, id, currentUserId);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  IconData _getIconForType(String? type) {
    switch (type) {
      case 'sorteo': return Icons.card_giftcard;
      case 'premio_ganado': return Icons.emoji_events;
      case 'nivel': return Icons.stars;
      default: return Icons.notifications;
    }
  }

  Widget _buildNotificationTile(BuildContext context, Map<String, dynamic> data, String id, String currentUserId) {
    // Verificamos si el usuario actual ya está incluido en el arreglo 'leidoPor' de Firestore
    List<dynamic> leidoPor = data['leidoPor'] ?? [];
    bool yaLeidaPorUsuario = leidoPor.contains(currentUserId);
    bool esNoLeido = !yaLeidaPorUsuario;
    
    return Dismissible(
      key: Key(id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (direction) {
        _eliminarDeMiVista(id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Notificación eliminada de tu lista")),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        color: esNoLeido ? Colors.blue[50] : Colors.white,
        child: ListTile(
          leading: Stack(
            alignment: Alignment.topRight,
            children: [
              Icon(_getIconForType(data['tipo']), color: Colors.purple),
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
          trailing: IconButton(
            icon: const Icon(Icons.close, size: 18, color: Colors.grey),
            onPressed: () => _eliminarDeMiVista(id),
            tooltip: "Eliminar notificación",
          ),
          onTap: () async {
            // Registramos que este usuario específico ya la leyó
            await _marcarComoLeidaEnFirestore(id, currentUserId);

            if (!context.mounted) return;

            if (data['tipo'] == 'aviso' && data['avisoId'] != null) {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AvisosScreen(avisoIdDestino: data['avisoId']),
                ),
              );
            } else if (data['tipo'] == 'premio_ganado') {
              Navigator.pop(context);
              _mostrarDialogoReclamarPremio(context, currentUserId);
            }
          },
        ),
      ),
    );
  }

  void _mostrarDialogoReclamarPremio(BuildContext context, String userId) {
    final TextEditingController correoController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("🎁 ¡Reclama tu Premio!"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Escribe tu correo de PayPal o medio de cobro para que el administrador te envíe tu premio:"),
            const SizedBox(height: 12),
            TextField(
              controller: correoController,
              decoration: const InputDecoration(
                labelText: "Correo o cuenta de PayPal",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            onPressed: () async {
              String infoCobro = correoController.text.trim();
              if (infoCobro.isEmpty) return;

              await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                'infoCobroGanador': infoCobro,
                'fechaReclamacion': FieldValue.serverTimestamp(),
              });

              if (!context.mounted) return;
              Navigator.pop(context);
              
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("✅ ¡Información enviada con éxito al administrador!")),
              );
            },
            child: const Text("Enviar"),
          ),
        ],
      ),
    );
  }
}