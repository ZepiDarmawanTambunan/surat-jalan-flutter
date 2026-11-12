import 'package:flutter/material.dart';

import '../core/theme/retro_theme.dart';

/// Kartu bergaya kertas dokumen: bingkai tinta tegas + bayangan offset.
class KartuKertas extends StatelessWidget {
  const KartuKertas({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.isi = RetroWarna.kertasTerang,
    this.offset = 4,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color isi;
  final double offset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final kartu = Container(
      decoration: dekorasiKertas(isi: isi, offset: offset),
      padding: padding,
      child: child,
    );
    if (onTap == null) return kartu;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: kartu),
    );
  }
}

/// Cap/stempel kecil: label mono di dalam kotak kuning.
class CapLabel extends StatelessWidget {
  const CapLabel({super.key, required this.teks, this.isi = RetroWarna.kuning});

  final String teks;
  final Color isi;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isi,
        border: Border.all(color: RetroWarna.tinta, width: 1.3),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Text(teks, style: gayaMono(ukuran: 11)),
    );
  }
}
