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

  /// Streams leads live over FastAPI WebSocket `/ws/search`, falling back
  /// seamlessly to REST or the embedded multi-continent demo catalog if offline.
  Stream<LeadDossier> streamSearch(SearchFilters filters) async* {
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

        await for (final raw in channel.stream.timeout(const Duration(seconds: 6))) {
          final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
          final event = decoded['event'] as String?;
          if (event == 'lead' && decoded['lead'] is Map<String, dynamic>) {
            yield LeadDossier.fromJson(decoded['lead'] as Map<String, dynamic>);
          } else if (event == 'completed' || event == 'error') {
            break;
          }
        }
        await channel.sink.close();
        return;
      } catch (_) {
        // Fallback to REST, then local multi-continent demo dataset
      }

      try {
        final resp = await http
            .post(
              Uri.parse('$baseUrl/api/v1/search'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(filters.toApiJson()),
            )
            .timeout(const Duration(seconds: 3));
        if (resp.statusCode == 200) {
          final body = jsonDecode(resp.body) as Map<String, dynamic>;
          final leads = (body['leads'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(LeadDossier.fromJson);
          for (final lead in leads) {
            await Future<void>.delayed(const Duration(milliseconds: 45));
            yield lead;
          }
          return;
        }
      } catch (_) {
        // Offline / local fallback below
      }
    }

    final local = _filterLocalDemoLeads(filters);
    for (final lead in local) {
      await Future<void>.delayed(const Duration(milliseconds: 45));
      yield lead;
    }
  }

  Future<void> syncSettings(FinderAppSettings settings) async {
    baseUrl = settings.backendUrl;
    try {
      await http
          .patch(
            Uri.parse('$baseUrl/api/v1/settings'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'enable_demo_provider': settings.enableDemoProvider,
              'enable_live_dns_mx': settings.enableLiveDnsMx,
              'respect_robots_txt': settings.respectRobotsTxt,
              'requests_per_minute_per_domain': settings.requestsPerMinute,
              'proxy_url': settings.proxyUrl,
              'provider_api_keys': {
                'hunter': settings.hunterApiKey,
                'apollo': settings.apolloApiKey,
                'clearbit': settings.clearbitApiKey,
                'opencorporates': settings.openCorporatesApiKey,
              },
            }),
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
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
}
