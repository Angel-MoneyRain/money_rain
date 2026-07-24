import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:money_rain/screens/admin_reportes_screen.dart';
import 'package:money_rain/services/ads_service.dart';
import 'package:money_rain/services/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'dart:io';
import 'dart:convert';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Obtenemos el usuario completo de FirebaseAuth
    final user = FirebaseAuth.instance.currentUser;
    final String userId = user?.uid ?? '';
    
    if (userId.isEmpty) {
      return const Scaffold(
        body: Center(child: Text("No autenticado")),
      );
    }

    // Define aquí los correos de los administradores permitidos
    final List<String> correosAdmin = [
      "angello274619@gmail.com",
      "otro_colaborador@gmail.com",
      "quien_quieras@gmail.com",
    ];

    // Verificamos si el correo del usuario actual está dentro de la lista
    final bool esAdmin = correosAdmin.contains(user?.email); 

    return Scaffold(
      appBar: AppBar(
        title: const Text("Tu Espacio"),
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('usuarios').doc(userId).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          var userDoc = snapshot.data!.data() as Map<String, dynamic>? ?? {};
          String nombreUsuario = userDoc['nombreUsuario'] ?? 'Usuario';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tarjeta de Bienvenida
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.purple.withOpacity(0.2),
                          child: const Icon(Icons.person, size: 35, color: Colors.purple),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "¡Hola, $nombreUsuario!",
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const Text(
                              "Este es tu rincón personalizado",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  "Herramientas",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // === PANEL DE MODERACIÓN (Solo visible si es admin) ===
                if (esAdmin) ...[
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('reportes').where('estado', isEqualTo: 'pendiente').snapshots(),
                    builder: (context, reportSnapshot) {
                      int reportesPendientes = reportSnapshot.hasData ? reportSnapshot.data!.docs.length : 0;

                      return Card(
                        elevation: 2,
                        child: ListTile(
                          leading: const Icon(Icons.security, color: Colors.purple, size: 30),
                          title: const Text("Panel de Moderación"),
                          subtitle: const Text("Revisa los comprobantes reportados"),
                          trailing: reportesPendientes > 0
                              ? Badge(
                                  label: Text('$reportesPendientes'),
                                  child: const Icon(Icons.notifications_active, color: Colors.red),
                                )
                              : const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AdminReportesScreen()),
                            );
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                ],

                // 1. Botón: Mis Apps & Recordatorios
                Card(
                  elevation: 2,
                  child: ListTile(
                    leading: const Icon(Icons.star_rounded, color: Colors.amber, size: 32),
                    title: const Text("Mis Apps & Recordatorios"),
                    subtitle: const Text("Administra tus apps favoritas y activa alarmas diarias"),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MisAppsScreen()),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),

                // 2. Botón: Mis Retiros
                Card(
                  elevation: 2,
                  child: ListTile(
                    leading: const Icon(Icons.account_balance_wallet, color: Colors.green, size: 30),
                    title: const Text("Mis Retiros"),
                    subtitle: const Text("Sube y comparte tus pruebas de pago con la comunidad"),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MisRetirosScreen()),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// --- PANTALLAS PROVISIONALES PARA EVITAR ERRORES DE COMPILACIÓN ---

class MisAppsScreen extends StatefulWidget {
  const MisAppsScreen({super.key});

  @override
  State<MisAppsScreen> createState() => _MisAppsScreenState();
}

class _MisAppsScreenState extends State<MisAppsScreen> {
  String horaGuardada = "09:00";

  bool alarmaGeneralActiva = false; // Valor inicial

  @override
  void initState() {
    super.initState();
    _cargarHora();
    _verificarYResetearCheckIns();
  }

  // Carga la hora desde Firestore al iniciar
  Future<void> _cargarHora() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    
    DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('usuarios').doc(userId).get();
    if (userDoc.exists) {
      var data = userDoc.data() as Map<String, dynamic>;
      if (data.containsKey('horaRecordatorio')) {
        setState(() {
          // Cargamos la hora (si existe)
          if (data.containsKey('horaRecordatorio')) {
            horaGuardada = data['horaRecordatorio'];
          }
          // Cargamos el estado del Switch (si existe)
          if (data.containsKey('notificacionesActivadas')) {
            alarmaGeneralActiva = data['notificacionesActivadas'];
          }
        });
      }
    }
  }

  // Selector de hora
  Future<void> _pickTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: int.parse(horaGuardada.split(':')[0]),
          minute: int.parse(horaGuardada.split(':')[1])),
    );

    if (picked != null) {
      String nuevaHora = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() => horaGuardada = nuevaHora);

      final userId = FirebaseAuth.instance.currentUser!.uid;
      await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
        'horaRecordatorio': nuevaHora,
      });
    }
  }

  Future<void> _verificarYResetearCheckIns() async {
    final prefs = await SharedPreferences.getInstance();
    String hoy = DateTime.now().toString().split(' ')[0]; 
    String? ultimaFecha = prefs.getString('fechaUltimoCheck');

    if (ultimaFecha != hoy) {
      var snapshot = await FirebaseFirestore.instance
          .collection('apps')
          .where('check_in', isEqualTo: true)
          .get();

      for (var doc in snapshot.docs) {
        await doc.reference.update({'check_in': false});
      }
      await prefs.setString('fechaUltimoCheck', hoy);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String userId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text("Mis Apps & Recordatorios")),
      body: Column(
        children: [
          // Sección superior de configuración de hora
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("Notificaciones diarias a las: ", style: TextStyle(fontSize: 16)),
                TextButton(
                  onPressed: () => _pickTime(context),
                  child: Text(horaGuardada, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ),

                // --- INSERTA EL SWITCH AQUÍ ---
                Switch(
                  value: alarmaGeneralActiva, // Asegúrate de declarar este bool en tu clase State
                  onChanged: (bool value) async {
                    setState(() => alarmaGeneralActiva = value);
                    // Guardamos el estado en Firestore
                    final userId = FirebaseAuth.instance.currentUser!.uid;
                    await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                      'notificacionesActivadas': value, // <--- Esto guarda el estado
                    });
                    
                    if (value) {
                      // Si el usuario activa el switch, programamos
                      await NotificationService.programarNotificacionDiaria(
                        "Recordatorio MoneyRain", 
                        "Es hora de revisar tus apps del día", 
                        horaGuardada
                      );
                    } else {
                      // Si el usuario lo desactiva, cancelamos
                      await NotificationService.cancelarAlarmaGeneral();
                    }
                  },
                ),

                /* IconButton(                        //botón de prueba
                  icon: const Icon(Icons.notifications_active),
                  onPressed: () async {
                    await NotificationService.mostrarPruebaInmediata();
                  },
                ) */
                
              ],
            ),
          ),
          const Divider(),
          // Lista de apps
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('usuarios').doc(userId).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                var userDoc = snapshot.data!.data() as Map<String, dynamic>? ?? {};
                List<dynamic> appsFavoritas = userDoc['appsFavoritas'] ?? [];

                if (appsFavoritas.isEmpty) {
                  return const Center(child: Text("Aún no has guardado ninguna app."));
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('apps').snapshots(),
                  builder: (context, appSnapshot) {
                    if (!appSnapshot.hasData) return const CircularProgressIndicator();

                    var todasLasApps = appSnapshot.data!.docs;

                    return ListView.builder(
                      itemCount: appsFavoritas.length,
                      itemBuilder: (context, index) {
                        String appId = appsFavoritas[index];
                        var appDoc = todasLasApps.cast<QueryDocumentSnapshot?>().firstWhere(
                          (doc) => doc!.id == appId, 
                          orElse: () => null
                        );
                        String nombreReal = (appDoc != null) ? appDoc['nombre'] : "App no encontrada";

                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: ListTile(
                            title: Text(nombreReal),
                            trailing: IconButton(
                              icon: Icon(
                                Icons.check_circle,
                                // Si check_in es true, se pone verde, si no, gris
                                color: (appDoc?['check_in'] == true) ? Colors.green : Colors.grey,
                              ),
                              onPressed: () async {
                                // Aquí actualizamos el documento específico de la app en la colección 'apps'
                                await FirebaseFirestore.instance
                                    .collection('apps')
                                    .doc(appId)
                                    .update({'check_in': !(appDoc?['check_in'] ?? false)});
                              },
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class MisRetirosScreen extends StatefulWidget {
  const MisRetirosScreen({super.key});

  @override
  State<MisRetirosScreen> createState() => _MisRetirosScreenState();
}

class _MisRetirosScreenState extends State<MisRetirosScreen> {
  int _selectedIndex = 0;

  // LISTA DE CORREOS ADMINISTRADORES (Puedes agregar los que gustes)
  final List<String> _correosAdmins = [
    "angello274619@gmail.com",
    "tu_correo@admin.com",
    "otro_admin@admin.com",
  ];

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedIndex == 0 ? "Mis Retiros (Control)" : "Pruebas de la Comunidad"),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_a_photo),
            onPressed: () async {
              if (user == null) return;

              // VALIDACIÓN DE LÍMITE DIARIO (Si el correo no está en la lista de admins)
              bool esAdmin = _correosAdmins.contains(user.email);
              if (!esAdmin) {
                bool puedeSubir = await _verificarLimiteDiario(user.uid);
                if (!puedeSubir) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Límite alcanzado: Solo puedes subir 1 imagen al día (Nivel 0). Borra la actual si deseas subir otra."),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                  return;
                }
              }

              if (context.mounted) {
                _mostrarModalSubirRetiro(context);
              }
            },
          )
        ],
      ),
      body: user == null
          ? const Center(child: Text("No autenticado"))
          : _selectedIndex == 0 
              ? _buildListaRetiros(user.uid, esPersonal: true)   
              : _buildListaRetiros(user.uid, esPersonal: false), 
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Mis Retiros',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.public),
            label: 'Comunidad',
          ),
        ],
      ),
    );
  }

  Future<bool> _verificarLimiteDiario(String userId) async {
    final now = DateTime.now();
    final inicioDelDia = DateTime(now.year, now.month, now.day);

    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('retiros')
        .where('userId', isEqualTo: userId)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicioDelDia))
        .get();

    return querySnapshot.docs.isEmpty;
  }

  Widget _buildListaRetiros(String userId, {required bool esPersonal}) {
    Query query = FirebaseFirestore.instance.collection('retiros');
    
    if (esPersonal) {
      query = query.where('userId', isEqualTo: userId);
    } else {
      query = query.where('compartidoPublicamente', isEqualTo: true);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              esPersonal ? "Aún no tienes retiros registrados" : "No hay retiros compartidos en la comunidad",
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
          );
        }

        var docs = snapshot.data!.docs;

        docs.sort((a, b) {
          var dataA = a.data() as Map<String, dynamic>;
          var dataB = b.data() as Map<String, dynamic>;
          Timestamp? fechaA = dataA['fecha'] as Timestamp?;
          Timestamp? fechaB = dataB['fecha'] as Timestamp?;
          if (fechaA == null || fechaB == null) return 0;
          return fechaB.compareTo(fechaA);
        });

        return ListView.builder(
          itemCount: docs.length,
          padding: const EdgeInsets.all(10),
          itemBuilder: (context, index) {
            var docId = docs[index].id;
            var data = docs[index].data() as Map<String, dynamic>;
            String appName = data['appName'] ?? 'Aplicación';
            String base64Image = data['imageBase64'] ?? '';
            String userEmail = data['userEmail'] ?? 'Anónimo';
            String docUserId = data['userId'] ?? '';
            bool esPublico = data['compartidoPublicamente'] ?? false;

            Image? imagenMostrada;
            try {
              if (base64Image.isNotEmpty) {
                imagenMostrada = Image.memory(base64Decode(base64Image), fit: BoxFit.contain);
              }
            } catch (e) {
              imagenMostrada = null;
            }

            bool esMiPost = docUserId == userId;

            return Card(
              margin: const EdgeInsets.only(bottom: 15),
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.monetization_on, color: Colors.amber)),
                    title: Text(appName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("Subido por: $userEmail"), // Aquí mostrará el nombre de usuario que acabamos de guardar
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 1. Si es tu post, mostramos el botón de eliminar que ya tenías
                        if (esMiPost)
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              bool? confirmar = await showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text("Eliminar comprobante"),
                                  content: const Text("¿Estás seguro de eliminar esta prueba de pago? Podrás subir una nueva si es tu límite diario."),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
                                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Eliminar", style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              );

                              if (confirmar == true) {
                                await FirebaseFirestore.instance.collection('retiros').doc(docId).delete();
                              }
                            },
                          ),

                        // 2. Si no es tu post y estás en la comunidad (!esPersonal), mostramos el botón de reportar
                        if (!esMiPost && !esPersonal)
                          IconButton(
                            icon: const Icon(Icons.flag, color: Colors.orange),
                            tooltip: "Reportar publicación",
                            onPressed: () async {
                              bool? confirmarReporte = await showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text("¿Reportar publicación?"),
                                  content: const Text("Estás a punto de reportar este comprobante por contenido inapropiado o falso. El administrador lo revisará."),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: const Text("Cancelar"),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      child: const Text("Reportar", style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              );

                              if (confirmarReporte == true) {
                                await _enviarReporte(docId, userId, userEmail);
                              }
                            },
                          ),
                      ],
                    ),
                  ),
                  
                  // CONTENEDOR CON TOCA PARA ABRIR EN GRANDE (ZOOM / PANTALLA COMPLETA)
                  if (imagenMostrada != null)
                    GestureDetector(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => Dialog(
                            backgroundColor: Colors.transparent,
                            insetPadding: const EdgeInsets.all(10),
                            child: Stack(
                              alignment: Alignment.topRight,
                              children: [
                                Container(
                                  width: double.infinity,
                                  height: double.infinity,
                                  alignment: Alignment.center,
                                  child: InteractiveViewer(
                                    panEnabled: true,
                                    boundaryMargin: const EdgeInsets.all(20),
                                    minScale: 0.5,
                                    maxScale: 4.0,
                                    child: Image.memory(base64Decode(base64Image)),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                                  onPressed: () => Navigator.pop(context),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      child: Container(
                        constraints: const BoxConstraints(maxHeight: 320),
                        width: double.infinity,
                        color: Colors.black12,
                        child: imagenMostrada,
                      ),
                    )
                  else
                    Container(
                      height: 150,
                      color: Colors.grey[300],
                      child: const Center(child: Text("Imagen no disponible")),
                    ),

                  if (esMiPost)
                    SwitchListTile(
                      title: const Text("Mostrar en comunidad", style: TextStyle(fontSize: 14)),
                      value: esPublico,
                      onChanged: (nuevoValor) async {
                        await FirebaseFirestore.instance.collection('retiros').doc(docId).update({
                          'compartidoPublicamente': nuevoValor,
                        });
                      },
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _enviarReporte(String docIdRetiro, String miUserId, String autorPost) async {
  try {
    // 1. Verificamos si este usuario ya reportó este comprobante antes
    var reporteExistente = await FirebaseFirestore.instance
        .collection('reportes')
        .where('retiroId', isEqualTo: docIdRetiro)
        .where('reportadoPorId', isEqualTo: miUserId)
        .get();

    if (reporteExistente.docs.isNotEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Ya has reportado esta publicación anteriormente."),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return; // Detenemos la ejecución para que no se duplique
    }

    // 2. Buscamos el nombre de usuario actual para mostrarlo bonito en el reporte
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(miUserId)
        .get();

    String nombreReportador = "Usuario Anónimo";
    if (userDoc.exists) {
      var dataUser = userDoc.data() as Map<String, dynamic>?;
      nombreReportador = dataUser?['nombreUsuario'] ?? 'Usuario Anónimo';
    }

    // 3. Guardamos el reporte con el nombre del usuario
    await FirebaseFirestore.instance.collection('reportes').add({
      'retiroId': docIdRetiro,
      'reportadoPorId': miUserId, // Guardamos el ID por seguridad interna
      'reportadoPorNombre': nombreReportador, // <-- Aquí saldrá su nombre de usuario
      'autorDelPost': autorPost,
      'fecha': Timestamp.now(),
      'estado': 'pendiente',
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Reporte enviado con éxito. Gracias por ayudar a cuidar la comunidad."),
          backgroundColor: Colors.green,
        ),
      );
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al enviar reporte: $e"), backgroundColor: Colors.red),
      );
    }
  }
}

  void _mostrarModalSubirRetiro(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // 1. Consultar nivel y datos del usuario en Firestore
    var userDoc = await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).get();
    int nivelActual = userDoc.data()?['nivel'] ?? 0;

    // 2. REGLA NIVEL 0: Bloqueo total
    if (nivelActual == 0) {
      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("¡Nivel 0 Bloqueado! 🔒"),
          content: const Text(
            "Aún estás en Nivel 0 y no puedes subir comprobantes.\n\n"
            "¡Sube al Nivel 1 realizando tu check-in diario o viendo anuncios en la app para desbloquear esta función!",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Entendido"),
            ),
          ],
        ),
      );
      return; // No abre el modal
    }

    // 3. REGLA LÍMITE DIARIO SEGÚN LA ESCALA DE NIVELES
    int limitePermitido = 0;
    if (nivelActual <= 2) {
      limitePermitido = 1;
    } else if (nivelActual <= 4) {
      limitePermitido = 2;
    } else if (nivelActual <= 6) {
      limitePermitido = 3;
    } else if (nivelActual <= 8) {
      limitePermitido = 4;
    } else if (nivelActual == 9) {
      limitePermitido = 5;
    } else {
      limitePermitido = 999999; // Nivel 10: Ilimitado
    }

    DateTime ahora = DateTime.now();
    DateTime inicioDelDia = DateTime(ahora.year, ahora.month, ahora.day);

    var retirosHoyQuery = await FirebaseFirestore.instance
        .collection('retiros')
        .where('userId', isEqualTo: user.uid)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicioDelDia)) // <-- Aquí dice 'fecha'
        .get();

    int fotosSubidasHoy = retirosHoyQuery.docs.length;

    if (fotosSubidasHoy >= limitePermitido) {
      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Límite diario alcanzado ⚠️"),
          content: Text(
            "Has alcanzado tu límite de $limitePermitido fotos permitidas para hoy en tu Nivel $nivelActual.\n\n"
            "¡Sube de nivel para desbloquear más envíos diarios!",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Entendido"),
            ),
          ],
        ),
      );
      return; // No abre el modal
    }

    // 4. Si pasa todas las validaciones, abrimos el modal normalmente
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => const FormularioSubirRetiroModal(),
    );
  }
}

// ----------------------------------------------------
// MODAL DE SUBIDA 
// ----------------------------------------------------
class FormularioSubirRetiroModal extends StatefulWidget {
  const FormularioSubirRetiroModal({super.key});

  @override
  State<FormularioSubirRetiroModal> createState() => _FormularioSubirRetiroModalState();
}

class _FormularioSubirRetiroModalState extends State<FormularioSubirRetiroModal> {
  File? _imagenSeleccionada;
  String? _appSeleccionada;
  bool _compartirPublicamente = false;
  bool _subiendo = false;

  // === FUNCIÓN PARA SELECCIONAR IMAGEN DE LA GALERÍA ===
  bool _isPickingImage = false; // Agrega esta variable arriba junto a tus estados

  Future<void> _seleccionarImagen() async {
    if (_isPickingImage) return; // Si ya está abierto, no hace nada

    setState(() {
      _isPickingImage = true;
    });

    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        setState(() {
          _imagenSeleccionada = File(image.path);
        });
      }
    } catch (e) {
      debugPrint("Error al abrir la galería: $e");
    } finally {
      setState(() {
        _isPickingImage = false; // Liberamos el bloqueo al terminar
      });
    }
  }

  // === FUNCIÓN PARA MOSTRAR EL ANUNCIO DESPUÉS DE SUBIR ===
  void _mostrarAnuncioDespuesDeSubir() {
    // AQUÍ INTEGRAS TU CÓDIGO DE GOOGLE MOBILE ADS (ADMOB)
    AdsService.mostrarAnuncioRecompensado(
      onUserEarnedReward: () {
        // Aquí puedes hacer algo extra si quieres premiarlo por ver el anuncio completo tras subir su foto,
        // por ejemplo, darle unos puntos de experiencia extra o boletos, o simplemente dejarlo vacío si solo querías mostrar el anuncio.
      },
    );
    print("Mostrando anuncio corto después de subir el comprobante...");
  }

  // === FUNCIÓN PRINCIPAL DE SUBIDA (SOLO VALIDA LA IMAGEN Y LA APP) ===
 // === FUNCIÓN PRINCIPAL DE SUBIDA ===
  Future<void> _subirRetiro() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // 1. Validar que haya seleccionado imagen y aplicación
    if (_imagenSeleccionada == null || _appSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Por favor selecciona una aplicación y una imagen")),
      );
      return;
    }

    try {
      // 2. VERIFICAR EL NIVEL ANTES DE PERMITIR SUBIR EL COMPROBANTE
      final userDoc = await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).get();
      if (!userDoc.exists) return;

      final userData = userDoc.data() as Map<String, dynamic>;
      int expTotal = userData['experiencia'] ?? 0;
      int nivelActual = userData['level'] ?? userData['nivel'] ?? 0; 

      // Validamos si es menor a Nivel 1 (necesita al menos 50 EXP)
      if (expTotal < 50 || nivelActual < 1) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("¡Necesitas ser al menos Nivel 1 para subir comprobantes! Sube de nivel viendo anuncios."),
            backgroundColor: Colors.red,
          ),
        );
        return; // Detenemos el proceso
      }

      setState(() {
        _subiendo = true;
      });

      // 3. CONVERTIR LA IMAGEN A BASE64 PARA FIRESTORE
      List<int> imageBytes = await _imagenSeleccionada!.readAsBytes();
      String base64Image = base64Encode(imageBytes);

      // 4. GUARDAR EL COMPROBANTE EN LA COLECCIÓN 'retiros'
      await FirebaseFirestore.instance.collection('retiros').add({
        'appName': _appSeleccionada,
        'compartidoPublicamente': _compartirPublicamente,
        'fecha': FieldValue.serverTimestamp(),
        'imageBase64': base64Image,
        'userEmail': user.email ?? 'Sin correo',
        'userId': user.uid,
      });

      // 5. OTORGAR EXPERIENCIA (+50 EXP) Y CALCULAR EL NIVEL REAL SEGÚN LA TABLA
      int nuevaExp = expTotal + 50;
      
      int nuevoNivelCalculado = 0;
      if (nuevaExp >= 4000) {
        nuevoNivelCalculado = 10;
      } else if (nuevaExp >= 3000) {
        nuevoNivelCalculado = 9;
      } else if (nuevaExp >= 2300) {
        nuevoNivelCalculado = 8;
      } else if (nuevaExp >= 1700) {
        nuevoNivelCalculado = 7;
      } else if (nuevaExp >= 1200) {
        nuevoNivelCalculado = 6;
      } else if (nuevaExp >= 800) {
        nuevoNivelCalculado = 5;
      } else if (nuevaExp >= 500) {
        nuevoNivelCalculado = 4;
      } else if (nuevaExp >= 300) {
        nuevoNivelCalculado = 3;
      } else if (nuevaExp >= 150) {
        nuevoNivelCalculado = 2;
      } else if (nuevaExp >= 50) {
        nuevoNivelCalculado = 1;
      } else {
        nuevoNivelCalculado = 0;
      }

      await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).update({
        'experiencia': FieldValue.increment(50),
        'level': nuevoNivelCalculado,
        'nivel': nuevoNivelCalculado,
      });

      if (!mounted) return;

      Navigator.pop(context); // Cierra el modal inferior
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("¡Comprobante subido con éxito! +50 EXP")),
      );

      // 6. MOSTRAR ANUNCIO DESPUÉS DE SUBIR
      _mostrarAnuncioDespuesDeSubir();

    } catch (e) {
      print("Error al subir comprobante: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error al subir: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _subiendo = false;
        });
      }
    }
  }

  // === 4. PARTE VISUAL (EL BUILD QUE ME PASASTE) ===
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Subir Prueba de Pago",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            
            GestureDetector(
              onTap: _seleccionarImagen,
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey),
                ),
                child: _imagenSeleccionada != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(_imagenSeleccionada!, fit: BoxFit.cover),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate, size: 50, color: Colors.grey),
                          Text("Toca para seleccionar captura"),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('apps').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                var apps = snapshot.data!.docs;
                List<DropdownMenuItem<String>> appItems = apps.map((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String nombreApp = data['nombre'] ?? 'App';
                  return DropdownMenuItem<String>(
                    value: nombreApp,
                    child: Text(nombreApp),
                  );
                }).toList();

                return DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: "Selecciona la Aplicación",
                    border: OutlineInputBorder(),
                  ),
                  items: appItems,
                  value: _appSeleccionada,
                  onChanged: (value) {
                    setState(() {
                      _appSeleccionada = value;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 20),

            SwitchListTile(
              title: const Text("Compartir con la comunidad"),
              subtitle: const Text("Permitir que otros usuarios vean esta prueba"),
              value: _compartirPublicamente,
              onChanged: (value) {
                setState(() {
                  _compartirPublicamente = value;
                });
              },
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _subiendo ? null : _subirRetiro,
              child: _subiendo
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Guardar y Subir"),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}