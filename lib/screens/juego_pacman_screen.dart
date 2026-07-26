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
  double speed = 4.0;
  String direccion = 'detenido'; 

  List<Point<double>> monedas = [];
  final double monedaSize = 16.0;

  double fantasmaX = 50.0;
  double fantasmaY = 50.0;
  double fantasmaSpeed = 2.0;

  int score = 0;
  int recordPersonal = 0; // Variable para almacenar el récord más alto
  bool isGameOver = false;
  bool isPlaying = false;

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

  // Cargar el récord más alto guardado en Firestore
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

  void _iniciarJuego() {
    setState(() {
      score = 0;
      playerX = 160.0;
      playerY = 180.0;
      fantasmaX = 40.0;
      fantasmaY = 40.0;
      direccion = 'derecha';
      isGameOver = false;
      isPlaying = true;
      _anuncioVistoEstaPartida = false;

      monedas.clear();
      final random = Random();
      for (int i = 0; i < 7; i++) {
        monedas.add(Point(40.0 + random.nextDouble() * 280.0, 40.0 + random.nextDouble() * 220.0));
      }
    });
    _gameController.repeat();
  }

  void _manejarPanUpdate(DragUpdateDetails details) {
    if (!isPlaying) return;
    if (details.delta.dx.abs() > details.delta.dy.abs()) {
      if (details.delta.dx > 0) {
        setState(() => direccion = 'derecha');
      } else {
        setState(() => direccion = 'izquierda');
      }
    } else {
      if (details.delta.dy > 0) {
        setState(() => direccion = 'abajo');
      } else {
        setState(() => direccion = 'arriba');
      }
    }
  }

  void _updateGame() {
    if (!isPlaying || isGameOver) return;

    setState(() {
      if (direccion == 'arriba') playerY -= speed;
      if (direccion == 'abajo') playerY += speed;
      if (direccion == 'izquierda') playerX -= speed;
      if (direccion == 'derecha') playerX += speed;

      if (playerX < 10) playerX = 10;
      if (playerX > 335) playerX = 335;
      if (playerY < 10) playerY = 10;
      if (playerY > 265) playerY = 265;

      if (fantasmaX < playerX) fantasmaX += fantasmaSpeed;
      if (fantasmaX > playerX) fantasmaX -= fantasmaSpeed;
      if (fantasmaY < playerY) fantasmaY += fantasmaSpeed;
      if (fantasmaY > playerY) fantasmaY -= fantasmaSpeed;

      double distanciaFantasma = sqrt(pow(playerX - fantasmaX, 2) + pow(playerY - fantasmaY, 2));
      if (distanciaFantasma < 22) {
        _gameOver();
      }

      monedas.removeWhere((moneda) {
        double distanciaMoneda = sqrt(pow(playerX - moneda.x, 2) + pow(playerY - moneda.y, 2));
        if (distanciaMoneda < 25) {
          score += 15;
          return true;
        }
        return false;
      });

      if (monedas.isEmpty) {
        final random = Random();
        for (int i = 0; i < 6; i++) {
          monedas.add(Point(40.0 + random.nextDouble() * 280.0, 40.0 + random.nextDouble() * 220.0));
        }
      }
    });
  }

  Future<void> _gameOver() async {
    isGameOver = true;
    isPlaying = false;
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

    // Fórmula ajustada a 1 EXP por cada 100 puntos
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
      appBar: AppBar(
        title: const Text('Laberinto Retro'),
        backgroundColor: Colors.indigo[800],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: GestureDetector(
                onPanUpdate: _manejarPanUpdate,
                child: Container(
                  color: Colors.black,
                  child: Stack(
                    children: [
                      // Puntuación actual y Récord personal superior
                      Positioned(
                        top: 15,
                        left: 20,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Puntos: $score',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.yellow),
                            ),
                            Text(
                              'Récord: $recordPersonal',
                              style: const TextStyle(fontSize: 14, color: Colors.amberAccent),
                            ),
                          ],
                        ),
                      ),
                      Center(
                        child: Container(
                          width: 380,
                          height: 310,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.indigoAccent, width: 2),
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.indigo[900],
                          ),
                          child: Stack(
                            children: [
                              for (var moneda in monedas)
                                Positioned(
                                  left: moneda.x.toDouble(),
                                  top: moneda.y.toDouble(),
                                  child: Container(
                                    width: monedaSize,
                                    height: monedaSize,
                                    decoration: const BoxDecoration(
                                      color: Colors.amber,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              // Personaje con GIF recortado en forma circular perfecta (ClipOval)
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
                            ],
                          ),
                        ),
                      ),
                      if (!isPlaying)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.grey[900],
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: Colors.indigo, width: 1.5),
                              boxShadow: [const BoxShadow(color: Colors.black54, blurRadius: 10)],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isGameOver ? '¡Atrapado!' : 'Laberinto Retro',
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.yellow),
                                ),
                                const SizedBox(height: 10),
                                if (isGameOver) ...[
                                  Text('Puntuación final: $score', style: const TextStyle(fontSize: 18, color: Colors.white)),
                                  const SizedBox(height: 3),
                                  Text('Mejor Récord: $recordPersonal', style: const TextStyle(fontSize: 14, color: Colors.amber)),
                                  const SizedBox(height: 5),
                                  Text(
                                    'EXP disponible: +$expCalculada', 
                                    style: const TextStyle(fontSize: 14, color: Colors.greenAccent, fontWeight: FontWeight.bold)
                                  ),
                                ],
                                const SizedBox(height: 20),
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
              ),
            ),
            Container(
              color: Colors.grey[900],
              padding: const EdgeInsets.symmetric(vertical: 12),
              alignment: Alignment.center,
              child: const Text(
                "🎮 Desliza en cualquier dirección para moverte",
                style: TextStyle(color: Colors.amberAccent, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
            if (_isBannerLoaded && _bannerAd != null)
              Container(
                height: _bannerAd!.size.height.toDouble(),
                alignment: Alignment.center,
                child: AdWidget(ad: _bannerAd!),
              )
            else
              Container(
                height: 50,
                color: Colors.black12,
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