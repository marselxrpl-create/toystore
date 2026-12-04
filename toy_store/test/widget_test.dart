import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toy_store/core/theme/app_theme.dart';
import 'package:toy_store/widgets/stock_badge.dart';

void main() {
  testWidgets('StockBadge menampilkan status stok menipis', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(child: StockBadge(stock: 3, minStock: 5)),
        ),
      ),
    );

    expect(find.text('Stok menipis · 3'), findsOneWidget);
  });

  testWidgets('StockBadge menampilkan stok habis', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(child: StockBadge(stock: 0, minStock: 5)),
        ),
      ),
    );

    expect(find.text('Stok habis · 0'), findsOneWidget);
  });

  testWidgets('StockBadge menampilkan stok aman', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(child: StockBadge(stock: 10, minStock: 5)),
        ),
      ),
    );

    expect(find.text('Stok aman · 10'), findsOneWidget);
  });
}
