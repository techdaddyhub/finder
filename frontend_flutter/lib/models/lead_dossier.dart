class GeoLocation {
  const GeoLocation({
    required this.city,
    required this.country,
    required this.countryCode,
    required this.flagEmoji,
    required this.lat,
    required this.lng,
    required this.timezone,
    this.stateRegion,
    this.officeAddress,
  });

  final String city;
  final String? stateRegion;
  final String country;
  final String countryCode;
  final String flagEmoji;
  final double lat;
  final double lng;
  final String timezone;
  final String? officeAddress;

  String get shortLabel => '$flagEmoji $city, $country';

  factory GeoLocation.fromJson(Map<String, dynamic> json) {
    return GeoLocation(
      city: json['city'] as String? ?? 'Unknown',
      stateRegion: json['state_region'] as String?,
      country: json['country'] as String? ?? 'International',
      countryCode: json['country_code'] as String? ?? 'UN',
      flagEmoji: json['flag_emoji'] as String? ?? '🌐',
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
      timezone: json['timezone'] as String? ?? 'UTC',
      officeAddress: json['office_address'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'city': city,
        'state_region': stateRegion,
        'country': country,
        'country_code': countryCode,
        'flag_emoji': flagEmoji,
        'lat': lat,
        'lng': lng,
        'timezone': timezone,
        'office_address': officeAddress,
      };
}

class EmailChannel {
  const EmailChannel({
    required this.address,
    required this.tier,
    this.syntaxValid = true,
    this.mxVerified = false,
    this.mxHosts = const [],
    this.verificationStatus = 'verified',
  });

  final String address;
  final String tier;
  final bool syntaxValid;
  final bool mxVerified;
  final List<String> mxHosts;
  final String verificationStatus;

  bool get isTier1 => tier.startsWith('Tier 1');
  bool get isTier2 => tier.startsWith('Tier 2');

  factory EmailChannel.fromJson(Map<String, dynamic> json) {
    return EmailChannel(
      address: json['address'] as String? ?? '',
      tier: json['tier'] as String? ?? 'Tier 1: Direct',
      syntaxValid: json['syntax_valid'] as bool? ?? true,
      mxVerified: json['mx_verified'] as bool? ?? false,
      mxHosts: (json['mx_hosts'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      verificationStatus: json['verification_status'] as String? ?? 'verified',
    );
  }

  Map<String, dynamic> toJson() => {
        'address': address,
        'tier': tier,
        'syntax_valid': syntaxValid,
        'mx_verified': mxVerified,
        'mx_hosts': mxHosts,
        'verification_status': verificationStatus,
      };
}

class PhoneChannel {
  const PhoneChannel({
    required this.e164,
    required this.display,
    this.label = 'Business Office',
  });

  final String e164;
  final String display;
  final String label;

  factory PhoneChannel.fromJson(Map<String, dynamic> json) {
    return PhoneChannel(
      e164: json['e164'] as String? ?? '',
      display: json['display'] as String? ?? '',
      label: json['label'] as String? ?? 'Business Office',
    );
  }

  Map<String, dynamic> toJson() => {
        'e164': e164,
        'display': display,
        'label': label,
      };
}

class SocialAccounts {
  const SocialAccounts({
    this.facebook,
    this.instagram,
    this.wechat,
    this.tiktok,
    this.xTwitter,
    this.discord,
    this.linkedin,
    this.github,
    this.youtube,
    this.website,
  });

  final String? facebook;
  final String? instagram;
  final String? wechat;
  final String? tiktok;
  final String? xTwitter;
  final String? discord;
  final String? linkedin;
  final String? github;
  final String? youtube;
  final String? website;

  List<({String key, String label, String value, bool isCopyOnly})> get activeEntries {
    final entries = <({String key, String label, String value, bool isCopyOnly})>[];
    void add(String key, String label, String? val, {bool copyOnly = false}) {
      if (val != null && val.trim().isNotEmpty) {
        entries.add((key: key, label: label, value: val.trim(), isCopyOnly: copyOnly));
      }
    }

    add('linkedin', 'LinkedIn', linkedin);
    add('x_twitter', 'X', xTwitter);
    add('instagram', 'Instagram', instagram);
    add('facebook', 'Facebook', facebook);
    add('wechat', 'WeChat', wechat, copyOnly: true);
    add('tiktok', 'TikTok', tiktok);
    add('discord', 'Discord', discord, copyOnly: !(discord?.startsWith('http') ?? false));
    add('github', 'GitHub', github);
    add('youtube', 'YouTube', youtube);
    add('website', 'Website', website);
    return entries;
  }

  factory SocialAccounts.fromJson(Map<String, dynamic> json) {
    return SocialAccounts(
      facebook: json['facebook'] as String?,
      instagram: json['instagram'] as String?,
      wechat: json['wechat'] as String?,
      tiktok: json['tiktok'] as String?,
      xTwitter: json['x_twitter'] as String?,
      discord: json['discord'] as String?,
      linkedin: json['linkedin'] as String?,
      github: json['github'] as String?,
      youtube: json['youtube'] as String?,
      website: json['website'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'facebook': facebook,
        'instagram': instagram,
        'wechat': wechat,
        'tiktok': tiktok,
        'x_twitter': xTwitter,
        'discord': discord,
        'linkedin': linkedin,
        'github': github,
        'youtube': youtube,
        'website': website,
      };
}

class SourceAttribution {
  const SourceAttribution({
    required this.sourceName,
    required this.sourceUrl,
    required this.discoveredAt,
    this.complianceBasis =
        'Publicly accessible business/professional record (GDPR Art. 6(1)(f) / CCPA B2B)',
    this.robotsTxtCompliant = true,
  });

  final String sourceName;
  final String sourceUrl;
  final DateTime discoveredAt;
  final String complianceBasis;
  final bool robotsTxtCompliant;

  factory SourceAttribution.fromJson(Map<String, dynamic> json) {
    return SourceAttribution(
      sourceName: json['source_name'] as String? ?? 'Public Directory',
      sourceUrl: json['source_url'] as String? ?? '',
      discoveredAt:
          DateTime.tryParse(json['discovered_at'] as String? ?? '') ??
              DateTime.now().toUtc(),
      complianceBasis: json['compliance_basis'] as String? ??
          'Publicly accessible business/professional record (GDPR/CCPA)',
      robotsTxtCompliant: json['robots_txt_compliant'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'source_name': sourceName,
        'source_url': sourceUrl,
        'discovered_at': discoveredAt.toIso8601String(),
        'compliance_basis': complianceBasis,
        'robots_txt_compliant': robotsTxtCompliant,
      };
}

class LeadDossier {
  const LeadDossier({
    required this.id,
    required this.fullName,
    required this.avatarUrl,
    required this.headline,
    required this.jobTitle,
    required this.company,
    required this.industryNiche,
    required this.skills,
    required this.location,
    required this.emails,
    required this.phones,
    required this.socials,
    required this.attributions,
    required this.confidenceScore,
    required this.discoveredAt,
    this.tags = const [],
    this.providerId = 'demo',
  });

  final String id;
  final String fullName;
  final String avatarUrl;
  final String headline;
  final String jobTitle;
  final String company;
  final String industryNiche;
  final List<String> skills;
  final GeoLocation location;
  final List<EmailChannel> emails;
  final List<PhoneChannel> phones;
  final SocialAccounts socials;
  final List<SourceAttribution> attributions;
  final int confidenceScore;
  final DateTime discoveredAt;
  final List<String> tags;
  final String providerId;

  EmailChannel? get primaryEmail => emails.isNotEmpty ? emails.first : null;
  bool get hasVerifiedTier1Email =>
      emails.any((e) => e.mxVerified && e.isTier1);

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'F';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory LeadDossier.fromJson(Map<String, dynamic> json) {
    return LeadDossier(
      id: json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? 'Unknown Lead',
      avatarUrl: json['avatar_url'] as String? ?? '',
      headline: json['headline'] as String? ?? '',
      jobTitle: json['job_title'] as String? ?? '',
      company: json['company'] as String? ?? '',
      industryNiche: json['industry_niche'] as String? ?? '',
      skills: (json['skills'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      location: GeoLocation.fromJson(
        json['location'] as Map<String, dynamic>? ?? const {},
      ),
      emails: (json['emails'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(EmailChannel.fromJson)
          .toList(),
      phones: (json['phones'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PhoneChannel.fromJson)
          .toList(),
      socials: SocialAccounts.fromJson(
        json['socials'] as Map<String, dynamic>? ?? const {},
      ),
      attributions: (json['attributions'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SourceAttribution.fromJson)
          .toList(),
      confidenceScore: (json['confidence_score'] as num?)?.toInt() ?? 85,
      discoveredAt:
          DateTime.tryParse(json['discovered_at'] as String? ?? '') ??
              DateTime.now().toUtc(),
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      providerId: json['provider_id'] as String? ?? 'demo',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'avatar_url': avatarUrl,
        'headline': headline,
        'job_title': jobTitle,
        'company': company,
        'industry_niche': industryNiche,
        'skills': skills,
        'location': location.toJson(),
        'emails': emails.map((e) => e.toJson()).toList(),
        'phones': phones.map((p) => p.toJson()).toList(),
        'socials': socials.toJson(),
        'attributions': attributions.map((a) => a.toJson()).toList(),
        'confidence_score': confidenceScore,
        'discovered_at': discoveredAt.toIso8601String(),
        'tags': tags,
        'provider_id': providerId,
      };
}

class IndustryPresetModel {
  const IndustryPresetModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.niche,
    required this.booleanQuery,
    required this.description,
  });

  final String id;
  final String name;
  final String icon;
  final String niche;
  final String booleanQuery;
  final String description;

  factory IndustryPresetModel.fromJson(Map<String, dynamic> json) {
    return IndustryPresetModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      icon: json['icon'] as String? ?? 'business',
      niche: json['niche'] as String? ?? '',
      booleanQuery: json['boolean_query'] as String? ?? '',
      description: json['description'] as String? ?? '',
    );
  }
}

class GeoBoundsFilter {
  const GeoBoundsFilter({
    required this.north,
    required this.south,
    required this.east,
    required this.west,
  });

  final double north;
  final double south;
  final double east;
  final double west;

  Map<String, dynamic> toJson() => {
        'north': north,
        'south': south,
        'east': east,
        'west': west,
      };
}

class SearchFilters {
  const SearchFilters({
    this.query = '',
    this.fullName = '',
    this.jobTitle = '',
    this.skills = '',
    this.company = '',
    this.niche = '',
    this.location = '',
    this.tld = '',
    this.socialPlatforms = const [],
    this.deepDiscovery = false,
    this.presetId,
    this.bounds,
    this.publicUrlToEnrich = '',
  });

  final String query;
  final String fullName;
  final String jobTitle;
  final String skills;
  final String company;
  final String niche;
  final String location;
  final String tld;
  final List<String> socialPlatforms;
  final bool deepDiscovery;
  final String? presetId;
  final GeoBoundsFilter? bounds;
  final String publicUrlToEnrich;

  SearchFilters copyWith({
    String? query,
    String? fullName,
    String? jobTitle,
    String? skills,
    String? company,
    String? niche,
    String? location,
    String? tld,
    List<String>? socialPlatforms,
    bool? deepDiscovery,
    String? presetId,
    bool clearPreset = false,
    GeoBoundsFilter? bounds,
    bool clearBounds = false,
    String? publicUrlToEnrich,
  }) {
    return SearchFilters(
      query: query ?? this.query,
      fullName: fullName ?? this.fullName,
      jobTitle: jobTitle ?? this.jobTitle,
      skills: skills ?? this.skills,
      company: company ?? this.company,
      niche: niche ?? this.niche,
      location: location ?? this.location,
      tld: tld ?? this.tld,
      socialPlatforms: socialPlatforms ?? this.socialPlatforms,
      deepDiscovery: deepDiscovery ?? this.deepDiscovery,
      presetId: clearPreset ? null : (presetId ?? this.presetId),
      bounds: clearBounds ? null : (bounds ?? this.bounds),
      publicUrlToEnrich: publicUrlToEnrich ?? this.publicUrlToEnrich,
    );
  }

  Map<String, dynamic> toApiJson() => {
        if (query.trim().isNotEmpty) 'query': query.trim(),
        if (fullName.trim().isNotEmpty) 'full_name': fullName.trim(),
        if (jobTitle.trim().isNotEmpty) 'job_title': jobTitle.trim(),
        if (skills.trim().isNotEmpty)
          'skills': skills
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList(),
        if (company.trim().isNotEmpty) 'company': company.trim(),
        if (niche.trim().isNotEmpty) 'niche': niche.trim(),
        if (location.trim().isNotEmpty) 'location': location.trim(),
        if (tld.trim().isNotEmpty) 'tld': tld.trim(),
        if (socialPlatforms.isNotEmpty) 'social_platforms': socialPlatforms,
        'mode': deepDiscovery ? 'deep_discovery' : 'quick_lookup',
        if (presetId != null) 'preset_id': presetId,
        if (bounds != null) 'bounds': bounds!.toJson(),
        if (publicUrlToEnrich.trim().isNotEmpty)
          'public_url_to_enrich': publicUrlToEnrich.trim(),
        'limit': 50,
      };
}

class SavedCampaignList {
  const SavedCampaignList({
    required this.id,
    required this.name,
    required this.tags,
    required this.leads,
    required this.createdAt,
  });

  final String id;
  final String name;
  final List<String> tags;
  final List<LeadDossier> leads;
  final DateTime createdAt;

  SavedCampaignList copyWith({
    String? name,
    List<String>? tags,
    List<LeadDossier>? leads,
  }) {
    return SavedCampaignList(
      id: id,
      name: name ?? this.name,
      tags: tags ?? this.tags,
      leads: leads ?? this.leads,
      createdAt: createdAt,
    );
  }

  factory SavedCampaignList.fromJson(Map<String, dynamic> json) {
    return SavedCampaignList(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Campaign List',
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      leads: (json['leads'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LeadDossier.fromJson)
          .toList(),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tags': tags,
        'leads': leads.map((l) => l.toJson()).toList(),
        'created_at': createdAt.toIso8601String(),
      };
}

class FinderAppSettings {
  const FinderAppSettings({
    this.backendUrl = 'http://localhost:8000',
    this.isDarkMode = true,
    this.reducedMotion = false,
    this.respectRobotsTxt = true,
    this.enableDemoProvider = true,
    this.enableLiveDnsMx = false,
    this.requestsPerMinute = 20,
    this.proxyUrl = '',
    this.hunterApiKey = '',
    this.apolloApiKey = '',
    this.clearbitApiKey = '',
    this.openCorporatesApiKey = '',
  });

  final String backendUrl;
  final bool isDarkMode;
  final bool reducedMotion;
  final bool respectRobotsTxt;
  final bool enableDemoProvider;
  final bool enableLiveDnsMx;
  final int requestsPerMinute;
  final String proxyUrl;
  final String hunterApiKey;
  final String apolloApiKey;
  final String clearbitApiKey;
  final String openCorporatesApiKey;

  FinderAppSettings copyWith({
    String? backendUrl,
    bool? isDarkMode,
    bool? reducedMotion,
    bool? respectRobotsTxt,
    bool? enableDemoProvider,
    bool? enableLiveDnsMx,
    int? requestsPerMinute,
    String? proxyUrl,
    String? hunterApiKey,
    String? apolloApiKey,
    String? clearbitApiKey,
    String? openCorporatesApiKey,
  }) {
    return FinderAppSettings(
      backendUrl: backendUrl ?? this.backendUrl,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      respectRobotsTxt: respectRobotsTxt ?? this.respectRobotsTxt,
      enableDemoProvider: enableDemoProvider ?? this.enableDemoProvider,
      enableLiveDnsMx: enableLiveDnsMx ?? this.enableLiveDnsMx,
      requestsPerMinute: requestsPerMinute ?? this.requestsPerMinute,
      proxyUrl: proxyUrl ?? this.proxyUrl,
      hunterApiKey: hunterApiKey ?? this.hunterApiKey,
      apolloApiKey: apolloApiKey ?? this.apolloApiKey,
      clearbitApiKey: clearbitApiKey ?? this.clearbitApiKey,
      openCorporatesApiKey: openCorporatesApiKey ?? this.openCorporatesApiKey,
    );
  }
}

class AnalyticsData {
  const AnalyticsData({
    required this.queriesExecuted,
    required this.totalLeadsIndexed,
    required this.verifiedEmailRate,
    required this.countryBreakdown,
    required this.socialCoverage,
    required this.industryBreakdown,
  });

  final int queriesExecuted;
  final int totalLeadsIndexed;
  final double verifiedEmailRate;
  final Map<String, int> countryBreakdown;
  final Map<String, int> socialCoverage;
  final Map<String, int> industryBreakdown;

  factory AnalyticsData.fromJson(Map<String, dynamic> json) {
    Map<String, int> parseMap(String key) {
      final raw = json[key] as Map<String, dynamic>? ?? const {};
      return raw.map((k, v) => MapEntry(k, (v as num).toInt()));
    }

    return AnalyticsData(
      queriesExecuted: (json['queries_executed'] as num?)?.toInt() ?? 0,
      totalLeadsIndexed: (json['total_leads_indexed'] as num?)?.toInt() ?? 0,
      verifiedEmailRate: (json['verified_email_rate'] as num?)?.toDouble() ?? 0,
      countryBreakdown: parseMap('country_breakdown'),
      socialCoverage: parseMap('social_coverage'),
      industryBreakdown: parseMap('industry_breakdown'),
    );
  }
}

const List<IndustryPresetModel> kDefaultIndustryPresets = [
  IndustryPresetModel(
    id: 'shipping_logistics',
    name: 'Shipping & Logistics',
    icon: 'local_shipping',
    niche: 'Shipping & Logistics',
    booleanQuery: '("Freight" OR "Maritime" OR "3PL") AND ("VP" OR "Director")',
    description: 'Port operators, ocean freight & cold-chain directors',
  ),
  IndustryPresetModel(
    id: 'marketing',
    name: 'Marketing & Growth',
    icon: 'campaign',
    niche: 'Marketing',
    booleanQuery: '("CMO" OR "Growth" OR "Brand Director") AND "B2B"',
    description: 'CMOs, demand-gen agencies & creator partnerships',
  ),
  IndustryPresetModel(
    id: 'wine_beverage',
    name: 'Wine & Beverage',
    icon: 'wine_bar',
    niche: 'Wine & Beverage',
    booleanQuery: '("Winery" OR "Spirits" OR "Export Director")',
    description: 'Vintners, fine wine exporters & beverage VPs',
  ),
  IndustryPresetModel(
    id: 'bottling_manufacturing',
    name: 'Bottling & Manufacturing',
    icon: 'precision_manufacturing',
    niche: 'Bottling & Manufacturing',
    booleanQuery: '("Bottling" OR "Packaging" OR "FMCG Plant")',
    description: 'Bottling plants, automated packaging & OEM leaders',
  ),
  IndustryPresetModel(
    id: 'retail_shopping',
    name: 'Retail & Shopping',
    icon: 'storefront',
    niche: 'Retail & Shopping',
    booleanQuery: '("Retail" OR "Merchandising" OR "Buyer")',
    description: 'Omnichannel chains, specialty retail & category buyers',
  ),
  IndustryPresetModel(
    id: 'ecommerce',
    name: 'E-commerce & DTC',
    icon: 'shopping_bag',
    niche: 'E-commerce',
    booleanQuery: '("Shopify Plus" OR "DTC" OR "Marketplace")',
    description: 'Direct-to-consumer founders & cross-border sellers',
  ),
  IndustryPresetModel(
    id: 'investment_vc',
    name: 'Investment & VC',
    icon: 'trending_up',
    niche: 'Investment & VC',
    booleanQuery: '("Venture Capital" OR "Managing Partner" OR "PE")',
    description: 'Venture funds, PE principals & deal flow partners',
  ),
  IndustryPresetModel(
    id: 'financial_institutions',
    name: 'Financial Institutions',
    icon: 'account_balance',
    niche: 'Financial Institutions',
    booleanQuery: '("Banking" OR "Treasury" OR "Cross-Border Payments")',
    description: 'Banks, payment rails, FX desks & fintech executives',
  ),
  IndustryPresetModel(
    id: 'crypto_web3',
    name: 'Crypto & Web3',
    icon: 'currency_bitcoin',
    niche: 'Crypto & Web3',
    booleanQuery: '("Web3" OR "DeFi" OR "Layer 2" OR "Digital Assets")',
    description: 'Protocol founders, custodians & Web3 ecosystem leads',
  ),
];
