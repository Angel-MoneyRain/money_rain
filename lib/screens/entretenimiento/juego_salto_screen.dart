import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';

class JuegoSaltoScreen extends StatefulWidget {
  const JuegoSaltoScreen({super.key});

  @override
  State<JuegoSaltoScreen> createState() => _JuegoSaltoScreenState();
}

class _JuegoSaltoScreenState extends State<JuegoSaltoScreen> with SingleTickerProviderStateMixin {
  late AnimationController _gameController;
  
  double playerY = 0.0;
  double playerVelocityY = 0.0;
  final double gravity = 0.55;    
  final double jumpForce = -12.5;  
  bool isJumping = false;

  double obstacleX = 400.0;
  final double obstacleWidth = 30.0;
  double obstacleHeight = 40.0;
  double obstacleSpeed = 5.0;

  int score = 0;
  int recordSalto = 0; // Guardará el récord del usuario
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

    _cargarRecord(); // Cargar récord al iniciar la pantalla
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
            recordSalto = doc.data()?['recordSalto'] ?? 0;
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
          debugPrint('Error al cargar banner: $error');
        },
      ),
    );
    _bannerAd?.load();
  }

  void _iniciarJuego() {
    setState(() {
      score = 0;
      obstacleX = 400.0;
      obstacleSpeed = 5.0; 
      playerY = 0.0;
      playerVelocityY = 0.0;
      isJumping = false;
      isGameOver = false;
      isPlaying = true;
      _anuncioVistoEstaPartida = false;
    });
    _gameController.repeat();
  }

  void _saltar() {
    if (!isJumping && isPlaying) {
      setState(() {
        playerVelocityY = jumpForce;
        isJumping = true;
      });
    }
  }

  void _updateGame() {
    if (!isPlaying || isGameOver) return;

    setState(() {
      playerVelocityY += gravity;
      playerY += playerVelocityY;

      if (playerY > 0) {
        playerY = 0;
        playerVelocityY = 0;
        isJumping = false;
      }

      obstacleX -= obstacleSpeed;

      if (obstacleX < -obstacleWidth) {
        obstacleX = 400.0 + Random().nextDouble() * 250.0;
        score += 10;
        obstacleSpeed += 0.05; 
      }

      if (obstacleX < 80 && obstacleX > 40 && playerY >= -obstacleHeight) {
        _gameOver();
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
        
        if (score > recordSalto) {
          setState(() {
            recordSalto = score; // Actualizar el récord localmente
          });
          await userRef.update({
            'recordSalto': score,
          });
        }
      } catch (e) {
        debugPrint("Error al actualizar récord: $e");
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
        title: const Text('Dino Salto', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1F1F1F),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: _saltar,
                child: Container(
                  color: const Color(0xFF181818),
                  child: Stack(
                    children: [
                      // Visualización del Récord Personal (Arriba a la izquierda)
                      Positioned(
                        top: 20,
                        left: 20,
                        child: Row(
                          children: [
                            const Icon(Icons.emoji_events, color: Colors.amber, size: 20),
                            const SizedBox(width: 5),
                            Text(
                              'Récord: $recordSalto',
                              style: const TextStyle(
                                fontSize: 18, 
                                fontWeight: FontWeight.bold, 
                                color: Colors.amberAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Puntuación actual (Arriba a la derecha)
                      Positioned(
                        top: 20,
                        right: 20,
                        child: Text(
                          'Puntos: $score',
                          style: const TextStyle(
                            fontSize: 24, 
                            fontWeight: FontWeight.bold, 
                            color: Colors.purpleAccent,
                          ),
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 80),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F1F1F),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.indigoAccent.withOpacity(0.3)),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.touch_app, color: Colors.greenAccent, size: 16),
                            SizedBox(width: 8),
                            Text(
                              'Presiona para saltar',
                              style: TextStyle(color: Color.fromARGB(255, 255, 225, 0), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Center(
                        child: SizedBox(
                          width: 400,
                          height: 300,
                          child: Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Container(
                                height: 2,
                                color: Colors.purpleAccent,
                              ),
                              Positioned(
                                left: obstacleX,
                                bottom: 0,
                                child: Container(
                                  width: obstacleWidth,
                                  height: obstacleHeight,
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 50,
                                bottom: -playerY,
                                child: Container(
                                  width: 35,
                                  height: 35,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/games/dinorain/dinoraininicio1.gif',
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => const Icon(
                                        Icons.star, 
                                        size: 30, 
                                        color: Colors.amber,
                                      ),
                                    ),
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
                              color: const Color(0xFF2C2C2C),
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isGameOver ? '¡Juego Terminado!' : 'Dino Salto',
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.purpleAccent),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Tu récord actual: $recordSalto',
                                  style: const TextStyle(fontSize: 16, color: Colors.amberAccent, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 5),
                                if (isGameOver) ...[
                                  Text('Puntuación final: $score', style: const TextStyle(fontSize: 18, color: Colors.white70)),
                                  const SizedBox(height: 5),
                                  Text(
                                    'EXP disponible: +$expCalculada', 
                                    style: const TextStyle(fontSize: 14, color: Colors.greenAccent, fontWeight: FontWeight.bold)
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
            if (_isBannerLoaded && _bannerAd != null)
              Container(
                height: _bannerAd!.size.height.toDouble(),
                alignment: Alignment.center,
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