import 'package:flutter/material.dart';

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _controller = PageController();
  int _page = 0;
  static const _total = 3;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _total - 1) {
      Navigator.pop(context);
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [_controlsPage(), _bricksPage(), _powerUpsPage()],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_total, (i) {
                return Container(
                  margin: const EdgeInsets.all(4),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _page
                        ? const Color(0xFF29B6F6)
                        : Colors.white24,
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: ElevatedButton(
                onPressed: _next,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(240, 52),
                ),
                child: Text(
                  _page == _total - 1 ? '¡ENTENDIDO!' : 'SIGUIENTE',
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Páginas ----------

  Widget _controlsPage() => _pageWrap([
        _title('Controles'),
        _item(
          const Icon(Icons.swipe, size: 40, color: Colors.white),
          'Arrastra el dedo por la pantalla para mover la paleta.',
        ),
        _item(
          const Icon(Icons.touch_app, size: 40, color: Colors.white),
          'Toca la pantalla para lanzar la pelota.',
        ),
        _item(
          const Icon(Icons.favorite, size: 36, color: Colors.redAccent),
          'Si la pelota cae por abajo pierdes una vida. Con 0 vidas, termina la partida.',
        ),
        _item(
          const Icon(Icons.emoji_events, size: 36, color: Colors.amber),
          'Tu mejor puntuación se guarda como récord.',
        ),
      ]);

  Widget _bricksPage() => _pageWrap([
        _title('Ladrillos'),
        _item(
          _brick(const Color(0xFFE53935)),
          'Ladrillo normal: se rompe con un golpe.',
        ),
        _item(
          _brick(const Color(0xFF757575), border: true),
          'Granito (gris): necesita 2 golpes.',
        ),
        _item(
          _brick(
            const Color(0xFFFF6D00),
            child: Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          'Explosivo (naranja): al romperse destruye los ladrillos de alrededor.',
        ),
      ]);

  Widget _powerUpsPage() => _pageWrap([
        _title('Cápsulas'),
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Al romper ladrillos pueden caer cápsulas. Atrápalas con la paleta.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: Colors.white70),
          ),
        ),
        _item(_capsule(const Color(0xFF43A047), 'P+'),
            'Paleta más grande (10 s).'),
        _item(_capsule(const Color(0xFFE53935), 'P-'),
            'Paleta más pequeña (10 s). ¡Cuidado!'),
        _item(_capsule(const Color(0xFF1E88E5), 'S'),
            'Pelota en cámara lenta (8 s).'),
        _item(_capsule(const Color(0xFFEC407A), '♥'),
            'Una vida extra (máximo 5).'),
      ]);

  // ---------- Ayudas de diseño ----------

  Widget _pageWrap(List<Widget> children) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      );

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Text(
          t,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF29B6F6),
          ),
        ),
      );

  Widget _item(Widget icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            SizedBox(width: 56, child: Center(child: icon)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontSize: 16, color: Colors.white),
              ),
            ),
          ],
        ),
      );

  Widget _brick(Color c, {Widget? child, bool border = false}) => Container(
        width: 48,
        height: 24,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(4),
          border: border ? Border.all(color: Colors.white54, width: 2) : null,
        ),
        child: child,
      );

  Widget _capsule(Color c, String label) => Container(
        width: 44,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
}