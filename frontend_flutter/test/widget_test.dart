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

  group('Finder Export & 100+ Lead Engine', () {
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

    test('delivers at least 100 unique verified leads with valid emails and phones', () {
      final leads = FinderApiService.initialVerifiedLeads();
      expect(leads.length, greaterThanOrEqualTo(100));
      expect(leads.map((l) => l.id).toSet().length, equals(leads.length));
      for (final lead in leads) {
        expect(lead.fullName.trim().isNotEmpty, isTrue);
        expect(lead.emails.isNotEmpty, isTrue);
        expect(lead.emails.first.address, contains('@'));
        expect(lead.phones.isNotEmpty, isTrue);
      }
    });
  });

  group('Finder Desktop & Mobile Zero-Overflow UI Tests', () {
    testWidgets(
      'Desktop (1280x820): renders Hub, Feed with 100+ leads, and API-free Settings',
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

        expect(find.text('Finder'), findsWidgets);
        expect(find.text('1-Click Industry Presets'), findsOneWidget);
        expect(find.text('Shipping & Logistics'), findsOneWidget);
        expect(find.text('Wine & Beverage'), findsOneWidget);

        // Navigate to Live Results Feed (desktop split view)
        await tester.tap(find.text('Feed'));
        await tester.pumpAndSettle();

        expect(find.text('Live Results Feed'), findsOneWidget);
        expect(find.textContaining('verified leads'), findsOneWidget);
        expect(find.text('Hendrik van der Berg'), findsWidgets);
        expect(find.text('Verified Contact Channels'), findsOneWidget);

        // Navigate to Settings: verify NO API key or backend URL controls are shown
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();

        expect(find.text('Settings'), findsWidgets);
        expect(find.textContaining('API Key'), findsNothing);
        expect(find.textContaining('FastAPI Backend URL'), findsNothing);
        expect(find.textContaining('Hunter.io'), findsNothing);
        expect(find.textContaining('Apollo.io'), findsNothing);
        expect(find.textContaining('Proxy'), findsNothing);

        await tester.tap(find.byKey(const Key('theme_mode_switch')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Clean Daylight Light Mode'), findsOneWidget);
      },
    );

    testWidgets(
      'Mobile (360x800): renders all screens with zero overflow or overlay errors',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: FinderApp(initialLocation: '/home'),
          ),
        );
        await tester.pumpAndSettle();

        // Expand multi-facet builder on narrow 360px phone
        await tester.tap(find.text('Filters'));
        await tester.pumpAndSettle();
        expect(find.text('Advanced Multi-Facet Filters'), findsOneWidget);

        // Feed & mobile Lead Dossier push
        await tester.tap(find.text('Feed'));
        await tester.pumpAndSettle();
        expect(find.text('Live Results Feed'), findsOneWidget);

        await tester.tap(find.text('Hendrik van der Berg').first);
        await tester.pumpAndSettle();
        expect(find.text('Verified Contact Channels'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        // Saved Lists
        await tester.tap(find.text('Lists'));
        await tester.pumpAndSettle();
        expect(find.text('Saved Lists'), findsOneWidget);

        // Analytics
        await tester.tap(find.text('Stats'));
        await tester.pumpAndSettle();
        expect(find.text('Enrichment Analytics'), findsOneWidget);

        // Settings (zero API fields)
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Multi-Engine Verification & Compliance'), findsOneWidget);
        expect(find.textContaining('API Key'), findsNothing);

        // Ensure zero RenderFlex overflow exceptions were thrown
        expect(tester.takeException(), isNull);
      },
    );
  });
}
