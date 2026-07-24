import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter/material.dart';

class AdsService {
  static void mostrarAnuncioRecompensado({required VoidCallback onUserEarnedReward}) {
    // ID de prueba oficial de Google
    const String adUnitId = 'ca-app-pub-3940256099942544/5224354917';

    RewardedAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          // Configuración del callback para limpiar el anuncio
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
          );

          // MOSTRAR ANUNCIO: Quitamos la especificación de tipos 
          // para evitar el error de "Undefined class"
          ad.show(
            onUserEarnedReward: (ad, reward) {
              onUserEarnedReward();
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('Error al cargar anuncio: $error');
        },
      ),
    );
  }
}