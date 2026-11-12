import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet & tema retro minimalis mengikuti prototipe UI/UX Surat Jalan:
/// kertas krem, bingkai tinta tegas + bayangan offset keras,
/// aksen merah bata & kuning, huruf Archivo + IBM Plex Mono.
class RetroWarna {
  static const kertas = Color(0xFFF6EFDD);
  static const kertasTerang = Color(0xFFFFFBF0);
  static const tinta = Color(0xFF23201A);
  static const merahBata = Color(0xFFB3402A);
  static const kuning = Color(0xFFF2C230);
  static const kuningLembut = Color(0xFFFBE9B7);
}

/// Dekorasi kartu kertas: isi terang, bingkai tinta, bayangan offset keras.
BoxDecoration dekorasiKertas({
  Color isi = RetroWarna.kertasTerang,
  double offset = 4,
  double lebarBingkai = 1.6,
}) {
  return BoxDecoration(
    color: isi,
    border: Border.all(color: RetroWarna.tinta, width: lebarBingkai),
    boxShadow: [
      BoxShadow(
        color: RetroWarna.tinta,
        offset: Offset(offset, offset),
        blurRadius: 0,
      ),
    ],
  );
}

/// Gaya teks mono untuk aksen (nomor surat, label kecil).
TextStyle gayaMono({
  double ukuran = 12,
  FontWeight berat = FontWeight.w600,
  Color warna = RetroWarna.tinta,
}) {
  return GoogleFonts.ibmPlexMono(
    fontSize: ukuran,
    fontWeight: berat,
    color: warna,
  );
}

ThemeData temaRetro() {
  final skema = ColorScheme.fromSeed(
    seedColor: RetroWarna.merahBata,
    surface: RetroWarna.kertas,
  );
  final dasar = ThemeData(useMaterial3: true, colorScheme: skema);
  final keluargaArchivo = GoogleFonts.archivo().fontFamily;
  final teks = dasar.textTheme.apply(
    bodyColor: RetroWarna.tinta,
    displayColor: RetroWarna.tinta,
    fontFamily: keluargaArchivo,
  );

  return dasar.copyWith(
    scaffoldBackgroundColor: RetroWarna.kertas,
    textTheme: teks,
    appBarTheme: AppBarTheme(
      backgroundColor: RetroWarna.kertas,
      foregroundColor: RetroWarna.tinta,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.archivo(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: RetroWarna.tinta,
      ),
      shape: const Border(
        bottom: BorderSide(color: RetroWarna.tinta, width: 1.6),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: RetroWarna.kertasTerang,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: const BorderSide(color: RetroWarna.tinta, width: 1.3),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: const BorderSide(color: RetroWarna.tinta, width: 1.3),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: const BorderSide(color: RetroWarna.merahBata, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: const BorderSide(color: RetroWarna.merahBata, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: RetroWarna.merahBata,
        foregroundColor: RetroWarna.kertasTerang,
        textStyle: GoogleFonts.archivo(
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(3),
          side: const BorderSide(color: RetroWarna.tinta, width: 1.6),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: RetroWarna.kuningLembut,
      side: const BorderSide(color: RetroWarna.tinta, width: 1.2),
      labelStyle: gayaMono(ukuran: 11),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: RetroWarna.kertasTerang,
      indicatorColor: RetroWarna.kuning,
      labelTextStyle: WidgetStatePropertyAll(
        GoogleFonts.archivo(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: RetroWarna.tinta,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: RetroWarna.kertasTerang,
      indicatorColor: RetroWarna.kuning,
      selectedLabelTextStyle: GoogleFonts.archivo(
        fontWeight: FontWeight.w800,
        color: RetroWarna.tinta,
      ),
      unselectedLabelTextStyle: GoogleFonts.archivo(
        fontWeight: FontWeight.w600,
        color: RetroWarna.tinta,
      ),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: RetroWarna.kertas,
      shape: Border(
        right: BorderSide(color: RetroWarna.tinta, width: 1.6),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: RetroWarna.tinta,
      contentTextStyle: TextStyle(color: RetroWarna.kertasTerang),
    ),
  );
}
