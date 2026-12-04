import 'package:flutter/widgets.dart';

/// Token ukuran agar tampilan konsisten di seluruh halaman.
class AppSizes {
  const AppSizes._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;

  /// Kartu 18px, tombol & input 14px sesuai design system.
  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 18;
  static const double radiusXl = 26;

  static const double pagePadding = 20;

  /// Lebar konten maksimum di layar besar agar baris tidak terlalu panjang.
  static const double maxContentWidth = 1120;
  static const double maxReadingWidth = 720;

  static const double tabletBreakpoint = 600;
  static const double desktopBreakpoint = 980;

  static const EdgeInsets pageInsets = EdgeInsets.fromLTRB(
    pagePadding,
    lg,
    pagePadding,
    xxl,
  );

  /// Batas lebar konten yang dipakai halaman bertab.
  static Widget contentWidth(Widget child, {double maxWidth = maxContentWidth}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
