import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:texto_a_voz1/pagina_resultado.dart';
import 'package:audioplayers/audioplayers.dart';

class PaginaPrincipal extends StatefulWidget {
  const PaginaPrincipal({super.key});

  @override
  State<PaginaPrincipal> createState() => _PaginaPrincipalState();
}

class _PaginaPrincipalState extends State<PaginaPrincipal>
    with WidgetsBindingObserver {
  bool _permisoConcedido = false;
  late final Future<void> _futuroDelPermiso;
  CameraController? _controladorCamara;
  final _textoReco = TextRecognizer();
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _usarFlash = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _futuroDelPermiso = _solicitudPermiso(); //
    _cargarSonido();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detenerCamara();
    _textoReco.close();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controladorCamara == null ||
        !_controladorCamara!.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      _detenerCamara();
    } else if (state == AppLifecycleState.resumed &&
        _controladorCamara != null &&
        _controladorCamara!.value.isInitialized) {
      _iniciarCamara();
    }
  }

  Future<void> _cargarSonido() async {
    try {
      await _audioPlayer.setSource(AssetSource('sounds/camera_shutter.mp3'));
    } catch (e) {
      // Error silencioso - no se muestra en producción
    }
  }

  Future<void> _reproducirSonido() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/camera_shutter.mp3'));
    } catch (e) {
      // Error silencioso - no se muestra en producción
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _futuroDelPermiso,
      builder: (context, snapshot) {
        return Stack(
          children: [
            if (_permisoConcedido)
              FutureBuilder<List<CameraDescription>>(
                future: availableCameras(),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    _iniciarControladorCamara(snapshot.data!);
                    return Center(child: CameraPreview(_controladorCamara!));
                  } else {
                    return const LinearProgressIndicator();
                  }
                },
              ),
            Scaffold(
              appBar: AppBar(
                backgroundColor: Colors.blue[800],
                foregroundColor: Colors.white,
                title: const Text(
                  'Texto a Voz',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              backgroundColor: _permisoConcedido ? Colors.transparent : null,
              body: _permisoConcedido
                  ? Column(
                      children: [
                        Expanded(child: Container()),
                        Container(
                          padding: const EdgeInsets.only(bottom: 60.0),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _usarFlash = !_usarFlash;
                                    });
                                  },
                                  icon: Icon(
                                    _usarFlash
                                        ? Icons.flash_on
                                        : Icons.flash_off,
                                  ),
                                  label: Text(
                                    _usarFlash ? " Activado " : " Apagado ",
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(60, 70),
                                    backgroundColor: Colors.orange[800],
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 20),
                                ElevatedButton.icon(
                                  onPressed: _imagenScaneada,
                                  icon: const Icon(Icons.photo_camera_back),
                                  label: const Text(
                                    'Escanear',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(60, 70),
                                    backgroundColor: Colors.blue[800],
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Container(
                        padding: const EdgeInsets.only(left: 24.0, right: 24.0),
                        child: const Text(
                          'Cámara denegada, concede los permisos necesarios',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _solicitudPermiso() async {
    final estado = await Permission.camera.request();
    _permisoConcedido = estado == PermissionStatus.granted;
  }

  void _iniciarCamara() {
    if (_controladorCamara != null) {
      _camaraSeleccionada(_controladorCamara!.description);
    }
  }

  void _detenerCamara() {
    if (_controladorCamara != null) {
      _controladorCamara?.dispose();
    }
  }

  void _iniciarControladorCamara(List<CameraDescription> cameras) {
    if (_controladorCamara != null) {
      return;
    }

    CameraDescription? camera;
    for (var i = 0; i < cameras.length; i++) {
      final CameraDescription current = cameras[i];
      if (current.lensDirection == CameraLensDirection.back) {
        camera = current;
        break;
      }
    }

    if (camera != null) {
      _camaraSeleccionada(camera);
    }
  }

  Future<void> _camaraSeleccionada(CameraDescription camera) async {
    _controladorCamara = CameraController(
      camera,
      ResolutionPreset.max,
      enableAudio: false,
    );

    await _controladorCamara!.initialize();
    await _controladorCamara!.setFlashMode(FlashMode.off);

    if (!mounted) return;
    setState(() {});
  }

  Future<void> _imagenScaneada() async {
    if (_controladorCamara == null) return;

    final navegacion = Navigator.of(context);

    try {
      await _reproducirSonido();

      if (_usarFlash) {
        await _controladorCamara!.setFlashMode(FlashMode.always);
      }

      final fotoTomada = await _controladorCamara!.takePicture();
      await _controladorCamara!.setFlashMode(FlashMode.off);

      final archivo = File(fotoTomada.path);
      final imagenAEntrar = InputImage.fromFile(archivo);
      final textoAnalizado = await _textoReco.processImage(imagenAEntrar);

      if (textoAnalizado.text.trim().isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No se detectó texto en la imagen")),
        );
        return;
      }

      await navegacion.push(
        MaterialPageRoute(
          builder: (BuildContext context) =>
              PaginaResultado(text: textoAnalizado.text),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ocurrió un error')));
    }
  }
}