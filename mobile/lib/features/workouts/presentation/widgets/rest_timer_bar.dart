import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Temporizador de descanso entre series con presets rápidos y alerta háptica.
class RestTimerBar extends StatefulWidget {
  const RestTimerBar({super.key});

  @override
  State<RestTimerBar> createState() => _RestTimerBarState();
}

class _RestTimerBarState extends State<RestTimerBar> {
  int _totalSeconds = 90;
  int _remainingSeconds = 90;
  bool _isRunning = false;
  bool _isRinging = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setPreset(int seconds) {
    _pause();
    setState(() {
      _totalSeconds = seconds;
      _remainingSeconds = seconds;
      _isRinging = false;
    });
  }

  void _adjust(int delta) {
    setState(() {
      _remainingSeconds = (_remainingSeconds + delta).clamp(15, 600);
      if (!_isRunning) {
        _totalSeconds = _remainingSeconds;
      }
      _isRinging = false;
    });
  }

  void _toggle() {
    if (_isRunning) {
      _pause();
    } else {
      _start();
    }
  }

  void _start() {
    if (_isRunning) return;
    if (_remainingSeconds <= 0) {
      _remainingSeconds = _totalSeconds;
    }
    setState(() {
      _isRunning = true;
      _isRinging = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _onTimerFinished();
      } else {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    if (mounted) {
      setState(() {
        _isRunning = false;
      });
    }
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isRinging = false;
      _remainingSeconds = _totalSeconds;
    });
  }

  Future<void> _onTimerFinished() async {
    setState(() {
      _isRunning = false;
      _isRinging = true;
      _remainingSeconds = _totalSeconds;
    });
    await HapticFeedback.heavyImpact();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.alarm_on_rounded, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '¡Tiempo de descanso terminado! Siguiente serie.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.tertiary,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  String _formatTime(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      color: _isRinging
          ? theme.colorScheme.tertiary.withValues(alpha: 0.18)
          : (isDark ? const Color(0xFF1E293B) : Colors.white),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DESCANSO ENTRE SERIES',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      _formatTime(_remainingSeconds),
                      key: const Key('timer_display'),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: _isRunning
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                IconButton.outlined(
                  tooltip: '-15s',
                  onPressed: () => _adjust(-15),
                  icon: const Text(
                    '-15s',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 4),
                FilledButton.icon(
                  key: const Key('timer_toggle_btn'),
                  onPressed: _toggle,
                  style: FilledButton.styleFrom(
                    backgroundColor: _isRunning
                        ? Colors.orange.shade700
                        : theme.colorScheme.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                  label: Text(_isRunning ? 'Pausar' : 'Iniciar'),
                ),
                const SizedBox(width: 4),
                IconButton.outlined(
                  tooltip: '+15s',
                  onPressed: () => _adjust(15),
                  icon: const Text(
                    '+15s',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Reiniciar',
                  onPressed: _reset,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [45, 60, 90, 120].map((sec) {
                final selected = _totalSeconds == sec;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      label: Center(
                        child: Text(
                          '${sec}s',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      selected: selected,
                      onSelected: (_) => _setPreset(sec),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
