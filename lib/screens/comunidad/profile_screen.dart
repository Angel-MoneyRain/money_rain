import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/screens/comunidad/admin_reportes_screen.dart';
import 'package:money_rain/screens/comunidad/mis_apps_screen.dart';
import 'package:money_rain/screens/comunidad/mis_retiros_screen.dart';
import 'package:money_rain/screens/pantalla_principal_apps/apps_screen.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';
import 'package:money_rain/screens/info/nivel_info_screen.dart'; // 👈 1. Importamos la pantalla de información de niveles
import '../utils/personalizacion_config.dart';
import 'package:money_rain/screens/comunidad/admin_sorteos_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _cargarBannerAd();
  }

  void _cargarBannerAd() {
    const String adUnitIdBannerPrueba = 'ca-app-pub-3940256099942544/6300978111';

    _bannerAd = BannerAd(
      adUnitId: adUnitIdBannerPrueba,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          setState(() {
            _isBannerAdLoaded = true;
          });
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          debugPrint('Falló al cargar el banner en ProfileScreen: $error');
          ad.dispose();
        },
      ),
    );

    _bannerAd?.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  // Lógica para acumular cambios de nombre según los niveles alcanzados (2, 4, 6, 8, 10)
  Future<void> _verificarYAcumularCambiosNombre(String userId, int nivelActual, Map<String, dynamic> userDoc) async {
    int ultimoNivelVerificado = userDoc['ultimoNivelVerificadoCambio'] ?? 0;
    int cambiosActuales = userDoc['cambiosNombreDisponibles'] ?? 0;

    // Lista de niveles que otorgan cambios de nombre
    List<int> nivelesClave = [2, 4, 6, 8, 10];
    int nuevosCambiosAOtorgar = 0;

    for (int nivel in nivelesClave) {
      if (nivelActual >= nivel && ultimoNivelVerificado < nivel) {
        // Otorgamos 1 cambio por cada nivel clave superado que no se había registrado
        nuevosCambiosAOtorgar++;
      }
    }

    if (nuevosCambiosAOtorgar > 0) {
      // Calculamos cuál es el nuevo nivel máximo verificado
      int maxNivelAlcanzado = ultimoNivelVerificado;
      for (int nivel in nivelesClave) {
        if (nivelActual >= nivel && nivel > maxNivelAlcanzado) {
          maxNivelAlcanzado = nivel;
        }
      }

      await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
        'cambiosNombreDisponibles': cambiosActuales + nuevosCambiosAOtorgar,
        'ultimoNivelVerificadoCambio': maxNivelAlcanzado,
      });
    }
  }

  // Método para mostrar el diálogo de cambio de nombre
  void _mostrarDialogoCambiarNombre(BuildContext context, String userId, String nombreActual, int cambiosDisponibles) {
    if (cambiosDisponibles <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔒 No tienes cambios de nombre disponibles. Sube a nivel 2, 4, 6, 8 o 10 para conseguirlos.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final TextEditingController controladorNombre = TextEditingController(text: nombreActual);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Cambiar Nombre de Usuario"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Tienes $cambiosDisponibles ${cambiosDisponibles == 1 ? 'cambio disponible' : 'cambios disponibles'}."),
              const SizedBox(height: 12),
              TextField(
                controller: controladorNombre,
                decoration: const InputDecoration(
                  labelText: "Nuevo nombre",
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
              style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
              onPressed: () async {
                String nuevoNombre = controladorNombre.text.trim();
                if (nuevoNombre.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('El nombre no puede estar vacío.')),
                  );
                  return;
                }

                // Actualizamos el nombre, restamos 1 cambio disponible
                await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                  'nombreUsuario': nuevoNombre,
                  'cambiosNombreDisponibles': cambiosDisponibles - 1,
                });

                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('¡Nombre actualizado con éxito! 🎉', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green),
                );
              },
              child: const Text("Guardar"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final String userId = user?.uid ?? '';
    
    if (userId.isEmpty) {
      return const Scaffold(
        body: Center(child: Text("No autenticado")),
      );
    }

    final List<String> correosAdmin = [
      "angello274619@gmail.com",
      "otro_colaborador@gmail.com",
      "quien_quieras@gmail.com",
    ];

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
          int expTotal = userDoc['experiencia'] ?? 0;
          int cambiosNombreDisponibles = userDoc['cambiosNombreDisponibles'] ?? 0;
          // 👇 Añade esta línea para que revise y limpie la racha si expiró al abrir el perfil
          verificarYActualizarRachaSiExpiro(userId, userDoc);

          // Obtenemos los datos de progreso usando la utilidad centralizada[cite: 6]
          var progreso = NivelUtils.obtenerProgresoNivel(expTotal);
          int nivelActual = progreso['nivel'];
          double porcentajeBarra = progreso['porcentaje'];
          int expActualNivel = progreso['expActualNivel'];
          bool esMaximo = progreso['esMaximo'];
          int expSiguienteNivel = esMaximo ? 4000 : progreso['expSiguienteNivel'];

          // Verificamos de forma asíncrona si acumuló nuevos cambios por subir de nivel
          _verificarYAcumularCambiosNombre(userId, nivelActual, userDoc);

          // Obtenemos las rachas desde Firestore
          int rachaActual = userDoc['rachaCheckIn'] ?? 0;
          int rachaMaxima = userDoc['rachaMaxima'] ?? rachaActual;
          if (rachaActual > rachaMaxima) {
            rachaMaxima = rachaActual;
            FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
              'rachaMaxima': rachaMaxima,
            });
          }

          String bannerActual = userDoc['bannerUrl'] ?? 'assets/images/banners/Nivel1/banner1_1.png';
          String avatarActual = userDoc['avatarUrl'] ?? 'assets/images/avatares/Nivel1/avatar1_1.png';

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // === TARJETA DE BIENVENIDA CON AVATAR Y RACHAS ===
                      Card(
                        elevation: 3,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Column(
                          children: [
                            GestureDetector(
                              onTap: () => _mostrarSelectorPersonalizado(context, 'banner', nivelActual, userId),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Image.asset(
                                    bannerActual,
                                    height: 120,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                  Container(
                                    height: 120,
                                    color: Colors.black.withOpacity(0.2),
                                    alignment: Alignment.topRight,
                                    padding: const EdgeInsets.all(8),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.edit, color: Colors.white, size: 12),
                                          SizedBox(width: 4),
                                          Text("Cambiar banner", style: TextStyle(color: Colors.white, fontSize: 10)),
                                        ],
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => _mostrarSelectorPersonalizado(context, 'avatar', nivelActual, userId),
                                    child: Stack(
                                      alignment: Alignment.bottomRight,
                                      children: [
                                        CircleAvatar(
                                          radius: 36,
                                          backgroundColor: Colors.white,
                                          child: CircleAvatar(
                                            radius: 34,
                                            backgroundColor: Colors.purple.withOpacity(0.2),
                                            backgroundImage: AssetImage(avatarActual),
                                          ),
                                        ),
                                        const CircleAvatar(
                                          radius: 12,
                                          backgroundColor: Colors.purple,
                                          child: Icon(Icons.edit, size: 12, color: Colors.white),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            
                            // Cuerpo de la tarjeta con opción de cambiar nombre integrada
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        "¡Huuuola $nombreUsuario!",
                                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.purple),
                                      ),
                                      const SizedBox(width: 6),
                                      // Botón / Icono para cambiar nombre con indicador de acumulados
                                      Tooltip(
                                        message: cambiosNombreDisponibles > 0 
                                            ? "Tienes $cambiosNombreDisponibles cambios de nombre disponibles" 
                                            : "Gana cambios subiendo a nivel 2, 4, 6, 8 y 10",
                                        child: InkWell(
                                          onTap: () => _mostrarDialogoCambiarNombre(context, userId, nombreUsuario, cambiosNombreDisponibles),
                                          child: Stack(
                                            alignment: Alignment.topRight,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: cambiosNombreDisponibles > 0 ? Colors.purple.shade50 : Colors.grey.shade200,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  Icons.edit, 
                                                  size: 16, 
                                                  color: cambiosNombreDisponibles > 0 ? Colors.purple : Colors.grey,
                                                ),
                                              ),
                                              if (cambiosNombreDisponibles > 0)
                                                Container(
                                                  padding: const EdgeInsets.all(4),
                                                  decoration: const BoxDecoration(
                                                    color: Colors.red,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Text(
                                                    '$cambiosNombreDisponibles',
                                                    style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  
                                  // Indicador de Rachas
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.orange.shade50,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: Colors.orange.shade200),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.local_fire_department, color: Colors.orange.shade800, size: 16),
                                            const SizedBox(width: 4),
                                            Text(
                                              "Racha: $rachaActual días",
                                              style: TextStyle(color: Colors.orange.shade900, fontWeight: FontWeight.bold, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.shade50,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: Colors.amber.shade300),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.emoji_events, color: Colors.amber, size: 16),
                                            const SizedBox(width: 4),
                                            Text(
                                              "Récord: $rachaMaxima días",
                                              style: TextStyle(color: Colors.amber.shade900, fontWeight: FontWeight.bold, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  
                                  const Divider(height: 20),
                                  
                                  // === SECCIÓN DE NIVEL INTERACTIVA ===
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (context) => const NivelInfoScreen()),
                                      );
                                    },
                                    child: Container(
                                      color: Colors.transparent, // Asegura que detecte los taps en todo el recuadro
                                      child: Column(
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    "Nivel $nivelActual",
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.purple),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  const Icon(Icons.info_outline, size: 14, color: Colors.purple),
                                                ],
                                              ),
                                              Text(
                                                "$expActualNivel / ${esMaximo ? 'MAX' : expSiguienteNivel} EXP",
                                                style: const TextStyle(color: Color.fromARGB(255, 0, 146, 49), fontSize: 11, fontWeight: FontWeight.w500),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(6),
                                            child: LinearProgressIndicator(
                                              value: porcentajeBarra,
                                              minHeight: 8,
                                              backgroundColor: Colors.grey[200],
                                              valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              esMaximo 
                                                ? "¡Nivel máximo alcanzado! 🚀" 
                                                : "Faltan ${expSiguienteNivel - expActualNivel} EXP para el siguiente nivel",
                                              style: const TextStyle(fontSize: 10, color: Color.fromARGB(255, 0, 146, 49)),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      const Text(
                        "Para ti",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.purple),
                      ),
                      const SizedBox(height: 12),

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
                                    : const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.purple),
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

                        Card(
                          elevation: 2,
                          child: ListTile(
                            leading: const Icon(Icons.card_giftcard, color: Colors.amber, size: 30),
                            title: const Text("Panel de Sorteos (Admin)"),
                            subtitle: const Text("Realiza los sorteos y elige ganadores"),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.amber),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const AdminSorteosScreen()),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],

                      Card(
                        elevation: 2,
                        child: ListTile(
                          leading: const Icon(Icons.star_rounded, color: Colors.amber, size: 32),
                          title: const Text("Mis Apps & Recordatorios"),
                          subtitle: const Text("Administra tus apps favoritas y activa alarmas diarias"),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.amber),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const MisAppsScreen()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),

                      Card(
                        elevation: 2,
                        child: ListTile(
                          leading: const Icon(Icons.account_balance_wallet, color: Colors.green, size: 30),
                          title: const Text("Mis Retiros"),
                          subtitle: const Text("Sube tus pruebas de pago y si quieres compartelas"),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.green),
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
                ),
              ),

              if (_isBannerAdLoaded && _bannerAd != null)
                SafeArea(
                  child: Container(
                    alignment: Alignment.center,
                    width: _bannerAd!.size.width.toDouble(),
                    height: _bannerAd!.size.height.toDouble(),
                    child: AdWidget(ad: _bannerAd!),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _mostrarSelectorPersonalizado(BuildContext context, String tipo, int nivelUsuario, String userId) {
    final esBanner = tipo == 'banner';
    final items = esBanner ? PersonalizacionConfig.listaBanners : PersonalizacionConfig.listaAvatares;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          height: MediaQuery.of(context).size.height * 0.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                esBanner ? "Elige tu Banner de Perfil" : "Elige tu Avatar",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                "Sube de nivel en MoneyRain para desbloquear más estilos exclusivos.",
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: esBanner ? 1 : 3,
                    childAspectRatio: esBanner ? 2.5 : 1.0,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    var item = items[index];
                    int nivelRequerido = item['nivelMinimo'];
                    bool desbloqueado = nivelUsuario >= nivelRequerido;

                    return GestureDetector(
                      onTap: () async {
                        if (!desbloqueado) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('🔒 Necesitas Nivel $nivelRequerido para desbloquear este diseño.')),
                          );
                          return;
                        }

                        String campoFirestore = esBanner ? 'bannerUrl' : 'avatarUrl';
                        await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                          campoFirestore: item['path'],
                        });

                        if (!context.mounted) return;
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('¡Diseño actualizado con éxito! 🎉')),
                        );
                      },
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Opacity(
                              opacity: desbloqueado ? 1.0 : 0.3,
                              child: Image.asset(
                                item['path'],
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              ),
                            ),
                          ),
                          if (!desbloqueado)
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.lock, color: Colors.white, size: 28),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Nivel $nivelRequerido",
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}