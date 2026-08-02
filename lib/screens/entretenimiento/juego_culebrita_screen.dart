import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';

class JuegoCulebritaScreen extends StatefulWidget {
  const JuegoCulebritaScreen({super.key});

  @override
  State<JuegoCulebritaScreen> createState() => _JuegoCulebritaScreenState();
}

class _JuegoCulebritaScreenState extends State<JuegoCulebritaScreen> {
  static const int squaresPerRow = 20;
  static const int squaresPerCol = 25;
  
  List<Point<int>> snake = [
    const Point(10, 10),
    const Point(10, 11),
    const Point(10, 12),
  ];
  
  String direction = 'UP';
  String nextDirection = 'UP'; // Buffer para procesar el giro inmediato sin lag
  bool isPlaying = false;
  bool isPaused = false;
  bool isGameOver = false;

  Point<int> food = const Point(5, 5);
  int score = 0;
  int recordCulebrita = 0;

  Timer? gameTimer;
  final Duration gameSpeed = const Duration(milliseconds: 150);

  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;
  bool _anuncioVistoEstaPartida = false;

  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    _cargarRecord();
    _cargarAnuncioJuego();
    _cargarBannerInferior();
  }

  Future<void> _cargarRecord() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      try {
        final userRef = FirebaseFirestore.instance.collection('usuarios').doc(currentUser.uid);
        final doc = await userRef.get();
        if (doc.exists && mounted) {
          setState(() {
            recordCulebrita = doc.data()?['recordCulebrita'] ?? 0;
          });
        }
      } catch (e) {
        debugPrint("Error al cargar récord de culebrita: $e");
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
    _bannerAd?.dispose();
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
          if (mounted) {
            setState(() {
              _isBannerLoaded = false;
            });
          }
          debugPrint('Error al cargar banner: $error');
        },
      ),
    );
    _bannerAd?.load();
  }

  void _iniciarJuego() {
    setState(() {
      snake = [
        const Point(10, 12),
        const Point(10, 13),
        const Point(10, 14),
      ];
      direction = 'UP';
      nextDirection = 'UP';
      score = 0;
      isGameOver = false;
      isPlaying = true;
      isPaused = false;
      _anuncioVistoEstaPartida = false;
      _generarComida();
    });

    gameTimer?.cancel();
    gameTimer = Timer.periodic(gameSpeed, (timer) {
      _moverSerpiente();
    });
  }

  void _alternarPausa() {
    setState(() {
      isPaused = !isPaused;
    });

    if (isPaused) {
      gameTimer?.cancel();
    } else {
      gameTimer = Timer.periodic(gameSpeed, (timer) {
        _moverSerpiente();
      });
    }
  }

  void _generarComida() {
    final random = Random();
    int x = random.nextInt(squaresPerRow);
    int y = random.nextInt(squaresPerCol);

    while (snake.contains(Point(x, y))) {
      x = random.nextInt(squaresPerRow);
      y = random.nextInt(squaresPerCol);
    }

    food = Point(x, y);
  }

  void _procesarMovimiento(double dx, double dy) {
    if (isPaused || !isPlaying) return;

    // Reducimos el umbral a un valor muy sutil pero seguro contra temblores de dedo (5 píxeles)
    const double umbralSensibilidad = 5.0;
    if (dx.abs() < umbralSensibilidad && dy.abs() < umbralSensibilidad) return;

    if (dx.abs() > dy.abs()) {
      // Movimiento horizontal
      if (dx > 0 && direction != 'LEFT') {
        nextDirection = 'RIGHT';
      } else if (dx < 0 && direction != 'RIGHT') {
        nextDirection = 'LEFT';
      }
    } else {
      // Movimiento vertical
      if (dy > 0 && direction != 'UP') {
        nextDirection = 'DOWN';
      } else if (dy < 0 && direction != 'DOWN') {
        nextDirection = 'UP';
      }
    }
  }

  void _moverSerpiente() {
    if (!isPlaying || isPaused || isGameOver) return;

    setState(() {
      // Aplicamos la dirección validada en este ciclo
      direction = nextDirection;

      Point<int> nuevaCabeza;
      final cabezaActual = snake.first;

      switch (direction) {
        case 'UP':
          nuevaCabeza = Point(cabezaActual.x, cabezaActual.y - 1);
          break;
        case 'DOWN':
          nuevaCabeza = Point(cabezaActual.x, cabezaActual.y + 1);
          break;
        case 'LEFT':
          nuevaCabeza = Point(cabezaActual.x - 1, cabezaActual.y);
          break;
        case 'RIGHT':
          nuevaCabeza = Point(cabezaActual.x + 1, cabezaActual.y);
          break;
        default:
          nuevaCabeza = cabezaActual;
          break;
      }

      if (nuevaCabeza.x < 0 ||
          nuevaCabeza.x >= squaresPerRow ||
          nuevaCabeza.y < 0 ||
          nuevaCabeza.y >= squaresPerCol ||
          snake.contains(nuevaCabeza)) {
        _gameOver();
        return;
      }

      snake.insert(0, nuevaCabeza);

      if (nuevaCabeza == food) {
        score += 10;
        _generarComida();
      } else {
        snake.removeLast();
      }
    });
  }

  Future<void> _gameOver() async {
    gameTimer?.cancel();
    setState(() {
      isGameOver = true;
      isPlaying = false;
      isPaused = false;
    });

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      try {
        final userRef = FirebaseFirestore.instance.collection('usuarios').doc(currentUser.uid);
        if (score > recordCulebrita) {
          setState(() {
            recordCulebrita = score;
          });
          await userRef.update({
            'recordCulebrita': score,
          });
        }
      } catch (e) {
        debugPrint("Error al actualizar récord de culebrita: $e");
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
    gameTimer?.cancel();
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
        title: const Text('Culebrita Retro', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1F1F1F),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // HUD Superior (Récord, Botón Pausa y Puntos)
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
                        'Récord: $recordCulebrita',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                      ),
                    ],
                  ),
                  if (isPlaying)
                    IconButton(
                      onPressed: _alternarPausa,
                      icon: Icon(
                        isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        color: isPaused ? Colors.greenAccent : const Color.fromARGB(255, 255, 68, 68),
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
            
            // Instrucción de juego visible
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1F1F1F),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.purpleAccent.withOpacity(0.3)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.swipe, color: Colors.greenAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'Desliza en cualquier dirección para mover la culebrita',
                    style: TextStyle(color: Color.fromARGB(255, 255, 225, 0), fontSize: 12),
                  ),
                ],
              ),
            ),

            // Área de juego con gestos fluidos usando buffer de dirección
            Expanded(
              child: GestureDetector(
                onPanUpdate: (details) {
                  _procesarMovimiento(details.delta.dx, details.delta.dy);
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF181818),
                    border: Border.all(color: Colors.purpleAccent.withOpacity(0.4), width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Stack(
                    children: [
                      GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: squaresPerRow * squaresPerCol,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: squaresPerRow,
                        ),
                        itemBuilder: (context, index) {
                          int x = index % squaresPerRow;
                          int y = index ~/ squaresPerRow;
                          Point<int> currentPoint = Point(x, y);

                          bool isSnakeHead = snake.isNotEmpty && snake.first == currentPoint;
                          bool isSnakeBody = snake.length > 1 && snake.sublist(1).contains(currentPoint);
                          bool isFood = food == currentPoint;

                          if (isSnakeHead) {
                            return Center(
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: const BoxDecoration(shape: BoxShape.circle),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/games/dinorain/DinoRain.gif',
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => const Icon(
                                      Icons.star,
                                      size: 14,
                                      color: Colors.amber,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          } else if (isSnakeBody) {
                            return Center(
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Colors.purpleAccent,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            );
                          } else if (isFood) {
                            return Center(
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: const BoxDecoration(
                                  color: Colors.greenAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            );
                          } else {
                            return Container();
                          }
                        },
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
                                  isGameOver ? '¡Juego Terminado!' : 'Culebrita Retro',
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.purpleAccent),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Tu récord actual: $recordCulebrita',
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
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purple[700]),
                                  onPressed: _iniciarJuego,
                                  child: Text(isGameOver ? 'Jugar de nuevo' : 'Comenzar Juego', style: const TextStyle(color: Colors.white)),
                                ),
                                if (isGameOver && _isAdLoaded && !_anuncioVistoEstaPartida) ...[
                                  const SizedBox(height: 10),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green[800]),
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
            // Zona inferior estilo Joystick táctil fluido
            if (isPlaying)
              Container(
                height: 70,
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF181818),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.purpleAccent.withOpacity(0.2)),
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (details) {
                    _procesarMovimiento(details.delta.dx, details.delta.dy);
                  },
                  child: const Center(
                    child: Text(
                      '🎮 Desliza aquí o en el tablero para moverte',
                      style: TextStyle(color: Color.fromARGB(255, 0, 255, 94), fontSize: 13, fontStyle: FontStyle.italic),
                    ),
                  ),
                ),
              ),
            // Banner inferior publicitario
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