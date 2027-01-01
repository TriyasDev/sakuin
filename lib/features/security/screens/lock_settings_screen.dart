import 'package:material_ui/material_ui.dart';

import '../app_lock.dart';
import 'lock_screen.dart';

class LockSettingsScreen extends StatefulWidget {
  const LockSettingsScreen({super.key});

  @override
  State<LockSettingsScreen> createState() => _LockSettingsScreenState();
}

class _LockSettingsScreenState extends State<LockSettingsScreen> {
  bool _hasBiometric = false;

  @override
  void initState() {
    super.initState();
    AppLock.canUseBiometric().then((value) {
      if (mounted) setState(() => _hasBiometric = value);
    });
  }

  Future<String?> _readPin(String title) => Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (route) => PinScreen(
        title: title,
        onPin: (pin) async {
          Navigator.of(route).pop(pin);
          return null;
        },
      ),
    ),
  );

  /// Minta PIN lama sebelum mengubah pengaturan.
  Future<bool> _confirm() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (route) => PinScreen(
          title: 'Masukkan PIN',
          onPin: (pin) async {
            final error = await AppLock.verify(pin);
            if (error == null && route.mounted) Navigator.of(route).pop(true);
            return error;
          },
        ),
      ),
    );
    return ok ?? false;
  }

  Future<void> _createPin() async {
    final first = await _readPin('Buat PIN 6 angka');
    if (first == null || !mounted) return;
    final second = await _readPin('Ulangi PIN');
    if (second == null || !mounted) return;
    if (first != second) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN tidak sama. Coba lagi.')),
      );
      return;
    }
    await AppLock.setPin(first);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kunci Aplikasi')),
      body: ListView(
        children: [
          SwitchListTile.adaptive(
            title: const Text('Aktifkan kunci'),
            subtitle: const Text(
              'Opsional. Terkunci setelah 1 menit ditinggal.',
            ),
            value: AppLock.enabled,
            onChanged: (on) async {
              if (on) return _createPin();
              if (await _confirm()) await AppLock.disable();
              if (mounted) setState(() {});
            },
          ),
          if (AppLock.enabled) ...[
            if (_hasBiometric)
              SwitchListTile.adaptive(
                title: const Text('Buka dengan sidik jari'),
                value: AppLock.biometric,
                onChanged: (on) async {
                  if (on && !await AppLock.authenticate()) return;
                  await AppLock.setBiometric(on);
                  if (mounted) setState(() {});
                },
              ),
            ListTile(
              title: const Text('Ubah PIN'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                if (await _confirm() && mounted) await _createPin();
              },
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Ingat PIN Anda. Jika lupa, satu-satunya cara masuk adalah '
                'sidik jari. Memasang ulang aplikasi akan menghapus data.',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
