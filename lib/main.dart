import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const SandpileLabApp());
}

class SandpileLabApp extends StatelessWidget {
  const SandpileLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sandpile Avalanche Lab',
      theme: ThemeData.dark(useMaterial3: true),
      home: const SandpileScreen(),
    );
  }
}

class SandpileScreen extends StatefulWidget {
  const SandpileScreen({super.key});

  @override
  State<SandpileScreen> createState() => _SandpileScreenState();
}

class _SandpileScreenState extends State<SandpileScreen> {
  static const int _gridSize = 51;
  late List<List<int>> _grid;
  bool _running = true;
  int _grainsPerFrame = 80;
  int _totalGrains = 0;
  Timer? _loop;

  @override
  void initState() {
    super.initState();
    _resetGrid();
    _loop = Timer.periodic(const Duration(milliseconds: 24), (_) {
      if (!mounted || !_running) return;
      _stepSimulation();
    });
  }

  void _resetGrid() {
    _grid = List.generate(_gridSize, (_) => List.filled(_gridSize, 0));
    _totalGrains = 0;
    // Seed a small initial center mound
    final c = _gridSize ~/ 2;
    _grid[c][c] = 1200;
    _totalGrains = 1200;
    setState(() {});
  }

  void _dropBurstAt(int gx, int gy, int amount) {
    if (gx >= 0 && gx < _gridSize && gy >= 0 && gy < _gridSize) {
      _grid[gy][gx] += amount;
      _totalGrains += amount;
      setState(() {});
    }
  }

  void _stepSimulation() {
    final c = _gridSize ~/ 2;
    _grid[c][c] += _grainsPerFrame;
    _totalGrains += _grainsPerFrame;

    // Topple unstable cells (value >= 4)
    for (int pass = 0; pass < 8; pass++) {
      final toTopple = <(int, int, int)>[];
      for (int y = 1; y < _gridSize - 1; y++) {
        for (int x = 1; x < _gridSize - 1; x++) {
          final v = _grid[y][x];
          if (v >= 4) {
            toTopple.add((x, y, v ~/ 4));
          }
        }
      }
      if (toTopple.isEmpty) break;

      for (final (x, y, spills) in toTopple) {
        _grid[y][x] -= spills * 4;
        _grid[y - 1][x] += spills;
        _grid[y + 1][x] += spills;
        _grid[y][x - 1] += spills;
        _grid[y][x + 1] += spills;
      }
    }

    setState(() {});
  }

  @override
  void dispose() {
    _loop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0C12),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Sandpile Avalanche Lab',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => setState(() => _running = !_running),
            icon: Icon(
              _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
          ),
          IconButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              _resetGrid();
            },
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reset Sandpile',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF141824),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Grains: $_totalGrains',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Color(0xFFFBBF24),
                    ),
                  ),
                  const Text(
                    'Tap grid to drop sand burst',
                    style: TextStyle(fontSize: 11.5, color: Colors.white54),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final side = constraints.maxWidth;
                      return GestureDetector(
                        onTapDown: (d) {
                          HapticFeedback.selectionClick();
                          final gx = ((d.localPosition.dx / side) * _gridSize)
                              .floor();
                          final gy = ((d.localPosition.dy / side) * _gridSize)
                              .floor();
                          _dropBurstAt(gx, gy, 350);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F131D),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white12,
                              width: 1.5,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: CustomPaint(
                              painter: _SandpilePainter(grid: _grid),
                              size: Size.infinite,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const SizedBox(
                  width: 82,
                  child: Text(
                    'Pour Rate:',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: _grainsPerFrame.toDouble(),
                    min: 10,
                    max: 220,
                    onChanged: (v) =>
                        setState(() => _grainsPerFrame = v.round()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SandpilePainter extends CustomPainter {
  final List<List<int>> grid;

  _SandpilePainter({required this.grid});

  static const List<Color> _palette = [
    Color(0xFF0F131D), // 0 grains
    Color(0xFF1D4ED8), // 1 grain - deep blue
    Color(0xFF06B6D4), // 2 grains - cyan
    Color(0xFFF59E0B), // 3 grains - amber gold
    Color(0xFFF43F5E), // 4+ grains - bursting crimson
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final n = grid.length;
    final cw = size.width / n;
    final ch = size.height / n;
    final paint = Paint();

    for (int y = 0; y < n; y++) {
      for (int x = 0; x < n; x++) {
        final v = grid[y][x];
        if (v == 0) continue;
        paint.color = _palette[min(v, 4)];
        canvas.drawRect(
          Rect.fromLTWH(x * cw, y * ch, cw + 0.4, ch + 0.4),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SandpilePainter oldDelegate) => true;
}
