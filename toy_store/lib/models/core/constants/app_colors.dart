import 'package:flutter/material.dart';

/// Palet warna "Premium Modern Retail Management".
///
/// Nama lama tetap dipertahankan agar seluruh halaman lama tidak perlu diubah,
/// sedangkan nilai warna ditingkatkan agar tampilan terasa lebih premium.
class AppColors {
  const AppColors._();

  // Brand
  static const Color primary = Color(0xFFFFBF42);
  static const Color sunnyYellow = primary;
  static const Color primaryDark = Color(0xFFF0A81C);
  static const Color primarySoft = Color(0xFFFFF4DC);

  static const Color navy = Color(0xFF25334D);
  static const Color navySoft = Color(0xFF35486A);

  // Aksen
  static const Color skyBlue = Color(0xFF4D8DEB);
  static const Color toyGreen = Color(0xFF2FBA80);
  static const Color coralRed = Color(0xFFF16E68);
  static const Color purple = Color(0xFF8E79E8);

  // Netral
  static const Color background = Color(0xFFFFFDF8);
  static const Color surfaceMuted = Color(0xFFF7F8FC);
  static const Color textPrimary = navy;
  static const Color card = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE8EDF5);
  static const Color textSecondary = Color(0xFF718096);

  // Alias semantik
  static const Color success = toyGreen;
  static const Color danger = coralRed;

  // Latar lembut
  static const Color yellowSoft = primarySoft;
  static const Color blueSoft = Color(0xFFEAF2FE);
  static const Color greenSoft = Color(0xFFE3F7EE);
  static const Color redSoft = Color(0xFFFDEBEA);
  static const Color purpleSoft = Color(0xFFF0EDFD);

  static const List<Color> toyPalette = [
    skyBlue,
    coralRed,
    toyGreen,
    sunnyYellow,
    purple,
  ];

  static const List<Color> softPalette = [
    blueSoft,
    redSoft,
    greenSoft,
    yellowSoft,
    purpleSoft,
  ];

  /// Bayangan sangat halus untuk kartu premium.
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: navy.withValues(alpha: 0.045),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get floatingShadow => [
        BoxShadow(
          color: navy.withValues(alpha: 0.08),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
      ];

  static const LinearGradient navyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2B3B59), navy],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFD46E), primary],
  );
}
