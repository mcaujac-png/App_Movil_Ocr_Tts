import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class PaginaResultado extends StatefulWidget {
  const PaginaResultado({super.key, required this.text});
  final String text;

  @override
  State<PaginaResultado> createState() => _PaginaResultadoState();
}

class _PaginaResultadoState extends State<PaginaResultado>
    with WidgetsBindingObserver {
  final FlutterTts _ttsAReproducir = FlutterTts();
  bool _estaLeyendo = false;
  int _indiceInicio = 0;
  int _indiceFin = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    () async {
      try {
        await _ttsAReproducir.setLanguage("es-ES");
        await _ttsAReproducir.setSpeechRate(0.48);
        
        // Configurar el manejador de progreso de speech
        _ttsAReproducir.setProgressHandler((String text, int start, int end, String word) {
          setState(() {
            _indiceInicio = start;
            _indiceFin = end;
          });
        });

        // Configurar el manejador de finalización
        _ttsAReproducir.setCompletionHandler(() {
          setState(() {
            _estaLeyendo = false;
            _indiceInicio = 0;
            _indiceFin = 0;
          });
        });

      } catch (e) {
        debugPrint("Error con TTS $e");
      }
    }();
  }

  /// Manejo del ciclo de vida de la app
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.paused ||
        estado == AppLifecycleState.inactive) {
      _ttsAReproducir.pause();
    } else if (estado == AppLifecycleState.resumed && _estaLeyendo) {
      _ttsAReproducir.speak(widget.text);
    }
    super.didChangeAppLifecycleState(estado);
  }

  /// Inicia la lectura
  Future<void> _iniciarLectura() async {
    await _ttsAReproducir.stop();
    setState(() {
      _indiceInicio = 0;
      _indiceFin = 0;
    });
    await _ttsAReproducir.speak(widget.text);
    setState(() {
      _estaLeyendo = true;
    });
  }

  /// Detiene la lectura
  Future<void> _detenerLectura() async {
    await _ttsAReproducir.stop();
    setState(() {
      _estaLeyendo = false;
      _indiceInicio = 0;
      _indiceFin = 0;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ttsAReproducir.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 176, 207, 232),
      appBar: AppBar(
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        title: const Text(
          'Texto reconocido',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30.0),
              child: _buildTextoResaltado(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _estaLeyendo ? _detenerLectura : _iniciarLectura,
                  icon: Icon(
                    _estaLeyendo ? Icons.stop : Icons.play_arrow,
                    size: 36,
                  ),
                  label: Text(
                    _estaLeyendo ? "Detener lectura" : "Iniciar lectura",
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(220, 80),
                    backgroundColor: Colors.blue[800],
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextoResaltado() {
    if (_indiceInicio == 0 && _indiceFin == 0) {
      return SelectableText(
        widget.text,
        textAlign: TextAlign.justify,
        style: const TextStyle(
          height: 1.5,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      );
    }

    return SelectableText.rich(
      TextSpan(
        children: [
          TextSpan(
            text: widget.text.substring(0, _indiceInicio),
            style: const TextStyle(
              height: 1.5,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          TextSpan(
            text: widget.text.substring(_indiceInicio, _indiceFin),
            style: const TextStyle(
              height: 1.5,
              fontWeight: FontWeight.bold,
              fontSize: 20,
              backgroundColor: Colors.yellow,
            ),
          ),
          TextSpan(
            text: widget.text.substring(_indiceFin),
            style: const TextStyle(
              height: 1.5,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.justify,
    );
  }
}