// MODAL DE SUBIDA 
// ----------------------------------------------------
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:money_rain/screens/utils/nivel_utils.dart';
import 'package:money_rain/services/ads_service.dart';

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
    if (_isPickingImage) return;

    setState(() {
      _isPickingImage = true;
    });

    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        // 🎯 Comprimimos el archivo pesado de inmediato para que Flutter no sufra al mostrarlo
        final filePath = image.path;
        final targetPath = "${filePath}_compressed.jpg";

        var result = await FlutterImageCompress.compressAndGetFile(
          filePath,
          targetPath,
          minWidth: 800,
          minHeight: 800,
          quality: 70,
        );

        if (result != null) {
          setState(() {
            _imagenSeleccionada = File(result.path);
          });
        }
      }
    } catch (e) {
      debugPrint("Error al abrir o comprimir la galería: $e");
    } finally {
      setState(() {
        _isPickingImage = false;
      });
    }
  }

  // === FUNCIÓN PARA MOSTRAR EL ANUNCIO DESPUÉS DE SUBIR ===
  // === FUNCIÓN PARA MOSTRAR EL ANUNCIO DESPUÉS DE SUBIR ===
  void _mostrarAnuncioDespuesDeSubir() async {
    final user = FirebaseAuth.instance.currentUser;
    
    // AQUÍ INTEGRAS TU CÓDIGO DE GOOGLE MOBILE ADS (ADMOB)
    AdsService.mostrarAnuncioRecompensado(
      onUserEarnedReward: () async {
        // Si el usuario ve el anuncio completo tras subir su foto, 
        // incrementamos su contador de anuncios vistos en Firestore:
        if (user != null) {
          await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).update({
            'anunciosVistosTotal': FieldValue.increment(1),
          });
        }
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
      // 2. VERIFICAR EL NIVEL Y DATOS DEL USUARIO EN FIRESTORE
      final userDoc = await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).get();
      if (!userDoc.exists) return;

      final userData = userDoc.data() as Map<String, dynamic>;
      int expTotal = userData['experiencia'] ?? 0;
      int nivelActual = userData['level'] ?? userData['nivel'] ?? 0; 

      // Obtener el nombre del usuario (Buscando en los campos comunes, si no hay, usa el correo o 'Usuario')
      String nombreUsuario = userData['nombre'] ?? userData['name'] ?? userData['usuario'] ?? user.email?.split('@')[0] ?? 'Usuario';

      // Validamos si es menor a Nivel 1 (necesita al menos 50 EXP)
      if (expTotal < 50 || nivelActual < 1) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("¡Necesitas ser al menos Nivel 1 para subir comprobantes! Sube de nivel viendo anuncios."),
            backgroundColor: Colors.red,
          ),
        );
        return; 
      }

      // 🎯 REGLA ANTI-TRAMPA: CONTROL DE LÍMITE DIARIO BASADO EN INTENTOS RECOMPENSADOS
      int limitePermitido = NivelUtils.obtenerLimiteDiario(nivelActual);
      
      DateTime ahora = DateTime.now();
      String hoyStr = "${ahora.year}-${ahora.month.toString().padLeft(2, '0')}-${ahora.day.toString().padLeft(2, '0')}";

      // Revisamos cuántos puntos/comprobantes se le han recompensado hoy al usuario en su documento
      String ultimaFechaPuntos = userData['ultimaFechaRetiroPuntos'] ?? '';
      int retirosRecompensadosHoy = userData['retirosRecompensadosHoy'] ?? 0;

      // Si cambió de día, reiniciamos el contador diario del usuario
      if (ultimaFechaPuntos != hoyStr) {
        retirosRecompensadosHoy = 0;
      }

      setState(() {
        _subiendo = true;
      });

      // 3. COMPRIMIR Y CONVERTIR LA IMAGEN A BASE64
      List<int>? compressedBytes = await FlutterImageCompress.compressWithFile(
        _imagenSeleccionada!.absolute.path,
        minWidth: 800,  
        minHeight: 800, 
        quality: 75,    
      );

      if (compressedBytes == null) {
        throw "No se pudo procesar la imagen seleccionada.";
      }

      String base64Image = base64Encode(compressedBytes);

      // 4. GUARDAR EL COMPROBANTE EN LA COLECCIÓN 'retiros' (Usando el Nombre en vez de solo el correo)
      await FirebaseFirestore.instance.collection('retiros').add({
        'appName': _appSeleccionada,
        'compartidoPublicamente': _compartirPublicamente,
        'fecha': FieldValue.serverTimestamp(),
        'imageBase64': base64Image,
        'userName': nombreUsuario, // <-- ¡Aquí guardamos el nombre del usuario!
        'userEmail': user.email ?? 'Sin correo',
        'userId': user.uid,
      });

      // 5. GESTIÓN DE EXPERIENCIA Y LÍMITE DIARIO INALTERABLE
      if (retirosRecompensadosHoy < limitePermitido) {
        // SI AÚN TIENE CUPO DE RECOMPENSA HOY: Suman 50 EXP y aumentamos su contador diario
        int nuevaExp = expTotal + 50;
        Map<String, dynamic> datosNivel = NivelUtils.obtenerProgresoNivel(nuevaExp);
        int nuevoNivelCalculado = datosNivel['nivel'];

        await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).update({
          'experiencia': FieldValue.increment(50),
          'level': nuevoNivelCalculado,
          'nivel': nuevoNivelCalculado,
          'retirosRecompensadosHoy': retirosRecompensadosHoy + 1,
          'ultimaFechaRetiroPuntos': hoyStr,
        });

        if (!mounted) return;
        Navigator.pop(context); 
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("¡Comprobante subido con éxito! +50 EXP")),
        );
      } else {
        // SI YA ALCANZÓ SU LÍMITE DIARIO DE EXP, SE LE DEJA SUBIR LA FOTO (por si quiere compartirla),
        // PERO YA NO SE LE OTORGAN PUNTOS EXTRA, EVITANDO EL ABUSO AL BORRAR Y SUBIR.
        await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).update({
          'retirosRecompensadosHoy': retirosRecompensadosHoy + 1,
          'ultimaFechaRetiroPuntos': hoyStr,
        });

        if (!mounted) return;
        Navigator.pop(context); 
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("¡Comprobante subido! (Límite diario de EXP alcanzado para hoy)")),
        );
      }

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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        // Esto empuja todo el contenido hacia arriba cuando aparece el teclado o los bordes del sistema
        bottom: MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom + 20,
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
            const SizedBox(height: 15),

            // ⚠️ Aviso importante
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade700),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.amber),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Aviso: En esta sección solo se permiten pruebas de pago válidas. Si te equivocas, puedes borrar la imagen y subir la correcta. Las imágenes falsas o incorrectas borradas por el admin generarán reportes y pueden llevar al baneo de tu cuenta.",
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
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
                        child: Image.file(
                          _imagenSeleccionada!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.red[50],
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.broken_image, size: 40, color: Colors.red),
                                  SizedBox(height: 8),
                                  Text(
                                    "Formato incompatible o imagen dañada.\nPrueba seleccionando otra.",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.red, fontSize: 12),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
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
            
            // 💡 Margen extra de respiro al final para que nunca quede pegado al borde o barra del celular
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}