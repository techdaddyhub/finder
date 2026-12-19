import 'dart:convert';
import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import '../models/lead_dossier.dart';
import 'file_saver_stub.dart'
    if (dart.library.io) 'file_saver_io.dart'
    if (dart.library.js_interop) 'file_saver_web.dart';

class ExportResult {
  const ExportResult({
    required this.format,
    required this.fileName,
    required this.summary,
    this.savedPath,
  });

  final String format;
  final String fileName;
  final String summary;
  final String? savedPath;
}

class FinderExportService {
  static const List<String> _headers = [
    'Full Name',
    'Job Title',
    'Company',
    'Industry',
    'City',
    'Country',
    'Latitude',
    'Longitude',
    'Primary Email',
    'Email Tier',
    'MX Verified',
    'Phone (E.164)',
    'LinkedIn',
    'X',
    'Instagram',
    'Facebook',
    'WeChat',
    'TikTok',
    'Discord',
    'Website',
    'Confidence %',
    'Source URL',
  ];

  static List<String> _rowValues(LeadDossier lead) {
    final email = lead.primaryEmail;
    final phone = lead.phones.isNotEmpty ? lead.phones.first.e164 : '';
    final source =
        lead.attributions.isNotEmpty ? lead.attributions.first.sourceUrl : '';
    return [
      lead.fullName,
      lead.jobTitle,
      lead.company,
      lead.industryNiche,
      lead.location.city,
      lead.location.country,
      lead.location.lat.toStringAsFixed(4),
      lead.location.lng.toStringAsFixed(4),
      email?.address ?? '',
      email?.tier ?? '',
      (email?.mxVerified ?? false) ? 'Yes' : 'No',
      phone,
      lead.socials.linkedin ?? '',
      lead.socials.xTwitter ?? '',
      lead.socials.instagram ?? '',
      lead.socials.facebook ?? '',
      lead.socials.wechat ?? '',
      lead.socials.tiktok ?? '',
      lead.socials.discord ?? '',
      lead.socials.website ?? '',
      '${lead.confidenceScore}',
      source,
    ];
  }

  static String buildCsv(List<LeadDossier> leads) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final buf = StringBuffer();
    buf.writeln(_headers.map(esc).join(','));
    for (final lead in leads) {
      buf.writeln(_rowValues(lead).map(esc).join(','));
    }
    return buf.toString();
  }

  static String buildJson(List<LeadDossier> leads) {
    return const JsonEncoder.withIndent('  ')
        .convert(leads.map((l) => l.toJson()).toList());
  }

  static String buildVCard(List<LeadDossier> leads) {
    final blocks = <String>[];
    for (final lead in leads) {
      final lines = <String>[
        'BEGIN:VCARD',
        'VERSION:3.0',
        'FN:${lead.fullName}',
        'ORG:${lead.company}',
        'TITLE:${lead.jobTitle}',
        'ADR;TYPE=WORK:;;${lead.location.officeAddress ?? ''};${lead.location.city};${lead.location.stateRegion ?? ''};;${lead.location.country}',
      ];
      for (final e in lead.emails) {
        lines.add('EMAIL;TYPE=WORK:${e.address}');
      }
      for (final p in lead.phones) {
        lines.add('TEL;TYPE=WORK:${p.e164}');
      }
      if (lead.socials.website != null) {
        lines.add('URL:${lead.socials.website}');
      }
      final notes = [
        'Niche: ${lead.industryNiche}',
        'Confidence: ${lead.confidenceScore}%',
        if (lead.socials.wechat != null) 'WeChat: ${lead.socials.wechat}',
        if (lead.socials.discord != null) 'Discord: ${lead.socials.discord}',
      ];
      lines.add('NOTE:${notes.join(' | ')}');
      lines.add('END:VCARD');
      blocks.add(lines.join('\r\n'));
    }
    return '${blocks.join('\r\n')}\r\n';
  }

  static List<int> buildXlsxBytes(List<LeadDossier> leads, String listName) {
    final excel = Excel.createExcel();
    final sheetName = listName.isEmpty
        ? 'FinderLeads'
        : listName.substring(0, listName.length > 28 ? 28 : listName.length);
    final sheet = excel[sheetName];
    sheet.appendRow(_headers.map((h) => TextCellValue(h)).toList());
    for (final lead in leads) {
      sheet.appendRow(_rowValues(lead).map((v) => TextCellValue(v)).toList());
    }
    excel.delete('Sheet1');
    return excel.encode() ?? <int>[];
  }

  static Future<ExportResult> exportToDevice({
    required String format,
    required List<LeadDossier> leads,
    required String listName,
  }) async {
    final safeBase = listName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = '${safeBase.isEmpty ? 'finder_leads' : safeBase}.$format';
    late final List<int> bytes;
    late final String mimeType;
    String? clipboardText;

    switch (format) {
      case 'csv':
        clipboardText = buildCsv(leads);
        bytes = utf8.encode(clipboardText);
        mimeType = 'text/csv;charset=utf-8';
        break;
      case 'json':
        clipboardText = buildJson(leads);
        bytes = utf8.encode(clipboardText);
        mimeType = 'application/json;charset=utf-8';
        break;
      case 'vcf':
        clipboardText = buildVCard(leads);
        bytes = utf8.encode(clipboardText);
        mimeType = 'text/vcard;charset=utf-8';
        break;
      case 'xlsx':
        bytes = buildXlsxBytes(leads, listName);
        mimeType =
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
        break;
      default:
        clipboardText = buildCsv(leads);
        bytes = utf8.encode(clipboardText);
        mimeType = 'text/csv;charset=utf-8';
    }

    String? savedPath;
    try {
      savedPath = await saveExportBytes(
        fileName: fileName,
        bytes: bytes,
        mimeType: mimeType,
      );
    } catch (_) {}

    if (clipboardText != null && savedPath == null) {
      await Clipboard.setData(ClipboardData(text: clipboardText));
    }

    return ExportResult(
      format: format.toUpperCase(),
      fileName: fileName,
      savedPath: savedPath,
      summary: savedPath != null
          ? 'Exported ${leads.length} lead(s) -> $savedPath'
          : 'Exported ${leads.length} lead(s) (${format.toUpperCase()}) copied to clipboard',
    );
  }
}
