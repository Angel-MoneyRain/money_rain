import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';

class JuegoPacmanScreen extends StatefulWidget {
  const JuegoPacmanScreen({super.key});

  @override
  State<JuegoPacmanScreen> createState() => _JuegoPacmanScreenState();
}

class _JuegoPacmanScreenState extends State<JuegoPacmanScreen> with SingleTickerProviderStateMixin {
  late AnimationController _gameController;

  double playerX = 160.0;
  double playerY = 150.0;
  final double playerSize = 35.0;
  double speed = 4.5; 
  String direccion = 'detenido'; 

  List<Point<double>> monedas = [];
  final double monedaSize = 16.0;

  double fantasmaX = 50.0;
  double fantasmaY = 50.0;
  double fantasmaSpeed = 2.0;

  int score = 0;
  int recordPersonal = 0;
  bool isGameOver = false;
  bool isPlaying = false;
  bool isPaused = false;

  double areaAnchoJuego = 320.0;
  double areaAltoJuego = 320.0;

  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;
  bool _anuncioVistoEstaPartida = false;

  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    _gameController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(_updateGame);

    _cargarRecordUsuario();
    _cargarAnuncioJuego();
    _cargarBannerInferior();
  }

  Future<void> _cargarRecordUsuario() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('usuarios').doc(currentUser.uid).get();
        if (doc.exists && mounted) {
          setState(() {
            recordPersonal = doc.data()?['recordLaberinto'] ?? 0;
          });
        }
      } catch (e) {
        debugPrint("Error al cargar récord: $e");
      }
    }
  }

  void _cargarAnuncioJuego() {
    RewardedAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/5224354917',
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          if (mounted) {
            setState(() {
              _rewardedAd = ad;
              _isAdLoaded = true;
            });
          }
        },
        onAdFailedToLoad: (LoadAdError error) {
          if (mounted) {
            setState(() {
              _isAdLoaded = false;
            });
          }
        },
      ),
    );
  }

  void _cargarBannerInferior() {
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111',
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          if (mounted) {
            setState(() {
              _isBannerLoaded = true;
            });
          }
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          ad.dispose();
          debugPrint('Error al cargar banner de laberinto: $error');
        },
      ),
    );
    _bannerAd?.load();
  }

  void _generarMonedas() {
    monedas.clear();
    final random = Random();
    
    double maxX = areaAnchoJuego - monedaSize - 25;
    double maxY = areaAltoJuego - monedaSize - 55;

    if (maxX < 80) maxX = 250;
    if (maxY < 80) maxY = 200;

    for (int i = 0; i < 8; i++) {
      double rx = 20.0 + random.nextDouble() * (maxX - 20.0);
      double ry = 20.0 + random.nextDouble() * (maxY - 20.0);
      monedas.add(Point(rx, ry));
    }
  }

  void _iniciarJuego() {
    setState(() {
      score = 0;
      playerX = areaAnchoJuego / 2;
      playerY = areaAltoJuego / 2;
      fantasmaX = 40.0;
      fantasmaY = 40.0;
      direccion = 'derecha';
      isGameOver = false;
      isPlaying = true;
      isPaused = false;
      _anuncioVistoEstaPartida = false;

      _generarMonedas();
    });
    _gameController.repeat();
  }

  void _alternarPausa() {
    setState(() {
      isPaused = !isPaused;
    });

    if (isPaused) {
      _gameController.stop();
    } else {
      _gameController.repeat();
    }
  }

  void _manejarPanUpdate(DragUpdateDetails details) {
    if (!isPlaying || isPaused) return;

    const double umbralSensibilidad = 1.2; 
    double dx = details.delta.dx;
    double dy = details.delta.dy;

    if (dx.abs() < umbralSensibilidad && dy.abs() < umbralSensibilidad) return;

    if (dx.abs() > dy.abs()) {
      if (dx > 0) {
        if (direccion != 'derecha') setState(() => direccion = 'derecha');
      } else {
        if (direccion != 'izquierda') setState(() => direccion = 'izquierda');
      }
    } else {
      if (dy > 0) {
        if (direccion != 'abajo') setState(() => direccion = 'abajo');
      } else {
        if (direccion != 'arriba') setState(() => direccion = 'arriba');
      }
    }
  }

  void _updateGame() {
    if (!isPlaying || isGameOver || isPaused) return;

    setState(() {
      if (direccion == 'arriba') playerY -= speed;
      if (direccion == 'abajo') playerY += speed;
      if (direccion == 'izquierda') playerX -= speed;
      if (direccion == 'derecha') playerX += speed;

      if (playerX < 5) playerX = 5;
      if (playerX > areaAnchoJuego - playerSize - 5) playerX = areaAnchoJuego - playerSize - 5;
      if (playerY < 5) playerY = 5;
      if (playerY > areaAltoJuego - playerSize - 5) playerY = areaAltoJuego - playerSize - 5;

      if (fantasmaX < playerX) fantasmaX += fantasmaSpeed;
      if (fantasmaX > playerX) fantasmaX -= fantasmaSpeed;
      if (fantasmaY < playerY) fantasmaY += fantasmaSpeed;
      if (fantasmaY > playerY) fantasmaY -= fantasmaSpeed;

      double distanciaFantasma = sqrt(pow(playerX - fantasmaX, 2) + pow(playerY - fantasmaY, 2));
      if (distanciaFantasma < 22) {
        _gameOver();
        return;
      }

      monedas.removeWhere((moneda) {
        double centroPlayerX = playerX + (playerSize / 2);
        double centroPlayerY = playerY + (playerSize / 2);
        double centroMonedaX = moneda.x + (monedaSize / 2);
        double centroMonedaY = moneda.y + (monedaSize / 2);

        double distanciaMoneda = sqrt(pow(centroPlayerX - centroMonedaX, 2) + pow(centroPlayerY - centroMonedaY, 2));
        
        if (distanciaMoneda < 35) {
          score += 3; // MODIFICADO: Cada bolita ahora otorga 3 puntos
          return true;
        }
        return false;
      });

      if (monedas.isEmpty) {
        _generarMonedas();
      }
    });
  }

  Future<void> _gameOver() async {
    isGameOver = true;
    isPlaying = false;
    isPaused = false;
    _gameController.stop();

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      try {
        final userRef = FirebaseFirestore.instance.collection('usuarios').doc(currentUser.uid);
        final doc = await userRef.get();

        if (doc.exists) {
          int recordActual = doc.data()?['recordLaberinto'] ?? 0;
          if (score > recordActual) {
            await userRef.update({
              'recordLaberinto': score,
            });
            setState(() {
              recordPersonal = score;
            });
          }
        }
      } catch (e) {
        debugPrint("Error al actualizar récord de laberinto: $e");
      }
    }
  }

  Future<void> _reclamarExperienciaPorAnuncio() async {
    if (_anuncioVistoEstaPartida) return;

    int expGanada = score ~/ 100; 
    if (expGanada <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Necesitas al menos 100 puntos para ganar experiencia.')),
      );
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      try {
        final userRef = FirebaseFirestore.instance.collection('usuarios').doc(currentUser.uid);
        
        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final snapshot = await transaction.get(userRef);
          if (!snapshot.exists) return;

          int expActual = snapshot.data()?['experiencia'] ?? 0;
          int nuevaExp = expActual + expGanada;
          var progreso = NivelUtils.obtenerProgresoNivel(nuevaExp);
          int nuevoNivel = progreso['nivel'];

          transaction.update(userRef, {
            'experiencia': nuevaExp,
            'level': nuevoNivel,
            'nivel': nuevoNivel,
            'anunciosVistosTotal': FieldValue.increment(1),
          });
        });

        setState(() {
          _anuncioVistoEstaPartida = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('¡Has reclamado +$expGanada de Experiencia con éxito!')),
        );
      } catch (e) {
        debugPrint("Error al sumar experiencia: $e");
      }
    }
  }

  @override
  void dispose() {
    _gameController.dispose();
    _rewardedAd?.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    int expCalculada = score ~/ 100;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Come y Escapa', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1F1F1F),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.emoji_events, color: Colors.amber, size: 20),
                      const SizedBox(width: 5),
                      Text(
                        'Récord: $recordPersonal',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                      ),
                    ],
                  ),
                  if (isPlaying)
                    IconButton(
                      onPressed: _alternarPausa,
                      icon: Icon(
                        isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        color: isPaused ? Colors.greenAccent : const Color.fromARGB(255, 255, 76, 76),
                        size: 28,
                      ),
                      tooltip: isPaused ? 'Reanudar' : 'Pausar',
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFF1F1F1F),
                        padding: const EdgeInsets.all(6),
                      ),
                    ),
                  Text(
                    'Puntos: $score',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.purpleAccent),
                  ),
                ],
              ),
            ),

            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1F1F1F),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.indigoAccent.withOpacity(0.3)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.swipe, color: Colors.greenAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'Desliza en cualquier dirección para mover al personaje',
                    style: TextStyle(color: Color.fromARGB(255, 255, 221, 0), fontSize: 12),
                  ),
                ],
              ),
            ),

            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  areaAnchoJuego = constraints.maxWidth - 20;
                  areaAltoJuego = constraints.maxHeight;

                  if (monedas.isEmpty && !isPlaying) {
                    _generarMonedas();
                  }

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: _manejarPanUpdate,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: double.infinity,
                      height: double.infinity,
                      clipBehavior: Clip.hardEdge,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        border: Border.all(color: Colors.indigoAccent.withOpacity(0.4), width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Stack(
                        children: [
                          for (var moneda in monedas)
                            Positioned(
                              left: moneda.x.clamp(10.0, areaAnchoJuego - monedaSize - 10),
                              top: moneda.y.clamp(10.0, areaAltoJuego - monedaSize - 35),
                              child: Container(
                                width: monedaSize,
                                height: monedaSize,
                                decoration: const BoxDecoration(
                                  color: Colors.amber,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          Positioned(
                            left: playerX,
                            top: playerY,
                            child: SizedBox(
                              width: playerSize,
                              height: playerSize,
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/games/dinorain/DinoRain.gif',
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => const Icon(
                                    Icons.circle,
                                    size: 30,
                                    color: Colors.yellow,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: fantasmaX,
                            top: fantasmaY,
                            child: Container(
                              width: playerSize,
                              height: playerSize,
                              decoration: const BoxDecoration(
                                color: Colors.redAccent,
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Icon(Icons.pest_control, size: 20, color: Colors.white),
                              ),
                            ),
                          ),
                          if (isPaused)
                            Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2C2C2C).withOpacity(0.9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.amberAccent, width: 1.5),
                                ),
                                child: const Text(
                                  '⏸ JUEGO PAUSADO',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amberAccent,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ),
                          if (!isPlaying)
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                margin: const EdgeInsets.symmetric(horizontal: 20),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2C2C2C),
                                  borderRadius: BorderRadius.circular(15),
                                  boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      isGameOver ? '¡Atrapado!' : 'Come y Escapa',
                                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.yellow),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Tu récord actual: $recordPersonal',
                                      style: const TextStyle(fontSize: 16, color: Colors.amberAccent, fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 5),
                                    if (isGameOver) ...[
                                      Text('Puntuación final: $score', style: const TextStyle(fontSize: 18, color: Colors.white70)),
                                      const SizedBox(height: 5),
                                      Text(
                                        'EXP disponible: +$expCalculada',
                                        style: const TextStyle(fontSize: 14, color: Colors.greenAccent, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                    const SizedBox(height: 20),
                                    // RESTAURADO: Color de botón original (Colors.indigo[700])
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo[700]),
                                      onPressed: _iniciarJuego,
                                      child: Text(isGameOver ? 'Jugar de nuevo' : 'Comenzar Juego', style: const TextStyle(color: Colors.white)),
                                    ),
                                    if (isGameOver && _isAdLoaded && !_anuncioVistoEstaPartida) ...[
                                      const SizedBox(height: 10),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700]),
                                        onPressed: () {
                                          _rewardedAd?.show(
                                            onUserEarnedReward: (ad, reward) {
                                              _reclamarExperienciaPorAnuncio();
                                              _cargarAnuncioJuego();
                                            },
                                          );
                                        },
                                        icon: const Icon(Icons.play_circle_fill, color: Colors.white),
                                        label: Text('Ver anuncio y ganar +$expCalculada EXP', style: const TextStyle(color: Colors.white)),
                                      ),
                                    ] else if (_anuncioVistoEstaPartida) ...[
                                      const SizedBox(height: 10),
                                      const Text(
                                        '¡Experiencia reclamada con éxito!',
                                        style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                                      ),
                                    ]
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            if (isPlaying)
              Container(
                height: 60,
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF181818),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.indigoAccent.withOpacity(0.2)),
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: _manejarPanUpdate,
                  child: const Center(
                    child: Text(
                      '🎮 Desliza aquí o en la pantalla para moverte',
                      style: TextStyle(color: Color.fromARGB(255, 1, 255, 31), fontSize: 13, fontStyle: FontStyle.italic),
                    ),
                  ),
                ),
              ),

            if (_isBannerLoaded && _bannerAd != null)
              SizedBox(
                height: _bannerAd!.size.height.toDouble(),
                width: _bannerAd!.size.width.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              )
            else
              Container(
                height: 50,
                color: const Color(0xFF1F1F1F),
                alignment: Alignment.center,
                child: const Text(
                  "Cargando anuncio...",
                  style: TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ),
          ],
        ),
      ),
    );
  }
}