import 'package:material_ui/material_ui.dart';

enum JenisTransaksi { pemasukan, pengeluaran, transfer }

class TransaksiItem {
  final String id;
  final String judul;
  final String catatan;
  final String kategori;
  final String dompet;
  final IconData ikon;
  final int nominal;
  final JenisTransaksi jenis;
  final DateTime waktu;

  const TransaksiItem({
    required this.id,
    required this.judul,
    this.catatan = '',
    required this.kategori,
    this.dompet = 'Utama',
    required this.ikon,
    required this.nominal,
    required this.jenis,
    required this.waktu,
  });

  TransaksiItem copyWith({
    String? id,
    String? judul,
    String? catatan,
    String? kategori,
    String? dompet,
    IconData? ikon,
    int? nominal,
    JenisTransaksi? jenis,
    DateTime? waktu,
  }) {
    return TransaksiItem(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      catatan: catatan ?? this.catatan,
      kategori: kategori ?? this.kategori,
      dompet: dompet ?? this.dompet,
      ikon: ikon ?? this.ikon,
      nominal: nominal ?? this.nominal,
      jenis: jenis ?? this.jenis,
      waktu: waktu ?? this.waktu,
    );
  }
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

String formatRupiah(
  int nilai, {
  bool denganTanda = false,
  bool positif = true,
}) {
  final absNilai = nilai.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < absNilai.length; i++) {
    final sisaDigit = absNilai.length - i;
    if (i > 0 && sisaDigit % 3 == 0) buffer.write('.');
    buffer.write(absNilai[i]);
  }
  final prefix = denganTanda ? (positif ? '+Rp ' : '-Rp ') : 'Rp ';
  return '$prefix$buffer';
}

String formatRupiahRingkas(int nilai) {
  final abs = nilai.abs();
  if (abs >= 1000000) {
    final jt = (abs / 1000000).toStringAsFixed(abs % 1000000 == 0 ? 0 : 1);
    return 'Rp ${jt.replaceAll('.', ',')} jt';
  }
  if (abs >= 1000) {
    return 'Rp ${(abs / 1000).round()} rb';
  }
  return 'Rp $abs';
}
