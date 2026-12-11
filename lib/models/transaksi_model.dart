import 'package:material_ui/material_ui.dart';

enum JenisTransaksi { pemasukan, pengeluaran }

class TransaksiItem {
  final String id;
  final String judul;
  final String kategori;
  final IconData ikon;
  final int nominal;
  final JenisTransaksi jenis;
  final DateTime waktu;

  const TransaksiItem({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.ikon,
    required this.nominal,
    required this.jenis,
    required this.waktu,
  });
}

class RingkasanKeuangan {
  final String periodeLabel;
  final int totalSaldo;
  final int totalPemasukan;
  final int totalPengeluaran;
  final int batasAnggaran;
  final int anggaranTerpakai;

  const RingkasanKeuangan({
    required this.periodeLabel,
    required this.totalSaldo,
    required this.totalPemasukan,
    required this.totalPengeluaran,
    required this.batasAnggaran,
    required this.anggaranTerpakai,
  });

  int get sisaAnggaran =>
      (batasAnggaran - anggaranTerpakai).clamp(0, batasAnggaran);
  double get rasioAnggaran => batasAnggaran <= 0
      ? 0.0
      : (anggaranTerpakai / batasAnggaran).clamp(0.0, 1.0);
  int get persenTerpakai => (rasioAnggaran * 100).round();
}

/// Helper pemformat Rupiah ringan tanpa package eksternal (intl).
String formatRupiah(
  int nilai, {
  bool denganTanda = false,
  bool positif = true,
}) {
  final absNilai = nilai.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < absNilai.length; i++) {
    final sisaDigit = absNilai.length - i;
    if (i > 0 && sisaDigit % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(absNilai[i]);
  }
  final prefix = denganTanda ? (positif ? '+Rp ' : '-Rp ') : 'Rp ';
  return '$prefix${buffer.toString()}';
}
