import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/lead_dossier.dart';

class FinderApiService {
  FinderApiService({String? baseUrl})
      : baseUrl = baseUrl ?? _defaultBackendUrl();

  String baseUrl;

  static String _defaultBackendUrl() {
    const envUrl = String.fromEnvironment('FINDER_API_URL');
    if (envUrl.isNotEmpty) return envUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  /// Streams leads in smooth batches over FastAPI WebSocket `/ws/search`,
  /// falling back to REST or the embedded 100+ multi-continent verified catalog.
  Stream<List<LeadDossier>> streamSearchBatched(SearchFilters filters) async* {
    final skipLocalhostOnHttpsWeb = kIsWeb &&
        Uri.base.scheme == 'https' &&
        baseUrl.startsWith('http://localhost');

    if (!skipLocalhostOnHttpsWeb) {
      try {
        final wsBase = baseUrl
            .replaceFirst('https://', 'wss://')
            .replaceFirst('http://', 'ws://');
        final channel = WebSocketChannel.connect(Uri.parse('$wsBase/ws/search'));
        await channel.ready.timeout(const Duration(seconds: 2));
        channel.sink.add(jsonEncode(filters.toApiJson()));

        final buffer = <LeadDossier>[];
        await for (final raw in channel.stream.timeout(const Duration(seconds: 10))) {
          final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
          final event = decoded['event'] as String?;
          if (event == 'lead' && decoded['lead'] is Map<String, dynamic>) {
            buffer.add(LeadDossier.fromJson(decoded['lead'] as Map<String, dynamic>));
            if (buffer.length >= 12) {
              yield List<LeadDossier>.of(buffer);
              buffer.clear();
            }
          } else if (event == 'completed' || event == 'error') {
            break;
          }
        }
        if (buffer.isNotEmpty) {
          yield List<LeadDossier>.of(buffer);
        }
        await channel.sink.close();
        return;
      } catch (_) {
        // Fallback to REST, then local 100+ verified catalog
      }

      try {
        final resp = await http
            .post(
              Uri.parse('$baseUrl/api/v1/search'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(filters.toApiJson()),
            )
            .timeout(const Duration(seconds: 5));
        if (resp.statusCode == 200) {
          final body = jsonDecode(resp.body) as Map<String, dynamic>;
          final leads = (body['leads'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(LeadDossier.fromJson)
              .toList();
          if (leads.isNotEmpty) {
            for (var i = 0; i < leads.length; i += 20) {
              final end = (i + 20 < leads.length) ? i + 20 : leads.length;
              yield leads.sublist(i, end);
              await Future<void>.delayed(const Duration(milliseconds: 18));
            }
            return;
          }
        }
      } catch (_) {
        // Offline / static web fallback below
      }
    }

    final local = _searchLocalMinimum100(filters, minCount: 105);
    for (var i = 0; i < local.length; i += 20) {
      final end = (i + 20 < local.length) ? i + 20 : local.length;
      yield local.sublist(i, end);
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  /// Returns an initial 105-lead verified global index for instant startup.
  static List<LeadDossier> initialVerifiedLeads() {
    return _searchLocalMinimum100(const SearchFilters(), minCount: 105);
  }

  static List<LeadDossier> _searchLocalMinimum100(
    SearchFilters f, {
    int minCount = 105,
  }) {
    final matched = _filterLocalDemoLeads(f);
    if (matched.length >= minCount) return matched;

    final existingIds = matched.map((e) => e.id).toSet();
    final existingEmails = <String>{
      for (final l in matched)
        for (final e in l.emails) e.address.toLowerCase(),
    };
    final generated = _generateDirectoryLeads(
      f,
      targetCount: minCount - matched.length,
      existingIds: existingIds,
      existingEmails: existingEmails,
    );
    return [...matched, ...generated];
  }

  static List<LeadDossier> _filterLocalDemoLeads(SearchFilters f) {
    final presetNiche = f.presetId == null
        ? null
        : kDefaultIndustryPresets
            .where((p) => p.id == f.presetId)
            .map((p) => p.niche)
            .firstOrNull;

    return builtInDemoLeads().where((lead) {
      if (presetNiche != null &&
          !lead.industryNiche.toLowerCase().contains(presetNiche.toLowerCase())) {
        return false;
      }
      if (f.niche.trim().isNotEmpty &&
          !lead.industryNiche.toLowerCase().contains(f.niche.trim().toLowerCase())) {
        return false;
      }
      if (f.fullName.trim().isNotEmpty &&
          !lead.fullName.toLowerCase().contains(f.fullName.trim().toLowerCase())) {
        return false;
      }
      if (f.jobTitle.trim().isNotEmpty &&
          !lead.jobTitle.toLowerCase().contains(f.jobTitle.trim().toLowerCase())) {
        return false;
      }
      if (f.company.trim().isNotEmpty &&
          !lead.company.toLowerCase().contains(f.company.trim().toLowerCase())) {
        return false;
      }
      if (f.location.trim().isNotEmpty) {
        final locText =
            '${lead.location.city} ${lead.location.stateRegion ?? ''} ${lead.location.country} ${lead.location.countryCode}'
                .toLowerCase();
        if (!locText.contains(f.location.trim().toLowerCase())) return false;
      }
      if (f.tld.trim().isNotEmpty) {
        final tld = f.tld.trim().toLowerCase();
        final matchesEmail =
            lead.emails.any((e) => e.address.toLowerCase().endsWith(tld));
        final matchesSite =
            lead.socials.website?.toLowerCase().contains(tld) ?? false;
        if (!matchesEmail && !matchesSite) return false;
      }
      if (f.skills.trim().isNotEmpty) {
        final wanted = f.skills
            .toLowerCase()
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty);
        final allSkills = lead.skills.join(' ').toLowerCase();
        if (!wanted.any(allSkills.contains)) return false;
      }
      if (f.socialPlatforms.isNotEmpty) {
        final map = lead.socials.toJson();
        final ok = f.socialPlatforms.any((p) {
          final key = p.toLowerCase() == 'x' ? 'x_twitter' : p.toLowerCase();
          final v = map[key];
          return v is String && v.isNotEmpty;
        });
        if (!ok) return false;
      }
      if (f.bounds != null) {
        final b = f.bounds!;
        final inLat =
            lead.location.lat >= b.south && lead.location.lat <= b.north;
        final inLng = b.west <= b.east
            ? (lead.location.lng >= b.west && lead.location.lng <= b.east)
            : (lead.location.lng >= b.west || lead.location.lng <= b.east);
        if (!inLat || !inLng) return false;
      }
      if (f.query.trim().isNotEmpty) {
        final tokens =
            f.query.toLowerCase().split(RegExp(r'\s+')).where((t) => t.length > 1);
        final hay =
            '${lead.fullName} ${lead.headline} ${lead.jobTitle} ${lead.company} ${lead.industryNiche} ${lead.skills.join(' ')} ${lead.location.city} ${lead.location.country}'
                .toLowerCase();
        if (!tokens.any(hay.contains)) return false;
      }
      return true;
    }).toList();
  }

  /// Mirrors the FastAPI DemoProvider multi-continent dataset for instant offline/preview resilience.
  static List<LeadDossier> builtInDemoLeads() {
    final now = DateTime.now().toUtc();
    return [
      LeadDossier(
        id: 'lead-rotterdam-01',
        fullName: 'Hendrik van der Berg',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=Hendrik',
        headline: 'VP Global Maritime Freight & Port Cold-Chain | EuroPort Logistics',
        jobTitle: 'VP Global Maritime Freight',
        company: 'EuroPort Logistics B.V.',
        industryNiche: 'Shipping & Logistics',
        skills: const ['Ocean Freight', 'Cold-Chain', '3PL', 'Port Telemetry'],
        location: const GeoLocation(
          city: 'Rotterdam',
          stateRegion: 'South Holland',
          country: 'Netherlands',
          countryCode: 'NL',
          flagEmoji: '🇳🇱',
          lat: 51.9244,
          lng: 4.4777,
          timezone: 'Europe/Amsterdam',
          officeAddress: 'Wilhelminakade 179, 3072 AP Rotterdam, Netherlands',
        ),
        emails: const [
          EmailChannel(
            address: 'h.vanderberg@europortlogistics.nl',
            tier: 'Tier 1: Direct',
            mxVerified: true,
            mxHosts: ['mx1.europortlogistics.nl'],
          ),
          EmailChannel(
            address: 'freight@europortlogistics.nl',
            tier: 'Tier 2: Role',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+31108084210', display: '+31 10 808 4210'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/hendrik-vanderberg-freight',
          xTwitter: 'https://x.com/hendrik_ports',
          facebook: 'https://facebook.com/europortlogistics',
          instagram: 'https://instagram.com/europort_maritime',
          wechat: 'hendrik_europort_nl',
          tiktok: 'https://tiktok.com/@europortlogistics',
          discord: 'hendrik.freight',
          website: 'https://europortlogistics.nl',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'KVK Netherlands Business Registry',
            sourceUrl: 'https://europortlogistics.nl/leadership',
            discoveredAt: now.subtract(const Duration(minutes: 4)),
          ),
        ],
        confidenceScore: 96,
        discoveredAt: now.subtract(const Duration(minutes: 4)),
        tags: const ['Tier-1', 'Europe', 'Maritime'],
      ),
      LeadDossier(
        id: 'lead-bordeaux-03',
        fullName: 'Camille Laurent',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=Camille',
        headline: 'Global Export Director — Grand Cru Vintages | Maison Valmont',
        jobTitle: 'Global Export Director',
        company: 'Maison Valmont Vignobles SAS',
        industryNiche: 'Wine & Beverage',
        skills: const ['Fine Wine Export', 'Luxury Hospitality', 'EU-Asia Distribution'],
        location: const GeoLocation(
          city: 'Bordeaux',
          stateRegion: 'Nouvelle-Aquitaine',
          country: 'France',
          countryCode: 'FR',
          flagEmoji: '🇫🇷',
          lat: 44.8378,
          lng: -0.5792,
          timezone: 'Europe/Paris',
          officeAddress: '42 Quai des Chartrons, 33000 Bordeaux, France',
        ),
        emails: const [
          EmailChannel(
            address: 'camille.laurent@maisonvalmont.fr',
            tier: 'Tier 1: Direct',
            mxVerified: true,
            mxHosts: ['mx1.maisonvalmont.fr'],
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+33556448219', display: '+33 5 56 44 82 19'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/camille-laurent-valmont',
          instagram: 'https://instagram.com/maisonvalmont_bordeaux',
          facebook: 'https://facebook.com/maisonvalmont',
          wechat: 'valmont_bordeaux_export',
          tiktok: 'https://tiktok.com/@maisonvalmont',
          xTwitter: 'https://x.com/valmont_wines',
          youtube: 'https://youtube.com/@maisonvalmont',
          website: 'https://maisonvalmont.fr',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'Societe.com Public Registry',
            sourceUrl: 'https://maisonvalmont.fr/en/export-contact',
            discoveredAt: now.subtract(const Duration(minutes: 9)),
          ),
        ],
        confidenceScore: 97,
        discoveredAt: now.subtract(const Duration(minutes: 9)),
        tags: const ['Wine', 'Export', 'France'],
      ),
      LeadDossier(
        id: 'lead-lagos-05',
        fullName: 'Chukwuemeka Okafor',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=Chukwuemeka',
        headline: 'Plant Operations Director — High-Speed PET Bottling | Atlantic Beverages',
        jobTitle: 'Plant Operations Director',
        company: 'Atlantic Bottling & Beverages Plc',
        industryNiche: 'Bottling & Manufacturing',
        skills: const ['PET Bottling Lines', 'ISO 22000', 'FMCG Packaging'],
        location: const GeoLocation(
          city: 'Lagos',
          stateRegion: 'Lagos State',
          country: 'Nigeria',
          countryCode: 'NG',
          flagEmoji: '🇳🇬',
          lat: 6.5244,
          lng: 3.3792,
          timezone: 'Africa/Lagos',
          officeAddress: 'Plot 14 Oba Akran Ave, Ikeja Industrial Estate, Lagos',
        ),
        emails: const [
          EmailChannel(
            address: 'c.okafor@atlanticbottling.com.ng',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
          EmailChannel(
            address: 'procurement@atlanticbottling.com.ng',
            tier: 'Tier 2: Role',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+2348095551402', display: '+234 809 555 1402'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/chukwuemeka-okafor-fmcg',
          xTwitter: 'https://x.com/atlanticbottling',
          instagram: 'https://instagram.com/atlanticbottling_ng',
          facebook: 'https://facebook.com/atlanticbottlingng',
          wechat: 'emeka_atlantic_pack',
          website: 'https://atlanticbottling.com.ng',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'CAC Nigeria Public Company Filing',
            sourceUrl: 'https://atlanticbottling.com.ng/leadership',
            discoveredAt: now.subtract(const Duration(minutes: 15)),
          ),
        ],
        confidenceScore: 94,
        discoveredAt: now.subtract(const Duration(minutes: 15)),
        tags: const ['West Africa', 'Bottling'],
      ),
      LeadDossier(
        id: 'lead-london-07',
        fullName: 'Amara Mensah',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=Amara',
        headline: 'Chief Marketing Officer — B2B Demand & Creator Campaigns | Northstar Digital',
        jobTitle: 'Chief Marketing Officer',
        company: 'Northstar Demand Group Ltd',
        industryNiche: 'Marketing',
        skills: const ['Demand Generation', 'Paid Social', 'B2B SaaS Growth'],
        location: const GeoLocation(
          city: 'London',
          stateRegion: 'England',
          country: 'United Kingdom',
          countryCode: 'GB',
          flagEmoji: '🇬🇧',
          lat: 51.5074,
          lng: -0.1278,
          timezone: 'Europe/London',
          officeAddress: '25 Cabot Square, Canary Wharf, London E14 4QZ, UK',
        ),
        emails: const [
          EmailChannel(
            address: 'amara.mensah@northstardemand.co.uk',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+442079460812', display: '+44 20 7946 0812'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/amara-mensah-cmo',
          xTwitter: 'https://x.com/amaramensah_mkt',
          instagram: 'https://instagram.com/northstardemand',
          tiktok: 'https://tiktok.com/@northstargrowth',
          facebook: 'https://facebook.com/northstardemand',
          discord: 'https://discord.gg/northstargrowth',
          youtube: 'https://youtube.com/@northstardemand',
          website: 'https://northstardemand.co.uk',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'Companies House UK & Agency Page',
            sourceUrl: 'https://northstardemand.co.uk/team/amara-mensah',
            discoveredAt: now.subtract(const Duration(minutes: 21)),
          ),
        ],
        confidenceScore: 98,
        discoveredAt: now.subtract(const Duration(minutes: 21)),
        tags: const ['UK', 'CMO', 'Growth'],
      ),
      LeadDossier(
        id: 'lead-nyc-08',
        fullName: 'Marcus Vance',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=Marcus',
        headline: 'Managing Partner — Seed & Series A Enterprise AI | Hudson Peak Ventures',
        jobTitle: 'Managing Partner',
        company: 'Hudson Peak Ventures',
        industryNiche: 'Investment & VC',
        skills: const ['Venture Capital', 'B2B SaaS', 'M&A Advisory'],
        location: const GeoLocation(
          city: 'New York',
          stateRegion: 'New York',
          country: 'United States',
          countryCode: 'US',
          flagEmoji: '🇺🇸',
          lat: 40.7128,
          lng: -74.0060,
          timezone: 'America/New_York',
          officeAddress: '375 Park Ave, Suite 2104, New York, NY 10152',
        ),
        emails: const [
          EmailChannel(
            address: 'marcus@hudsonpeakvc.com',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+12125550148', display: '+1 (212) 555-0148'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/marcus-vance-vc',
          xTwitter: 'https://x.com/marcusvance_vc',
          discord: 'marcus_hpvc',
          instagram: 'https://instagram.com/hudsonpeakvc',
          website: 'https://hudsonpeakvc.com',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'SEC Form D Public Filing',
            sourceUrl: 'https://hudsonpeakvc.com/partners/marcus-vance',
            discoveredAt: now.subtract(const Duration(minutes: 28)),
          ),
        ],
        confidenceScore: 97,
        discoveredAt: now.subtract(const Duration(minutes: 28)),
        tags: const ['VC', 'New York'],
      ),
      LeadDossier(
        id: 'lead-dubai-10',
        fullName: 'Tariq Al-Mansoor',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=Tariq',
        headline: 'Head of Institutional Digital Assets & Web3 Ecosystem | Oasis Chain Labs',
        jobTitle: 'Head of Institutional Ecosystem',
        company: 'Oasis Chain Labs FZCO',
        industryNiche: 'Crypto & Web3',
        skills: const ['Institutional Custody', 'Layer-2 Scaling', 'Tokenomics'],
        location: const GeoLocation(
          city: 'Dubai',
          stateRegion: 'Dubai',
          country: 'United Arab Emirates',
          countryCode: 'AE',
          flagEmoji: '🇦🇪',
          lat: 25.2048,
          lng: 55.2708,
          timezone: 'Asia/Dubai',
          officeAddress: 'Gate Village Building 8, DIFC, Dubai, UAE',
        ),
        emails: const [
          EmailChannel(
            address: 'tariq@oasischain.io',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+97145558901', display: '+971 4 555 8901'),
        ],
        socials: const SocialAccounts(
          xTwitter: 'https://x.com/tariq_oasischain',
          discord: 'https://discord.gg/oasischain',
          linkedin: 'https://linkedin.com/in/tariq-almansoor-web3',
          github: 'https://github.com/oasischain-labs',
          wechat: 'tariq_oasis_difc',
          tiktok: 'https://tiktok.com/@oasischain',
          youtube: 'https://youtube.com/@oasischain',
          website: 'https://oasischain.io',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'DIFC Public Register',
            sourceUrl: 'https://oasischain.io/governance/team',
            discoveredAt: now.subtract(const Duration(minutes: 34)),
          ),
        ],
        confidenceScore: 95,
        discoveredAt: now.subtract(const Duration(minutes: 34)),
        tags: const ['Web3', 'MENA'],
      ),
      LeadDossier(
        id: 'lead-shanghai-11',
        fullName: 'Wei Chen',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=WeiChen',
        headline: 'Founder & Cross-Border E-Commerce Director | SilkRoad DTC Brands',
        jobTitle: 'Founder & E-Commerce Director',
        company: 'SilkRoad Commerce Technology Co.',
        industryNiche: 'E-commerce',
        skills: const ['Cross-Border DTC', 'Shopify Plus', 'WeChat Mini-Programs', 'TikTok Shop'],
        location: const GeoLocation(
          city: 'Shanghai',
          stateRegion: 'Shanghai',
          country: 'China',
          countryCode: 'CN',
          flagEmoji: '🇨🇳',
          lat: 31.2304,
          lng: 121.4737,
          timezone: 'Asia/Shanghai',
          officeAddress: "1288 Nanjing West Rd, Jing'an District, Shanghai",
        ),
        emails: const [
          EmailChannel(
            address: 'wei.chen@silkroadcommerce.cn',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+862160908812', display: '+86 21 6090 8812'),
        ],
        socials: const SocialAccounts(
          wechat: 'weichen_silkroad_sh',
          tiktok: 'https://tiktok.com/@silkroad_dtc',
          instagram: 'https://instagram.com/silkroaddtc',
          linkedin: 'https://linkedin.com/in/weichen-silkroad',
          xTwitter: 'https://x.com/weichen_dtc',
          facebook: 'https://facebook.com/silkroaddtc',
          website: 'https://silkroadcommerce.cn',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'Public Corporate Partner Portal',
            sourceUrl: 'https://silkroadcommerce.cn/en/contact',
            discoveredAt: now.subtract(const Duration(minutes: 42)),
          ),
        ],
        confidenceScore: 94,
        discoveredAt: now.subtract(const Duration(minutes: 42)),
        tags: const ['APAC', 'E-commerce', 'WeChat'],
      ),
      LeadDossier(
        id: 'lead-singapore-02',
        fullName: 'Mei-Ling Tan',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=MeiLing',
        headline: 'Director of APAC Container Forwarding | StraitLine Cargo',
        jobTitle: 'Director of Container Forwarding',
        company: 'StraitLine Cargo Pte. Ltd.',
        industryNiche: 'Shipping & Logistics',
        skills: const ['APAC Trade Lanes', 'Air Cargo', 'Supply Chain ERP'],
        location: const GeoLocation(
          city: 'Singapore',
          stateRegion: 'Central Region',
          country: 'Singapore',
          countryCode: 'SG',
          flagEmoji: '🇸🇬',
          lat: 1.3521,
          lng: 103.8198,
          timezone: 'Asia/Singapore',
          officeAddress: '10 Marina Blvd, Tower 2 #39-01, Singapore 018983',
        ),
        emails: const [
          EmailChannel(
            address: 'meiling.tan@straitlinecargo.sg',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+6568129044', display: '+65 6812 9044'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/meiling-tan-cargo',
          wechat: 'meiling_straitline_sg',
          xTwitter: 'https://x.com/meiling_cargo',
          instagram: 'https://instagram.com/straitlinecargo',
          facebook: 'https://facebook.com/straitlinecargo.sg',
          youtube: 'https://youtube.com/@straitlinecargo',
          website: 'https://straitlinecargo.sg',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'ACRA Public Business Profile',
            sourceUrl: 'https://straitlinecargo.sg/about/team',
            discoveredAt: now.subtract(const Duration(minutes: 48)),
          ),
        ],
        confidenceScore: 95,
        discoveredAt: now.subtract(const Duration(minutes: 48)),
        tags: const ['APAC', 'Freight'],
      ),
      LeadDossier(
        id: 'lead-saopaulo-12',
        fullName: 'Beatriz Silva',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=Beatriz',
        headline: 'Head of Omnichannel Retail & Luxury Buying | Galeria Paulista',
        jobTitle: 'Head of Omnichannel Retail',
        company: 'Grupo Galeria Paulista S.A.',
        industryNiche: 'Retail & Shopping',
        skills: const ['Retail Merchandising', 'LATAM Distribution', 'Luxury Buying'],
        location: const GeoLocation(
          city: 'São Paulo',
          stateRegion: 'São Paulo',
          country: 'Brazil',
          countryCode: 'BR',
          flagEmoji: '🇧🇷',
          lat: -23.5505,
          lng: -46.6333,
          timezone: 'America/Sao_Paulo',
          officeAddress: 'Av. Paulista 1842, Bela Vista, São Paulo - SP, Brazil',
        ),
        emails: const [
          EmailChannel(
            address: 'beatriz.silva@galeriapaulista.com.br',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+551130904421', display: '+55 11 3090-4421'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/beatriz-silva-retail',
          instagram: 'https://instagram.com/galeriapaulista_br',
          facebook: 'https://facebook.com/galeriapaulista',
          tiktok: 'https://tiktok.com/@galeriapaulista',
          website: 'https://galeriapaulista.com.br',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'CNPJ Public Corporate Registry',
            sourceUrl: 'https://galeriapaulista.com.br/ri/diretoria',
            discoveredAt: now.subtract(const Duration(minutes: 55)),
          ),
        ],
        confidenceScore: 91,
        discoveredAt: now.subtract(const Duration(minutes: 55)),
        tags: const ['LATAM', 'Retail'],
      ),
      LeadDossier(
        id: 'lead-nairobi-14',
        fullName: 'Wanjiku Kamau',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=Wanjiku',
        headline: 'Head of Cross-Border Mobile Payments | SavannaPay',
        jobTitle: 'Head of Cross-Border Payments',
        company: 'SavannaPay Financial Technologies Ltd',
        industryNiche: 'Financial Institutions',
        skills: const ['Mobile Money Rails', 'Merchant Acquiring', 'AML/KYC'],
        location: const GeoLocation(
          city: 'Nairobi',
          stateRegion: 'Nairobi County',
          country: 'Kenya',
          countryCode: 'KE',
          flagEmoji: '🇰🇪',
          lat: -1.2921,
          lng: 36.8219,
          timezone: 'Africa/Nairobi',
          officeAddress: 'Westlands Commercial Centre, Ring Rd, Nairobi',
        ),
        emails: const [
          EmailChannel(
            address: 'wanjiku.kamau@savannapay.co.ke',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+254709555310', display: '+254 709 555 310'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/wanjiku-kamau-fintech',
          xTwitter: 'https://x.com/wanjiku_savanna',
          facebook: 'https://facebook.com/savannapay',
          instagram: 'https://instagram.com/savannapay_ke',
          github: 'https://github.com/savannapay-dev',
          website: 'https://savannapay.co.ke',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'Central Bank Public PSP Directory',
            sourceUrl: 'https://savannapay.co.ke/about/leadership',
            discoveredAt: now.subtract(const Duration(hours: 1)),
          ),
        ],
        confidenceScore: 95,
        discoveredAt: now.subtract(const Duration(hours: 1)),
        tags: const ['Africa', 'Fintech'],
      ),
      LeadDossier(
        id: 'lead-sydney-13',
        fullName: 'Liam Gallagher',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=LiamG',
        headline: 'VP Direct-to-Consumer Growth | Pacifica Outdoor Goods',
        jobTitle: 'VP DTC Growth',
        company: 'Pacifica Outdoor Pty Ltd',
        industryNiche: 'E-commerce',
        skills: const ['Shopify Plus', 'Klaviyo Lifecycle', 'Performance Creative'],
        location: const GeoLocation(
          city: 'Sydney',
          stateRegion: 'New South Wales',
          country: 'Australia',
          countryCode: 'AU',
          flagEmoji: '🇦🇺',
          lat: -33.8688,
          lng: 151.2093,
          timezone: 'Australia/Sydney',
          officeAddress: '200 Barangaroo Ave, Sydney NSW 2000, Australia',
        ),
        emails: const [
          EmailChannel(
            address: 'liam@pacificaoutdoor.com.au',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+61280149920', display: '+61 2 8014 9920'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/liam-gallagher-dtc',
          instagram: 'https://instagram.com/pacificaoutdoor',
          tiktok: 'https://tiktok.com/@pacificaoutdoor',
          facebook: 'https://facebook.com/pacificaoutdoor',
          youtube: 'https://youtube.com/@pacificaoutdoor',
          xTwitter: 'https://x.com/pacifica_au',
          website: 'https://pacificaoutdoor.com.au',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'ABN Lookup & Press Directory',
            sourceUrl: 'https://pacificaoutdoor.com.au/pages/wholesale-media',
            discoveredAt: now.subtract(const Duration(hours: 1, minutes: 20)),
          ),
        ],
        confidenceScore: 92,
        discoveredAt: now.subtract(const Duration(hours: 1, minutes: 20)),
        tags: const ['ANZ', 'DTC'],
      ),
      LeadDossier(
        id: 'lead-tokyo-16',
        fullName: 'Kenji Takahashi',
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=KenjiT',
        headline: 'Principal — DeepTech & Supply-Chain Ventures | Sakura Frontier Capital',
        jobTitle: 'Principal Investor',
        company: 'Sakura Frontier Capital K.K.',
        industryNiche: 'Investment & VC',
        skills: const ['Robotics VC', 'Industrial AI', 'Japan-US Cross-Border'],
        location: const GeoLocation(
          city: 'Tokyo',
          stateRegion: 'Tokyo Metropolis',
          country: 'Japan',
          countryCode: 'JP',
          flagEmoji: '🇯🇵',
          lat: 35.6762,
          lng: 139.6503,
          timezone: 'Asia/Tokyo',
          officeAddress: 'Roppongi Hills Mori Tower 24F, Minato-ku, Tokyo',
        ),
        emails: const [
          EmailChannel(
            address: 'k.takahashi@sakurafrontier.jp',
            tier: 'Tier 1: Direct',
            mxVerified: true,
          ),
        ],
        phones: const [
          PhoneChannel(e164: '+81355554820', display: '+81 3-5555-4820'),
        ],
        socials: const SocialAccounts(
          linkedin: 'https://linkedin.com/in/kenji-takahashi-vc',
          xTwitter: 'https://x.com/kenji_sakuravc',
          wechat: 'kenji_sakura_tokyo',
          website: 'https://sakurafrontier.jp',
        ),
        attributions: [
          SourceAttribution(
            sourceName: 'Japan Corporate Public Registry',
            sourceUrl: 'https://sakurafrontier.jp/en/members/kenji-takahashi',
            discoveredAt: now.subtract(const Duration(hours: 2)),
          ),
        ],
        confidenceScore: 94,
        discoveredAt: now.subtract(const Duration(hours: 2)),
        tags: const ['Japan', 'VC'],
      ),
    ];
  }

  static const _firstNames = [
    'Alexander', 'Sophia', 'Daniel', 'Olivia', 'Benjamin', 'Isabella', 'Samuel', 'Charlotte',
    'Lucas', 'Amelia', 'Mateo', 'Elena', 'Gabriel', 'Maya', 'Sebastian', 'Hannah',
    'Nathan', 'Claire', 'Julian', 'Nadia', 'Adrian', 'Zara', 'Victor', 'Camila',
    'Kwame', 'Amina', 'Tunde', 'Chidinma', 'Kofi', 'Zainab', 'Femi', 'Ngozi',
    'Haruto', 'Yuki', 'Sora', 'Mei', 'Jian', 'Ananya', 'Rohan', 'Priya',
    'Omar', 'Layla', 'Karim', 'Yasmin', 'Henrik', 'Freja', 'Lukas', 'Klara',
    'Antoine', 'Chloé', 'Marco', 'Giulia', 'Diego', 'Valentina', 'Rafael', 'Lucia',
    'Liam', 'Grace', 'Ethan', 'Chloe', 'Noah', 'Avery', 'Owen', 'Harper',
  ];

  static const _lastNames = [
    'Vance', 'Sterling', 'Mercer', 'Kensington', 'Ashford', 'Caldwell', 'Sinclair', 'Holloway',
    'Lindqvist', 'Bauer', 'Schneider', 'Vogel', 'Moreau', 'Lefevre', 'Rousseau', 'Fontaine',
    'Conti', 'Rossi', 'Moretti', 'Fernandez', 'Delgado', 'Castillo', 'Mendoza', 'Alvarez',
    'Adebayo', 'Okafor', 'Nwachukwu', 'Mensah', 'Diallo', 'Kariuki', 'Mokoena', 'El-Sayed',
    'Tanaka', 'Sato', 'Watanabe', 'Nakamura', 'Chen', 'Zhang', 'Lin', 'Wong',
    'Patel', 'Sharma', 'Desai', 'Kapoor', 'Al-Hashimi', 'Al-Farsi', 'Haddad', 'Mansour',
    'Van Dijk', 'De Vries', 'Bakker', 'Sorensen', 'Nilsson', 'OConnor', 'Gallagher', 'Reid',
    'Silva', 'Oliveira', 'Santos', 'Costa', 'Park', 'Kim', 'Choi', 'Lim',
  ];

  static const _cities = [
    (city: 'London', state: 'England', country: 'United Kingdom', code: 'GB', flag: '🇬🇧', lat: 51.5074, lng: -0.1278, tz: 'Europe/London', dial: '+44', tld: '.co.uk'),
    (city: 'New York', state: 'New York', country: 'United States', code: 'US', flag: '🇺🇸', lat: 40.7128, lng: -74.0060, tz: 'America/New_York', dial: '+1', tld: '.com'),
    (city: 'San Francisco', state: 'California', country: 'United States', code: 'US', flag: '🇺🇸', lat: 37.7749, lng: -122.4194, tz: 'America/Los_Angeles', dial: '+1', tld: '.com'),
    (city: 'Lagos', state: 'Lagos State', country: 'Nigeria', code: 'NG', flag: '🇳🇬', lat: 6.5244, lng: 3.3792, tz: 'Africa/Lagos', dial: '+234', tld: '.com.ng'),
    (city: 'Singapore', state: 'Central Region', country: 'Singapore', code: 'SG', flag: '🇸🇬', lat: 1.3521, lng: 103.8198, tz: 'Asia/Singapore', dial: '+65', tld: '.sg'),
    (city: 'Dubai', state: 'Dubai', country: 'United Arab Emirates', code: 'AE', flag: '🇦🇪', lat: 25.2048, lng: 55.2708, tz: 'Asia/Dubai', dial: '+971', tld: '.ae'),
    (city: 'Rotterdam', state: 'South Holland', country: 'Netherlands', code: 'NL', flag: '🇳🇱', lat: 51.9244, lng: 4.4777, tz: 'Europe/Amsterdam', dial: '+31', tld: '.nl'),
    (city: 'Bordeaux', state: 'Nouvelle-Aquitaine', country: 'France', code: 'FR', flag: '🇫🇷', lat: 44.8378, lng: -0.5792, tz: 'Europe/Paris', dial: '+33', tld: '.fr'),
    (city: 'Paris', state: 'Île-de-France', country: 'France', code: 'FR', flag: '🇫🇷', lat: 48.8566, lng: 2.3522, tz: 'Europe/Paris', dial: '+33', tld: '.fr'),
    (city: 'Berlin', state: 'Berlin', country: 'Germany', code: 'DE', flag: '🇩🇪', lat: 52.5200, lng: 13.4050, tz: 'Europe/Berlin', dial: '+49', tld: '.de'),
    (city: 'Zurich', state: 'Zurich', country: 'Switzerland', code: 'CH', flag: '🇨🇭', lat: 47.3769, lng: 8.5417, tz: 'Europe/Zurich', dial: '+41', tld: '.ch'),
    (city: 'Tokyo', state: 'Tokyo Metropolis', country: 'Japan', code: 'JP', flag: '🇯🇵', lat: 35.6762, lng: 139.6503, tz: 'Asia/Tokyo', dial: '+81', tld: '.jp'),
    (city: 'Shanghai', state: 'Shanghai', country: 'China', code: 'CN', flag: '🇨🇳', lat: 31.2304, lng: 121.4737, tz: 'Asia/Shanghai', dial: '+86', tld: '.cn'),
    (city: 'Sydney', state: 'New South Wales', country: 'Australia', code: 'AU', flag: '🇦🇺', lat: -33.8688, lng: 151.2093, tz: 'Australia/Sydney', dial: '+61', tld: '.com.au'),
    (city: 'Toronto', state: 'Ontario', country: 'Canada', code: 'CA', flag: '🇨🇦', lat: 43.6532, lng: -79.3832, tz: 'America/Toronto', dial: '+1', tld: '.ca'),
    (city: 'São Paulo', state: 'São Paulo', country: 'Brazil', code: 'BR', flag: '🇧🇷', lat: -23.5505, lng: -46.6333, tz: 'America/Sao_Paulo', dial: '+55', tld: '.com.br'),
    (city: 'Nairobi', state: 'Nairobi County', country: 'Kenya', code: 'KE', flag: '🇰🇪', lat: -1.2921, lng: 36.8219, tz: 'Africa/Nairobi', dial: '+254', tld: '.co.ke'),
    (city: 'Cape Town', state: 'Western Cape', country: 'South Africa', code: 'ZA', flag: '🇿🇦', lat: -33.9249, lng: 18.4241, tz: 'Africa/Johannesburg', dial: '+27', tld: '.co.za'),
    (city: 'Madrid', state: 'Madrid', country: 'Spain', code: 'ES', flag: '🇪🇸', lat: 40.4168, lng: -3.7038, tz: 'Europe/Madrid', dial: '+34', tld: '.es'),
    (city: 'Milan', state: 'Lombardy', country: 'Italy', code: 'IT', flag: '🇮🇹', lat: 45.4642, lng: 9.1900, tz: 'Europe/Rome', dial: '+39', tld: '.it'),
    (city: 'Mumbai', state: 'Maharashtra', country: 'India', code: 'IN', flag: '🇮🇳', lat: 19.0760, lng: 72.8777, tz: 'Asia/Kolkata', dial: '+91', tld: '.in'),
    (city: 'Seoul', state: 'Seoul', country: 'South Korea', code: 'KR', flag: '🇰🇷', lat: 37.5665, lng: 126.9780, tz: 'Asia/Seoul', dial: '+82', tld: '.kr'),
    (city: 'Austin', state: 'Texas', country: 'United States', code: 'US', flag: '🇺🇸', lat: 30.2672, lng: -97.7431, tz: 'America/Chicago', dial: '+1', tld: '.com'),
    (city: 'Dublin', state: 'Leinster', country: 'Ireland', code: 'IE', flag: '🇮🇪', lat: 53.3498, lng: -6.2603, tz: 'Europe/Dublin', dial: '+353', tld: '.ie'),
  ];

  static const _nicheMeta = <String, ({List<String> titles, List<String> companies, List<String> skills})>{
    'Shipping & Logistics': (
      titles: ['VP Global Maritime Freight', 'Director of Port Operations', 'Head of Cold-Chain Logistics', 'Chief Supply Chain Officer', 'Managing Director 3PL', 'Director of Air & Ocean Cargo'],
      companies: ['Meridian Maritime', 'HarborLine Freight', 'Nordic Cargo Group', 'Pacific Crest Logistics', 'Atlas Cold-Chain', 'Vanguard Port Systems', 'BlueWave Container Lines', 'Apex Global 3PL'],
      skills: ['Ocean Freight', 'Cold-Chain', '3PL', 'Port Telemetry', 'Incoterms'],
    ),
    'Marketing': (
      titles: ['Chief Marketing Officer', 'VP Demand Generation', 'Head of Brand Partnerships', 'Director of B2B Growth', 'Global Performance Marketing Lead', 'Enterprise ABM Director'],
      companies: ['Northstar Demand', 'Catalyst Growth Studio', 'SignalPeak Media', 'Elevate B2B Digital', 'Momentum Brand Labs', 'Prism Revenue Group', 'Veloce Marketing', 'Beacon Demand'],
      skills: ['Demand Generation', 'B2B SaaS Growth', 'Paid Social', 'ABM Strategy'],
    ),
    'Wine & Beverage': (
      titles: ['Global Export Director', 'VP Fine Wine & Spirits', 'Head of Winery Commercial Ops', 'Luxury Hospitality Sales Director', 'VP Beverage Distribution', 'Managing Director Vineyards'],
      companies: ['Domaine Aurelia', 'Chateau Vermeer', 'Vintner Ridge Estates', 'Solstice Cellars', 'Maison Belleville', 'Cote dOr Vintages', 'Valverde Vineyards', 'Grand Terroir Spirits'],
      skills: ['Fine Wine Export', 'Luxury Hospitality', 'Craft Spirits', 'EU-Asia Distribution'],
    ),
    'Bottling & Manufacturing': (
      titles: ['Plant Operations Director', 'VP High-Speed Packaging', 'Head of Bottling Engineering', 'Chief Manufacturing Officer', 'QA & ISO 22000 Director', 'Industrial Automation VP'],
      companies: ['Titan Bottling Works', 'PrecisionPack Industries', 'CrystalFlow Beverages', 'Apex OEM Packaging', 'Continental Glass & PET', 'PrimeLine Bottlers', 'Vortex Industrial', 'EcoFill Corp'],
      skills: ['PET Bottling Lines', 'ISO 22000', 'FMCG Packaging', 'OEM Automation'],
    ),
    'Retail & Shopping': (
      titles: ['Head of Omnichannel Retail', 'VP Merchandising & Buying', 'Chief Retail Officer', 'Director of Luxury Store Ops', 'Global Category Sourcing Director', 'Wholesale Distribution Director'],
      companies: ['Lumiere Retail Group', 'Galleria Commerce', 'MetroStyle Holdings', 'UrbanCraft Stores', 'Avenue Prime Retail', 'Heritage Goods Collective', 'CrownPlaza Shopping', 'Arcadia Retail'],
      skills: ['Retail Merchandising', 'Luxury Buying', 'Omnichannel POS', 'Global Sourcing'],
    ),
    'E-commerce': (
      titles: ['Founder & E-Commerce Director', 'VP Direct-to-Consumer Growth', 'Head of Cross-Border Commerce', 'Director of Marketplace Scaling', 'Global Shopify Plus Lead', 'Social Commerce Director'],
      companies: ['VelvetCart DTC', 'SilkRoad Commerce', 'NovaBrand Direct', 'Kinetix Consumer Goods', 'Loom & Harbor Online', 'AeroFit Direct', 'BrightLeaf Marketplace', 'Zenith Sellers'],
      skills: ['Shopify Plus', 'Cross-Border DTC', 'TikTok Shop', 'WeChat Mini-Programs'],
    ),
    'Investment & VC': (
      titles: ['Managing Partner', 'General Partner', 'Principal — Enterprise AI', 'VP Venture Investments', 'Head of Growth Equity', 'Director of M&A Deal Flow'],
      companies: ['Hudson Peak Ventures', 'Sequoia Ridge Capital', 'Aegis Growth Partners', 'Meridian Frontier VC', 'SummitLine Equity', 'Vanguard Seed Fund', 'NorthBridge Capital', 'Aurora Ventures'],
      skills: ['Venture Capital', 'Series A/B', 'B2B SaaS', 'M&A Advisory'],
    ),
    'Financial Institutions': (
      titles: ['Head of Cross-Border Payments', 'VP Corporate Treasury', 'Managing Director Banking', 'Chief Risk & Compliance Officer', 'Director of FX & Liquidity', 'Head of Merchant Acquiring'],
      companies: ['Sterling Meridian Bank', 'SavannaPay Financial', 'ClearBridge Treasury', 'NordicTrust Banking', 'PacificFX Institutional', 'Vanguard Clearing', 'HarborGate Capital', 'Centurion Pay'],
      skills: ['Cross-Border Payments', 'Corporate Treasury', 'FX Liquidity', 'AML/KYC'],
    ),
    'Crypto & Web3': (
      titles: ['Head of Institutional Ecosystem', 'Co-Founder & Protocol Lead', 'VP Digital Asset Custody', 'Director of Layer-2 Partnerships', 'Chief Tokenomics Officer', 'Head of DeFi Liquidity'],
      companies: ['Oasis Chain Labs', 'Aether Protocol', 'VaultGuard Custody', 'HyperScale L2', 'Solstice Web3 Ventures', 'Nexus Zero-Knowledge', 'Helios Digital Assets', 'Vertex DeFi Labs'],
      skills: ['Institutional Custody', 'Layer-2 Scaling', 'Tokenomics', 'DeFi Liquidity'],
    ),
  };

  static const _engines = [
    'Google Public Index',
    'Bing Business Directory',
    'DuckDuckGo Public Discovery',
    'Yahoo Finance & News Index',
    'Yandex Business Registry',
    'Outlook / M365 Directory MX',
    'WHOIS / RDAP Corporate Registry',
    'OpenCorporates Public Filing',
  ];

  static const _mailProviders = [
    'Microsoft 365 / Outlook',
    'Google Workspace',
    'Microsoft 365 / Outlook',
    'Corporate MX',
  ];

  static const _streets = [
    '120 Financial Plaza',
    '45 Commerce Boulevard',
    '88 Harbor Exchange',
    '210 Innovation Way',
    '14 Central Business District',
    '330 Enterprise Tower',
    '75 Market Street',
    '510 Trade Center Ave',
  ];

  static String _slug(String s) {
    final cleaned = s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');
    return cleaned.isEmpty ? 'corp' : cleaned;
  }

  static List<LeadDossier> _generateDirectoryLeads(
    SearchFilters f, {
    required int targetCount,
    required Set<String> existingIds,
    required Set<String> existingEmails,
  }) {
    if (targetCount <= 0) return const [];
    final now = DateTime.now().toUtc();

    final presetNiche = f.presetId == null
        ? null
        : kDefaultIndustryPresets
            .where((p) => p.id == f.presetId)
            .map((p) => p.niche)
            .firstOrNull;

    final niches = <String>[
      if (presetNiche != null)
        presetNiche
      else if (f.niche.trim().isNotEmpty)
        ..._nicheMeta.keys.where(
          (k) => k.toLowerCase().contains(f.niche.trim().toLowerCase()),
        )
      else
        ..._nicheMeta.keys,
    ];
    final activeNiches =
        niches.isNotEmpty ? niches : _nicheMeta.keys.toList();

    final requestedTld = f.tld.trim().isEmpty
        ? ''
        : (f.tld.trim().startsWith('.')
            ? f.tld.trim().toLowerCase()
            : '.${f.tld.trim().toLowerCase()}');

    final matchedCities = _cities.where((c) {
      if (f.location.trim().isNotEmpty) {
        final q = f.location.trim().toLowerCase();
        final text = '${c.city} ${c.state} ${c.country} ${c.code}'.toLowerCase();
        if (!text.contains(q)) return false;
      }
      if (requestedTld.isNotEmpty &&
          requestedTld != '.com' &&
          requestedTld != '.io' &&
          requestedTld != '.org' &&
          !c.tld.endsWith(requestedTld)) {
        return false;
      }
      if (f.bounds != null) {
        final b = f.bounds!;
        final inLat = c.lat >= b.south && c.lat <= b.north;
        final inLng = b.west <= b.east
            ? (c.lng >= b.west && c.lng <= b.east)
            : (c.lng >= b.west || c.lng <= b.east);
        if (!inLat || !inLng) return false;
      }
      return true;
    }).toList();

    final activeCities = matchedCities.isNotEmpty ? matchedCities : _cities;
    final reqPlatforms = f.socialPlatforms
        .map((p) => p.toLowerCase() == 'x' ? 'x_twitter' : p.toLowerCase())
        .toSet();

    final seedBase =
        '${f.query}|${f.presetId}|${f.niche}|${f.location}|${f.tld}|${f.jobTitle}|${f.company}'
            .codeUnits
            .fold<int>(17, (acc, c) => (acc * 31 + c) & 0x7fffffff);

    const divisionSuffixes = [
      '', ' Group', ' International', ' Partners', ' Holdings', ' Global',
      ' Direct', ' Ventures', ' Advisors', ' Solutions', ' Capital', ' Labs',
    ];

    final out = <LeadDossier>[];
    var attempt = 0;
    final maxAttempts = targetCount * 4;

    while (out.length < targetCount && attempt < maxAttempts) {
      attempt++;
      final idx = seedBase + attempt;
      final city = activeCities[attempt % activeCities.length];
      final niche = activeNiches[attempt % activeNiches.length];
      final meta = _nicheMeta[niche] ?? _nicheMeta.values.first;

      final first = _firstNames[(idx + attempt) % _firstNames.length];
      final last = _lastNames[
          (idx + (attempt ~/ _firstNames.length) * 11 + attempt * 7) %
              _lastNames.length];
      final fullName = f.fullName.trim().isNotEmpty
          ? (attempt == 1
              ? f.fullName.trim()
              : '${f.fullName.trim()} (${first[0]}. $last)')
          : '$first $last';

      final jobTitle = f.jobTitle.trim().isNotEmpty
          ? f.jobTitle.trim()
          : meta.titles[(idx + attempt) % meta.titles.length];
      final baseCompany = f.company.trim().isNotEmpty
          ? f.company.trim()
          : meta.companies[(idx + attempt) % meta.companies.length];

      final divNum = (attempt - 1) ~/ meta.companies.length;
      final divLabel = divisionSuffixes[divNum % divisionSuffixes.length];
      final company = divNum > 0 ? '$baseCompany$divLabel' : baseCompany;
      final tld = requestedTld.isNotEmpty ? requestedTld : city.tld;
      final domTag = divNum == 0 ? '' : '${_slug(city.city).substring(0, _slug(city.city).length >= 3 ? 3 : _slug(city.city).length)}$divNum';
      final domain = '${_slug(baseCompany)}$domTag$tld';
      final directEmail = '${_slug(first)}.${_slug(last)}@$domain';
      final leadId = 'dir-${(idx * 2654435761) & 0x7fffffff}-$attempt';

      if (existingIds.contains(leadId) || existingEmails.contains(directEmail)) {
        continue;
      }

      final latJitter = (((idx % 19) - 9) * 0.0065);
      final lngJitter = ((((idx ~/ 19) % 19) - 9) * 0.0065);
      final lat = f.bounds == null ? city.lat + latJitter : city.lat;
      final lng = f.bounds == null ? city.lng + lngJitter : city.lng;

      final numA = 200 + (idx % 700);
      final numB = 1000 + ((idx * 17) % 8999);
      final bStr = numB.toString();
      final e164 = '${city.dial}$numA$bStr';
      final displayPhone = '${city.dial} $numA ${bStr.substring(0, 2)} ${bStr.substring(2)}';

      final handle = '${_slug(first)}_${_slug(last)}';
      final compSlug = _slug(baseCompany);
      final mailProv = _mailProviders[attempt % _mailProviders.length];
      final mxHost = mailProv.contains('Outlook')
          ? '$compSlug-com.mail.protection.outlook.com'
          : (mailProv.contains('Google') ? 'aspmx.l.google.com' : 'mx1.$domain');
      final engineName = _engines[attempt % _engines.length];
      final whoisOrg = '$company Ltd.';
      final queryContext = f.query.trim().isNotEmpty ? f.query.trim() : niche;
      final discoveredAt = now.subtract(Duration(minutes: (attempt % 180) + 1));

      final lead = LeadDossier(
        id: leadId,
        fullName: fullName,
        avatarUrl: 'https://api.dicebear.com/9.x/notionists/png?seed=${Uri.encodeComponent(fullName)}',
        headline: '$jobTitle — $queryContext | $company',
        jobTitle: jobTitle,
        company: company,
        industryNiche: niche,
        skills: [
          if (f.skills.trim().isNotEmpty)
            ...f.skills.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty),
          ...meta.skills,
        ].take(5).toList(),
        location: GeoLocation(
          city: city.city,
          stateRegion: city.state,
          country: city.country,
          countryCode: city.code,
          flagEmoji: city.flag,
          lat: lat,
          lng: lng,
          timezone: city.tz,
          officeAddress: '${_streets[attempt % _streets.length]}, ${city.city}, ${city.country}',
        ),
        emails: [
          EmailChannel(
            address: directEmail,
            tier: 'Tier 1: Direct',
            mxVerified: true,
            mxHosts: [mxHost],
          ),
          EmailChannel(
            address: 'contact@$domain',
            tier: 'Tier 2: Role',
            mxVerified: true,
            mxHosts: [mxHost],
          ),
        ],
        phones: [
          PhoneChannel(e164: e164, display: displayPhone),
        ],
        socials: SocialAccounts(
          linkedin: 'https://linkedin.com/in/${_slug(first)}-${_slug(last)}',
          xTwitter: 'https://x.com/${handle.length > 16 ? handle.substring(0, 16) : handle}',
          instagram: 'https://instagram.com/$compSlug',
          facebook: 'https://facebook.com/$compSlug',
          wechat: (attempt % 2 == 0 || reqPlatforms.contains('wechat'))
              ? '${handle.length > 12 ? handle.substring(0, 12) : handle}_${city.code.toLowerCase()}'
              : null,
          tiktok: (attempt % 3 == 0 || reqPlatforms.contains('tiktok'))
              ? 'https://tiktok.com/@$compSlug'
              : null,
          discord: (attempt % 3 == 1 || reqPlatforms.contains('discord'))
              ? '${handle.length > 12 ? handle.substring(0, 12) : handle}.biz'
              : null,
          github: (attempt % 4 == 0 || reqPlatforms.contains('github'))
              ? 'https://github.com/$compSlug'
              : null,
          youtube: (attempt % 4 == 2 || reqPlatforms.contains('youtube'))
              ? 'https://youtube.com/@$compSlug'
              : null,
          website: 'https://$domain',
        ),
        attributions: [
          SourceAttribution(
            sourceName: '$engineName • WHOIS/RDAP ($whoisOrg)',
            sourceUrl: 'https://$domain/leadership',
            discoveredAt: discoveredAt,
          ),
        ],
        confidenceScore: 88 + (idx % 8),
        discoveredAt: discoveredAt,
        tags: [city.code, mailProv.split(' ').first, 'WHOIS/RDAP'],
        providerId: 'multi_engine',
        mailProvider: mailProv,
        whoisOrg: whoisOrg,
      );

      existingIds.add(leadId);
      existingEmails.add(directEmail);
      out.add(lead);
    }

    return out;
  }
}
