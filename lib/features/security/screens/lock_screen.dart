import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_lock.dart';

/// Layar PIN 6 angka. Dipakai untuk membuka kunci dan mengatur PIN.
class PinScreen extends StatefulWidget {
  final String title;
  final Future<String?> Function(String pin) onPin;
  final VoidCallback? onBiometric;
  final bool canClose;

  const PinScreen({
    super.key,
    required this.title,
    required this.onPin,
    this.onBiometric,
    this.canClose = true,
  });

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String _pin = '';
  String? _error;
  bool _busy = false;

  Future<void> _press(String digit) async {
    if (_busy || _pin.length >= 6) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length < 6) return;

    _busy = true;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final error = await widget.onPin(_pin);
    if (!mounted) return;
    setState(() {
      _pin = '';
      _error = error;
      _busy = false;
    });
  }

  Widget _key(Widget child, VoidCallback? onTap) => SizedBox(
    width: 88,
    height: 68,
    child: InkResponse(
      radius: 36,
      onTap: onTap,
      child: Center(child: child),
    ),
  );

  Widget _digit(String d) => _key(
    Text(d, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w500)),
    () => _press(d),
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline_rounded, size: 36, color: cs.primary),
                const SizedBox(height: 12),
                Text(
                  widget.title,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 6; i++)
                      Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.symmetric(horizontal: 7),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < _pin.length ? cs.primary : null,
                          border: Border.all(color: cs.primary),
                        ),
                      ),
                  ],
                ),
                SizedBox(
                  height: 40,
                  child: Center(
                    child: Text(
                      _error ?? '',
                      style: tt.bodySmall?.copyWith(color: cs.error),
                    ),
                  ),
                ),
                for (final row in const ['123', '456', '789'])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [for (final d in row.split('')) _digit(d)],
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    widget.onBiometric == null
                        ? const SizedBox(width: 88)
                        : _key(
                            const Icon(Icons.fingerprint_rounded, size: 32),
                            widget.onBiometric,
                          ),
                    _digit('0'),
                    _key(const Icon(Icons.backspace_outlined), () {
                      if (_pin.isEmpty || _busy) return;
                      setState(() => _pin = _pin.substring(0, _pin.length - 1));
                    }),
                  ],
                ),
                if (widget.canClose)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Menutupi aplikasi saat terkunci; halaman di bawahnya tetap utuh.
class AppLockGate extends StatefulWidget {
  final Widget child;
  const AppLockGate({super.key, required this.child});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  // Tenggang agar kamera/galeri saat scan nota tidak langsung mengunci.
  static const _grace = Duration(minutes: 1);

  bool _locked = AppLock.enabled;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_locked) _askBiometricSoon();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _leftAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      if (AppLock.enabled &&
          !_locked &&
          left != null &&
          DateTime.now().difference(left) > _grace) {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _locked = true);
        _askBiometricSoon();
      }
    }
  }

  void _askBiometricSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
  }

  Future<void> _biometric() async {
    if (!AppLock.biometric) return;
    if (await AppLock.authenticate() && mounted) {
      setState(() => _locked = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(excluding: _locked, child: widget.child),
        if (_locked)
          PinScreen(
            title: 'Masukkan PIN',
            canClose: false,
            onBiometric: AppLock.biometric ? _biometric : null,
            onPin: (pin) async {
              final error = await AppLock.verify(pin);
              if (error == null && mounted) setState(() => _locked = false);
              return error;
            },
          ),
      ],
    );
  }
}
