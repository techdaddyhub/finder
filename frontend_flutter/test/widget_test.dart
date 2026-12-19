import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:finder_app/main.dart';
import 'package:finder_app/services/export_service.dart';
import 'package:finder_app/services/finder_api_service.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Finder Export Service', () {
    test('generates valid CSV, JSON, vCard, and XLSX payloads', () {
      final leads = FinderApiService.builtInDemoLeads().take(2).toList();

      final csv = FinderExportService.buildCsv(leads);
      expect(csv, contains('Full Name'));
      expect(csv, contains('Hendrik van der Berg'));

      final json = FinderExportService.buildJson(leads);
      expect(json, contains('europortlogistics.nl'));

      final vcf = FinderExportService.buildVCard(leads);
      expect(vcf, contains('BEGIN:VCARD'));
      expect(vcf, contains('FN:Hendrik van der Berg'));
      expect(vcf, contains('END:VCARD'));

      final xlsxBytes = FinderExportService.buildXlsxBytes(leads, 'TestLeads');
      expect(xlsxBytes.length, greaterThan(200));
    });
  });

  group('Finder UI Smoke Tests', () {
    testWidgets(
      'renders Command Search Hub, Industry Presets, Feed Split View, and Settings',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: FinderApp(initialLocation: '/home'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Command Search Hub'), findsOneWidget);
        expect(find.text('1-Click Industry Presets'), findsOneWidget);
        expect(find.text('Shipping & Logistics'), findsOneWidget);
        expect(find.text('Wine & Beverage'), findsOneWidget);

        // Navigate to Live Results Feed (desktop split view)
        await tester.tap(find.text('Feed'));
        await tester.pumpAndSettle();

        expect(find.text('Live Results Feed'), findsOneWidget);
        expect(find.text('Hendrik van der Berg'), findsWidgets);
        expect(find.text('Verified Contact Channels'), findsOneWidget);

        // Navigate to Settings and toggle Dark/Light Mode
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();

        expect(find.text('Settings & Providers'), findsOneWidget);
        await tester.tap(find.byKey(const Key('theme_mode_switch')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Clean Daylight Light Mode'), findsOneWidget);
      },
    );
  });
}
