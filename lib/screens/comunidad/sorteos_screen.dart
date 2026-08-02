import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:money_rain/services/ads_service.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';

class SorteosScreen extends StatefulWidget {
  const SorteosScreen({super.key});

  @override
  State<SorteosScreen> createState() => _SorteosScreenState();
}

class _SorteosScreenState extends State<SorteosScreen> {
  // Control de tiempo para el cooldown de 1 minuto por sorteo
  final Map<String, DateTime> _ultimosAnunciosTiempos = {};
  
  // Bandera global para evitar múltiples clics simultáneos mientras carga un anuncio
  bool _cargandoAnuncio = false;

  // Variables para el Banner Ad inferior
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _cargarBannerAd();
  }

  void _cargarBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', // ID de prueba de AdMob
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isBannerAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          _bannerAd = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (userId.isEmpty) return const Scaffold(body: Center(child: Text("No autenticado")));

    return Scaffold(
      appBar: AppBar(title: const Text("Sorteos Semanales")),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('usuarios').doc(userId).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          var userDoc = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          int nivelUsuario = userDoc['nivel'] ?? userDoc['level'] ?? 0;

          // Lógica de reinicio semanal (Domingos)
          DateTime hoy = DateTime.now();
          if (hoy.weekday == DateTime.sunday) {
            Timestamp? ultimoReset = userDoc['ultimoReset'] as Timestamp?;
            DateTime fechaReset = ultimoReset?.toDate() ?? DateTime(2000);
            if (fechaReset.day != hoy.day || fechaReset.month != hoy.month) {
              Map<String, dynamic> resetData = {
                'ultimoReset': FieldValue.serverTimestamp(),
              };
              for (var sorteo in NivelUtils.listaSorteos) {
                resetData[sorteo['campoBoletos']] = 0;
              }
              // También reseteamos el sorteo especial si lo hubiera
              resetData['boletos_sorteo_especial'] = 0;

              FirebaseFirestore.instance.collection('usuarios').doc(userId).update(resetData);
            }
          }

          List<Widget> widgetsSorteos = [];

         // 💡 BARRA DESPLEGABLE (EXPANDIBLE) PARA EL AVISO
          widgetsSorteos.add(
            Container(
              margin: const EdgeInsets.only(bottom: 16.0),
              decoration: BoxDecoration(
                color: Colors.purple[50],
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(color: Colors.purple.shade200),
              ),
              child: ExpansionTile(
                leading: const Icon(Icons.info_outline, color: Colors.purple),
                title: const Text(
                  "Información importante sobre los Sorteos",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple,
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildBulletItem(Icons.event, "Los sorteos son todos los Sábados en los en vivos del canal."),
                        _buildBulletItem(Icons.refresh, "Los boletos acumulados se reinician cada domingo."),
                        _buildBulletItem(Icons.notifications_active, "Tienes 1 semana para reclamar tu premio si ganas (revisa tus notificaciones)."),
                        _buildBulletItem(Icons.people, "A más usuarios participantes, más sorteos se realizaran en los en vivo."),
                        _buildBulletItem(Icons.local_activity, "¡Más boletos significan más probabilidades de ganar. Mucha suerte!"),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

          // Luego mapeamos los sorteos normales como ya lo tenías
          widgetsSorteos.addAll(NivelUtils.listaSorteos.map((sorteo) {
            return _buildSorteoCard(
              context: context,
              userId: userId,
              userDoc: userDoc,
              titulo: sorteo['titulo'],
              nivelRequerido: sorteo['nivelRequerido'],
              nivelActualUsuario: nivelUsuario,
              campoBoletos: sorteo['campoBoletos'],
              maxBoletosDiarios: sorteo['maxBoletosDiarios'],
            );
          }).toList());

          // ==========================================
          // TARJETA DE SORTEO ESPECIAL (Futuro / Administrable)
          // ==========================================
          // Puedes controlar si está activo mediante un campo en Firestore o por defecto bloqueado (`false`)
          bool sorteoEspecialActivo = userDoc['sorteo_especial_activo'] ?? false; 

          widgetsSorteos.add(
            _buildSorteoEspecialCard(
              context: context,
              userId: userId,
              userDoc: userDoc,
              isActivo: sorteoEspecialActivo,
            ),
          );

          // >>> AQUÍ AÑADIMOS EL AVISO LEGAL REQUERIDO POR POLÍTICAS <<<
          widgetsSorteos.add(
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
              child: Text(
                "Nota: Google no es patrocinador, sponsor ni está asociado de ninguna manera con los sorteos o premios realizados en esta aplicación.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color.fromARGB(255, 0, 0, 0),
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          );

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: widgetsSorteos,
          );
        },
      ),
      bottomNavigationBar: _isBannerAdLoaded && _bannerAd != null
          ? SafeArea(
              child: Container(
                alignment: Alignment.center,
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildSorteoCard({
    required BuildContext context,
    required String userId,
    required Map<String, dynamic> userDoc,
    required String titulo,
    required int nivelRequerido,
    required int nivelActualUsuario,
    required String campoBoletos,
    required int maxBoletosDiarios,
  }) {
    bool desbloqueado = nivelActualUsuario >= nivelRequerido;
    int boletosActuales = userDoc[campoBoletos] ?? 0;

    Map<String, dynamic> intentosDiarios = userDoc['intentos_sorteos_diarios'] ?? {};
    int boletosHoy = intentosDiarios[campoBoletos]?['cantidad'] ?? 0;
    
    String fechaUltima = intentosDiarios[campoBoletos]?['fecha'] ?? '';
    DateTime hoy = DateTime.now();
    String fechaHoyStr = "${hoy.year}-${hoy.month}-${hoy.day}";

    if (fechaUltima != fechaHoyStr) {
      boletosHoy = 0;
    }

    bool alcanzoLimiteHoy = boletosHoy >= maxBoletosDiarios;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: desbloqueado ? 3 : 1,
      color: desbloqueado ? Colors.white : Colors.grey[200],
      child: ListTile(
        leading: Icon(
          desbloqueado ? Icons.confirmation_number : Icons.lock,
          color: desbloqueado ? Colors.purple : Colors.grey,
          size: 30,
        ),
        title: Text(
          titulo,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: desbloqueado ? Colors.black87 : Colors.grey[600],
          ),
        ),
        subtitle: Text(
          desbloqueado
              ? (alcanzoLimiteHoy
                  ? "¡Has alcanzado tus 3 boletos de hoy para este sorteo!"
                  : "Boletos de hoy: $boletosHoy/$maxBoletosDiarios (Ver anuncio)")
              : "🔓 Se desbloquea en el Nivel $nivelRequerido",
          style: TextStyle(fontSize: 12, color: desbloqueado ? Colors.black54 : Colors.red[300]),
        ),
        trailing: Text(
          "$boletosActuales total",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: desbloqueado ? Colors.purple[800] : Colors.grey,
          ),
        ),
        enabled: desbloqueado && !alcanzoLimiteHoy && !_cargandoAnuncio,
        onTap: (!desbloqueado || alcanzoLimiteHoy)
            ? () {
                if (!desbloqueado) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Debes alcanzar el Nivel $nivelRequerido para desbloquear este sorteo.')),
                  );
                } else if (alcanzoLimiteHoy) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ya viste los 3 anuncios permitidos para hoy en este sorteo.')),
                  );
                }
              }
            : () async {
                if (_cargandoAnuncio) return;

                setState(() {
                  _cargandoAnuncio = true;
                });

                // Validar Cooldown de 1 minuto
                DateTime ahora = DateTime.now();
                if (_ultimosAnunciosTiempos.containsKey(campoBoletos)) {
                  DateTime ultimoTiempo = _ultimosAnunciosTiempos[campoBoletos]!;
                  Duration diferencia = ahora.difference(ultimoTiempo);
                  if (diferencia.inSeconds < 60) {
                    int segundosRestantes = 60 - diferencia.inSeconds;
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('⏳ Espera $segundosRestantes segundos antes de ver el siguiente anuncio.'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    }
                    setState(() { _cargandoAnuncio = false; });
                    return;
                  }
                }

                AdsService.mostrarAnuncioRecompensado(
                  onUserEarnedReward: () async {
                    int nuevoConteoHoy = boletosHoy + 1;
                    
                    _ultimosAnunciosTiempos[campoBoletos] = DateTime.now();

                    await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                      campoBoletos: FieldValue.increment(1),
                      'intentos_sorteos_diarios.$campoBoletos': {
                        'cantidad': nuevoConteoHoy,
                        'fecha': fechaHoyStr,
                      },
                      'anunciosVistosTotal': FieldValue.increment(1), // 👈 Agrégalo aquí
                    });
                  },
                );

                // Liberar bloqueo temporal
                Future.delayed(const Duration(seconds: 2), () {
                  if (mounted) {
                    setState(() { _cargandoAnuncio = false; });
                  }
                });
              },
      ),
    );
  }

  Widget _buildBulletItem(IconData icon, String texto) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.purple),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  // Widget para el Sorteo Especial Futuro
  Widget _buildSorteoEspecialCard({
    required BuildContext context,
    required String userId,
    required Map<String, dynamic> userDoc,
    required bool isActivo,
  }) {
    int boletosEspeciales = userDoc['boletos_sorteo_especial'] ?? 0;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: isActivo ? 4 : 1,
      color: isActivo ? Colors.amber[50] : Colors.grey[200],
      child: ListTile(
        leading: Icon(
          isActivo ? Icons.star : Icons.lock_clock,
          color: isActivo ? Colors.amber[800] : Colors.grey,
          size: 30,
        ),
        title: Text(
          "🎁 Sorteo Especial (Próximamente)",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isActivo ? Colors.black87 : Colors.grey[600],
          ),
        ),
        subtitle: Text(
          isActivo 
              ? "¡Activo por tiempo limitado! Gana boletos especiales"
              : "🔒 Disponible en futuros eventos y sorpresas",
          style: TextStyle(fontSize: 12, color: isActivo ? Colors.amber[900] : Colors.grey[600]),
        ),
        trailing: Text(
          "$boletosEspeciales total",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isActivo ? Colors.amber[900] : Colors.grey,
          ),
        ),
        enabled: isActivo && !_cargandoAnuncio,
        onTap: !isActivo
            ? () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Este sorteo especial aún está bloqueado. ¡Mantente atento a los avisos!')),
                );
              }
            : () async {
                // Lógica del anuncio para el sorteo especial cuando lo habilites
                if (_cargandoAnuncio) return;
                setState(() { _cargandoAnuncio = true; });

                AdsService.mostrarAnuncioRecompensado(
                  onUserEarnedReward: () async {
                    await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                      'boletos_sorteo_especial': FieldValue.increment(1),
                      'anunciosVistosTotal': FieldValue.increment(1), // 👈 Agrégalo aquí también
                    });
                  },
                );

                Future.delayed(const Duration(seconds: 2), () {
                  if (mounted) { setState(() { _cargandoAnuncio = false; }); }
                });
              },
      ),
    );
  }
}