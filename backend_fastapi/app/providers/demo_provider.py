from __future__ import annotations

from datetime import datetime, timedelta, timezone

from app.config import config
from app.models.schemas import (
    LeadDossier,
    PhoneChannel,
    SearchRequest,
    SocialAccounts,
    SourceAttribution,
)
from app.providers.base import INDUSTRY_PRESETS, SearchProvider
from app.services.geocoder import is_within_bounds, matches_location_or_tld, normalize_location
from app.services.mx_validator import verify_email


def _raw_demo_records() -> list[dict[str, object]]:
    return [
        {
            "id": "lead-rotterdam-01",
            "full_name": "Hendrik van der Berg",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Hendrik",
            "headline": "VP Global Maritime Freight & Port Cold-Chain | EuroPort Logistics",
            "job_title": "VP Global Maritime Freight",
            "company": "EuroPort Logistics B.V.",
            "industry_niche": "Shipping & Logistics",
            "skills": ["Ocean Freight", "Cold-Chain", "3PL", "Port Telemetry", "Customs Automation"],
            "city": "Rotterdam",
            "office": "Wilhelminakade 179, 3072 AP Rotterdam, Netherlands",
            "emails": ["h.vanderberg@europortlogistics.nl", "freight@europortlogistics.nl"],
            "phones": [("+31108084210", "+31 10 808 4210")],
            "socials": {
                "linkedin": "https://linkedin.com/in/hendrik-vanderberg-freight",
                "x_twitter": "https://x.com/hendrik_ports",
                "facebook": "https://facebook.com/europortlogistics",
                "instagram": "https://instagram.com/europort_maritime",
                "wechat": "hendrik_europort_nl",
                "tiktok": "https://tiktok.com/@europortlogistics",
                "discord": "hendrik.freight#0",
                "website": "https://europortlogistics.nl",
            },
            "source_name": "KVK Netherlands Business Registry & Corporate Directory",
            "source_url": "https://europortlogistics.nl/leadership/hendrik-van-der-berg",
            "confidence": 96,
            "tags": ["Tier-1", "Europe", "Maritime"],
        },
        {
            "id": "lead-singapore-02",
            "full_name": "Mei-Ling Tan",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=MeiLing",
            "headline": "Director of Asia-Pacific Container Forwarding | StraitLine Cargo",
            "job_title": "Director of Container Forwarding",
            "company": "StraitLine Cargo Pte. Ltd.",
            "industry_niche": "Shipping & Logistics",
            "skills": ["APAC Trade Lanes", "Air Cargo", "Supply Chain ERP", "Incoterms"],
            "city": "Singapore",
            "office": "10 Marina Blvd, Tower 2 #39-01, Singapore 018983",
            "emails": ["meiling.tan@straitlinecargo.sg", "ops@straitlinecargo.sg"],
            "phones": [("+6568129044", "+65 6812 9044")],
            "socials": {
                "linkedin": "https://linkedin.com/in/meiling-tan-cargo",
                "wechat": "meiling_straitline_sg",
                "x_twitter": "https://x.com/meiling_cargo",
                "instagram": "https://instagram.com/straitlinecargo",
                "facebook": "https://facebook.com/straitlinecargo.sg",
                "youtube": "https://youtube.com/@straitlinecargo",
                "website": "https://straitlinecargo.sg",
            },
            "source_name": "ACRA Public Business Profile",
            "source_url": "https://straitlinecargo.sg/about/team",
            "confidence": 95,
            "tags": ["APAC", "Freight"],
        },
        {
            "id": "lead-bordeaux-03",
            "full_name": "Camille Laurent",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Camille",
            "headline": "Global Export Director — Grand Cru & Organic Vintages | Maison Valmont",
            "job_title": "Global Export Director",
            "company": "Maison Valmont Vignobles SAS",
            "industry_niche": "Wine & Beverage",
            "skills": ["Fine Wine Export", "Luxury Hospitality", "EU-Asia Distribution", "Sommelier Partnerships"],
            "city": "Bordeaux",
            "office": "42 Quai des Chartrons, 33000 Bordeaux, France",
            "emails": ["camille.laurent@maisonvalmont.fr", "export@maisonvalmont.fr"],
            "phones": [("+33556448219", "+33 5 56 44 82 19")],
            "socials": {
                "linkedin": "https://linkedin.com/in/camille-laurent-valmont",
                "instagram": "https://instagram.com/maisonvalmont_bordeaux",
                "facebook": "https://facebook.com/maisonvalmont",
                "wechat": "valmont_bordeaux_export",
                "tiktok": "https://tiktok.com/@maisonvalmont",
                "x_twitter": "https://x.com/valmont_wines",
                "youtube": "https://youtube.com/@maisonvalmont",
                "website": "https://maisonvalmont.fr",
            },
            "source_name": "Societe.com Public Registry & Winery Press Kit",
            "source_url": "https://maisonvalmont.fr/en/export-contact",
            "confidence": 97,
            "tags": ["Wine", "Luxury", "Export"],
        },
        {
            "id": "lead-napa-04",
            "full_name": "Daniela Morales",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Daniela",
            "headline": "VP Beverage Brand Strategy & Direct Wine Clubs | Sierra Crest Cellars",
            "job_title": "VP Beverage Strategy",
            "company": "Sierra Crest Cellars LLC",
            "industry_niche": "Wine & Beverage",
            "skills": ["DTC Wine Clubs", "Hospitality Sales", "Craft Spirits", "Sustainable Viticulture"],
            "city": "Napa",
            "office": "1140 Silverado Trail, Napa, CA 94558, USA",
            "emails": ["daniela@sierracrestcellars.com"],
            "phones": [("+17075550194", "+1 (707) 555-0194")],
            "socials": {
                "linkedin": "https://linkedin.com/in/daniela-morales-wine",
                "instagram": "https://instagram.com/sierracrestcellars",
                "facebook": "https://facebook.com/sierracrestcellars",
                "tiktok": "https://tiktok.com/@sierracrestwine",
                "x_twitter": "https://x.com/sierracrestwine",
                "website": "https://sierracrestcellars.com",
            },
            "source_name": "Napa Valley Vintners Public Directory",
            "source_url": "https://sierracrestcellars.com/trade-media",
            "confidence": 93,
            "tags": ["US", "Wine", "DTC"],
        },
        {
            "id": "lead-lagos-05",
            "full_name": "Chukwuemeka Okafor",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Chukwuemeka",
            "headline": "Plant Operations Director — High-Speed PET & Glass Bottling | Atlantic Beverages",
            "job_title": "Plant Operations Director",
            "company": "Atlantic Bottling & Beverages Plc",
            "industry_niche": "Bottling & Manufacturing",
            "skills": ["PET Bottling Lines", "ISO 22000", "FMCG Packaging", "Lean Manufacturing"],
            "city": "Lagos",
            "office": "Plot 14 Oba Akran Ave, Ikeja Industrial Estate, Lagos, Nigeria",
            "emails": ["c.okafor@atlanticbottling.com.ng", "procurement@atlanticbottling.com.ng"],
            "phones": [("+2348095551402", "+234 809 555 1402")],
            "socials": {
                "linkedin": "https://linkedin.com/in/chukwuemeka-okafor-fmcg",
                "x_twitter": "https://x.com/atlanticbottling",
                "instagram": "https://instagram.com/atlanticbottling_ng",
                "facebook": "https://facebook.com/atlanticbottlingng",
                "wechat": "emeka_atlantic_pack",
                "website": "https://atlanticbottling.com.ng",
            },
            "source_name": "CAC Nigeria Public Company Filing & Corporate Press",
            "source_url": "https://atlanticbottling.com.ng/leadership",
            "confidence": 94,
            "tags": ["West Africa", "Bottling", "FMCG"],
        },
        {
            "id": "lead-berlin-06",
            "full_name": "Lukas Weber",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Lukas",
            "headline": "Head of Automated Packaging & Bottling Machinery | KronesTech Systems",
            "job_title": "Head of Packaging Engineering",
            "company": "RheinPack Automation GmbH",
            "industry_niche": "Bottling & Manufacturing",
            "skills": ["Aseptic Filling", "PLC Robotics", "Beverage Packaging", "Energy Efficiency"],
            "city": "Berlin",
            "office": "Friedrichstraße 126, 10117 Berlin, Germany",
            "emails": ["lukas.weber@rheinpack.de"],
            "phones": [("+493025558910", "+49 30 2555 8910")],
            "socials": {
                "linkedin": "https://linkedin.com/in/lukas-weber-rheinpack",
                "github": "https://github.com/rheinpack-plc",
                "youtube": "https://youtube.com/@rheinpackautomation",
                "x_twitter": "https://x.com/rheinpack_de",
                "website": "https://rheinpack.de",
            },
            "source_name": "Handelsregister Public Impressum",
            "source_url": "https://rheinpack.de/en/impressum-team",
            "confidence": 92,
            "tags": ["Germany", "Industrial"],
        },
        {
            "id": "lead-london-07",
            "full_name": "Amara Mensah",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Amara",
            "headline": "Chief Marketing Officer — B2B Demand & Creator Campaigns | Northstar Digital",
            "job_title": "Chief Marketing Officer",
            "company": "Northstar Demand Group Ltd",
            "industry_niche": "Marketing",
            "skills": ["Demand Generation", "Paid Social", "B2B SaaS Growth", "Brand Positioning"],
            "city": "London",
            "office": "25 Cabot Square, Canary Wharf, London E14 4QZ, UK",
            "emails": ["amara.mensah@northstardemand.co.uk", "hello@northstardemand.co.uk"],
            "phones": [("+442079460812", "+44 20 7946 0812")],
            "socials": {
                "linkedin": "https://linkedin.com/in/amara-mensah-cmo",
                "x_twitter": "https://x.com/amaramensah_mkt",
                "instagram": "https://instagram.com/northstardemand",
                "tiktok": "https://tiktok.com/@northstargrowth",
                "facebook": "https://facebook.com/northstardemand",
                "discord": "https://discord.gg/northstargrowth",
                "youtube": "https://youtube.com/@northstardemand",
                "website": "https://northstardemand.co.uk",
            },
            "source_name": "Companies House UK & Agency Leadership Page",
            "source_url": "https://northstardemand.co.uk/team/amara-mensah",
            "confidence": 98,
            "tags": ["UK", "CMO", "Growth"],
        },
        {
            "id": "lead-nyc-08",
            "full_name": "Marcus Vance",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Marcus",
            "headline": "Managing Partner — Seed & Series A Enterprise AI / Commerce | Hudson Peak Ventures",
            "job_title": "Managing Partner",
            "company": "Hudson Peak Ventures",
            "industry_niche": "Investment & VC",
            "skills": ["Venture Capital", "B2B SaaS", "M&A Advisory", "LP Relations"],
            "city": "New York",
            "office": "375 Park Ave, Suite 2104, New York, NY 10152, USA",
            "emails": ["marcus@hudsonpeakvc.com", "deals@hudsonpeakvc.com"],
            "phones": [("+12125550148", "+1 (212) 555-0148")],
            "socials": {
                "linkedin": "https://linkedin.com/in/marcus-vance-vc",
                "x_twitter": "https://x.com/marcusvance_vc",
                "discord": "marcus_hpvc",
                "instagram": "https://instagram.com/hudsonpeakvc",
                "website": "https://hudsonpeakvc.com",
            },
            "source_name": "SEC Form D Public Filing & Fund Website",
            "source_url": "https://hudsonpeakvc.com/partners/marcus-vance",
            "confidence": 97,
            "tags": ["VC", "New York", "Decision-Maker"],
        },
        {
            "id": "lead-zurich-09",
            "full_name": "Dr. Sofia Rossi",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Sofia",
            "headline": "Managing Director — Cross-Border Treasury & Institutional Banking | Helvetia FinGroup",
            "job_title": "Managing Director, Treasury",
            "company": "Helvetia Commercial Financial AG",
            "industry_niche": "Financial Institutions",
            "skills": ["Treasury FX", "SWIFT ISO 20022", "Trade Finance", "Regulatory Risk"],
            "city": "Zurich",
            "office": "Bahnhofstrasse 64, 8001 Zürich, Switzerland",
            "emails": ["sofia.rossi@helvetiafin.ch"],
            "phones": [("+41445802210", "+41 44 580 22 10")],
            "socials": {
                "linkedin": "https://linkedin.com/in/dr-sofia-rossi-banking",
                "x_twitter": "https://x.com/sofiarossi_fin",
                "website": "https://helvetiafin.ch",
            },
            "source_name": "Zefix Swiss Commercial Register & Executive Bio",
            "source_url": "https://helvetiafin.ch/executive-board/sofia-rossi",
            "confidence": 96,
            "tags": ["Banking", "Switzerland", "Executive"],
        },
        {
            "id": "lead-dubai-10",
            "full_name": "Tariq Al-Mansoor",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Tariq",
            "headline": "Head of Institutional Digital Assets & Web3 Ecosystem | Oasis Chain Labs",
            "job_title": "Head of Institutional Ecosystem",
            "company": "Oasis Chain Labs FZCO",
            "industry_niche": "Crypto & Web3",
            "skills": ["Institutional Custody", "Layer-2 Scaling", "Tokenomics", "DeFi Compliance"],
            "city": "Dubai",
            "office": "Gate Village Building 8, DIFC, Dubai, UAE",
            "emails": ["tariq@oasischain.io", "ecosystem@oasischain.io"],
            "phones": [("+97145558901", "+971 4 555 8901")],
            "socials": {
                "x_twitter": "https://x.com/tariq_oasischain",
                "discord": "https://discord.gg/oasischain",
                "linkedin": "https://linkedin.com/in/tariq-almansoor-web3",
                "github": "https://github.com/oasischain-labs",
                "wechat": "tariq_oasis_difc",
                "tiktok": "https://tiktok.com/@oasischain",
                "youtube": "https://youtube.com/@oasischain",
                "website": "https://oasischain.io",
            },
            "source_name": "DIFC Public Register & Foundation Docs",
            "source_url": "https://oasischain.io/governance/team",
            "confidence": 95,
            "tags": ["Web3", "MENA", "Institutional"],
        },
        {
            "id": "lead-shanghai-11",
            "full_name": "Wei Chen",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=WeiChen",
            "headline": "Founder & Cross-Border E-Commerce Director | SilkRoad DTC Brands",
            "job_title": "Founder & E-Commerce Director",
            "company": "SilkRoad Commerce Technology Co.",
            "industry_niche": "E-commerce",
            "skills": ["Cross-Border DTC", "Shopify Plus", "WeChat Mini-Programs", "TikTok Shop"],
            "city": "Shanghai",
            "office": "1288 Nanjing West Rd, Jing'an District, Shanghai, China",
            "emails": ["wei.chen@silkroadcommerce.cn", "partnerships@silkroadcommerce.cn"],
            "phones": [("+862160908812", "+86 21 6090 8812")],
            "socials": {
                "wechat": "weichen_silkroad_sh",
                "tiktok": "https://tiktok.com/@silkroad_dtc",
                "instagram": "https://instagram.com/silkroaddtc",
                "linkedin": "https://linkedin.com/in/weichen-silkroad",
                "x_twitter": "https://x.com/weichen_dtc",
                "facebook": "https://facebook.com/silkroaddtc",
                "website": "https://silkroadcommerce.cn",
            },
            "source_name": "Public Corporate Press Release & Partner Portal",
            "source_url": "https://silkroadcommerce.cn/en/contact",
            "confidence": 94,
            "tags": ["APAC", "E-commerce", "WeChat"],
        },
        {
            "id": "lead-saopaulo-12",
            "full_name": "Beatriz Silva",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Beatriz",
            "headline": "Head of Omnichannel Retail & Luxury Buying | Galeria Paulista",
            "job_title": "Head of Omnichannel Retail",
            "company": "Grupo Galeria Paulista S.A.",
            "industry_niche": "Retail & Shopping",
            "skills": ["Retail Merchandising", "LATAM Distribution", "Luxury Buying", "POS Analytics"],
            "city": "São Paulo",
            "office": "Av. Paulista 1842, Bela Vista, São Paulo - SP, Brazil",
            "emails": ["beatriz.silva@galeriapaulista.com.br"],
            "phones": [("+551130904421", "+55 11 3090-4421")],
            "socials": {
                "linkedin": "https://linkedin.com/in/beatriz-silva-retail",
                "instagram": "https://instagram.com/galeriapaulista_br",
                "facebook": "https://facebook.com/galeriapaulista",
                "tiktok": "https://tiktok.com/@galeriapaulista",
                "website": "https://galeriapaulista.com.br",
            },
            "source_name": "CNPJ Public Corporate Registry & Investor Relations",
            "source_url": "https://galeriapaulista.com.br/ri/diretoria",
            "confidence": 91,
            "tags": ["LATAM", "Retail"],
        },
        {
            "id": "lead-sydney-13",
            "full_name": "Liam Gallagher",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=LiamG",
            "headline": "VP Direct-to-Consumer Growth & Retention | Pacifica Outdoor Goods",
            "job_title": "VP DTC Growth",
            "company": "Pacifica Outdoor Pty Ltd",
            "industry_niche": "E-commerce",
            "skills": ["Klaviyo Lifecycle", "Shopify Plus", "Performance Creative", "CRO"],
            "city": "Sydney",
            "office": "200 Barangaroo Ave, Sydney NSW 2000, Australia",
            "emails": ["liam@pacificaoutdoor.com.au"],
            "phones": [("+61280149920", "+61 2 8014 9920")],
            "socials": {
                "linkedin": "https://linkedin.com/in/liam-gallagher-dtc",
                "instagram": "https://instagram.com/pacificaoutdoor",
                "tiktok": "https://tiktok.com/@pacificaoutdoor",
                "facebook": "https://facebook.com/pacificaoutdoor",
                "youtube": "https://youtube.com/@pacificaoutdoor",
                "x_twitter": "https://x.com/pacifica_au",
                "website": "https://pacificaoutdoor.com.au",
            },
            "source_name": "ABN Lookup & Public Press Directory",
            "source_url": "https://pacificaoutdoor.com.au/pages/wholesale-media",
            "confidence": 92,
            "tags": ["ANZ", "DTC"],
        },
        {
            "id": "lead-nairobi-14",
            "full_name": "Wanjiku Kamau",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=Wanjiku",
            "headline": "Head of Cross-Border Mobile Payments & Merchant Banking | SavannaPay",
            "job_title": "Head of Cross-Border Payments",
            "company": "SavannaPay Financial Technologies Ltd",
            "industry_niche": "Financial Institutions",
            "skills": ["Mobile Money Rails", "Merchant Acquiring", "AML/KYC", "East Africa Fintech"],
            "city": "Nairobi",
            "office": "Westlands Commercial Centre, Ring Rd, Nairobi, Kenya",
            "emails": ["wanjiku.kamau@savannapay.co.ke", "partners@savannapay.co.ke"],
            "phones": [("+254709555310", "+254 709 555 310")],
            "socials": {
                "linkedin": "https://linkedin.com/in/wanjiku-kamau-fintech",
                "x_twitter": "https://x.com/wanjiku_savanna",
                "facebook": "https://facebook.com/savannapay",
                "instagram": "https://instagram.com/savannapay_ke",
                "github": "https://github.com/savannapay-dev",
                "website": "https://savannapay.co.ke",
            },
            "source_name": "Central Bank Public PSP Directory & Corporate Site",
            "source_url": "https://savannapay.co.ke/about/leadership",
            "confidence": 95,
            "tags": ["Africa", "Fintech", "Payments"],
        },
        {
            "id": "lead-sf-15",
            "full_name": "Elena Park",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=ElenaPark",
            "headline": "Co-Founder & Protocol Architect | Veridian Zero-Knowledge Labs",
            "job_title": "Co-Founder & Protocol Architect",
            "company": "Veridian ZK Labs Inc.",
            "industry_niche": "Crypto & Web3",
            "skills": ["ZK-Rollups", "Rust", "Smart Contract Security", "Developer Ecosystem"],
            "city": "San Francisco",
            "office": "548 Market St, Suite 41200, San Francisco, CA 94104, USA",
            "emails": ["elena@veridianzk.xyz"],
            "phones": [("+14155550182", "+1 (415) 555-0182")],
            "socials": {
                "x_twitter": "https://x.com/elenapark_zk",
                "github": "https://github.com/elenapark-zk",
                "discord": "https://discord.gg/veridianzk",
                "linkedin": "https://linkedin.com/in/elena-park-zk",
                "youtube": "https://youtube.com/@veridianzk",
                "website": "https://veridianzk.xyz",
            },
            "source_name": "GitHub Organization & Conference Speaker Bio",
            "source_url": "https://veridianzk.xyz/team",
            "confidence": 96,
            "tags": ["US", "Web3", "Technical Founder"],
        },
        {
            "id": "lead-tokyo-16",
            "full_name": "Kenji Takahashi",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=KenjiT",
            "headline": "Principal — DeepTech, Robotics & Supply-Chain Ventures | Sakura Frontier Capital",
            "job_title": "Principal Investor",
            "company": "Sakura Frontier Capital K.K.",
            "industry_niche": "Investment & VC",
            "skills": ["Robotics VC", "Industrial AI", "Japan-US Cross-Border", "Series A"],
            "city": "Tokyo",
            "office": "Roppongi Hills Mori Tower 24F, Minato-ku, Tokyo 106-6124, Japan",
            "emails": ["k.takahashi@sakurafrontier.jp"],
            "phones": [("+81355554820", "+81 3-5555-4820")],
            "socials": {
                "linkedin": "https://linkedin.com/in/kenji-takahashi-vc",
                "x_twitter": "https://x.com/kenji_sakuravc",
                "wechat": "kenji_sakura_tokyo",
                "website": "https://sakurafrontier.jp",
            },
            "source_name": "Japan Corporate Number Public Registry & Fund Page",
            "source_url": "https://sakurafrontier.jp/en/members/kenji-takahashi",
            "confidence": 94,
            "tags": ["Japan", "VC", "DeepTech"],
        },
        {
            "id": "lead-toronto-17",
            "full_name": "Nadia Al-Khouri",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=NadiaAK",
            "headline": "Director of Retail Partnerships & Wholesale Expansion | Maple & Co. Markets",
            "job_title": "Director of Retail Partnerships",
            "company": "Maple & Co. Retail Group",
            "industry_niche": "Retail & Shopping",
            "skills": ["Wholesale Buying", "Specialty Grocery", "Vendor Onboarding", "Category Growth"],
            "city": "Toronto",
            "office": "181 Bay Street, Suite 1800, Toronto, ON M5J 2T3, Canada",
            "emails": ["nadia@maplecoretail.ca", "buyers@maplecoretail.ca"],
            "phones": [("+14165550173", "+1 (416) 555-0173")],
            "socials": {
                "linkedin": "https://linkedin.com/in/nadia-alkhouri-retail",
                "instagram": "https://instagram.com/maplecoretail",
                "facebook": "https://facebook.com/maplecoretail",
                "tiktok": "https://tiktok.com/@maplecoretail",
                "website": "https://maplecoretail.ca",
            },
            "source_name": "Canada Corporations Public Registry & Buyer Portal",
            "source_url": "https://maplecoretail.ca/vendors",
            "confidence": 93,
            "tags": ["Canada", "Retail", "Wholesale"],
        },
        {
            "id": "lead-paris-18",
            "full_name": "Julien Moreau",
            "avatar_url": "https://api.dicebear.com/9.x/notionists/png?seed=JulienM",
            "headline": "VP Brand Partnerships & Luxury Creator Marketing | Atelier Lumière",
            "job_title": "VP Brand Partnerships",
            "company": "Atelier Lumière Conseil SAS",
            "industry_niche": "Marketing",
            "skills": ["Luxury Brand Marketing", "Influencer Campaigns", "Social Commerce", "PR"],
            "city": "Paris",
            "office": "28 Rue du Faubourg Saint-Honoré, 75008 Paris, France",
            "emails": ["julien.moreau@atelierlumiere.fr"],
            "phones": [("+33142685510", "+33 1 42 68 55 10")],
            "socials": {
                "linkedin": "https://linkedin.com/in/julien-moreau-atelier",
                "instagram": "https://instagram.com/atelierlumiere_paris",
                "tiktok": "https://tiktok.com/@atelierlumiere",
                "facebook": "https://facebook.com/atelierlumiereparis",
                "x_twitter": "https://x.com/atelier_lumiere",
                "wechat": "atelier_lumiere_fr",
                "website": "https://atelierlumiere.fr",
            },
            "source_name": "French Infogreffe Public Directory & Agency Site",
            "source_url": "https://atelierlumiere.fr/en/leadership",
            "confidence": 95,
            "tags": ["France", "Marketing", "Luxury"],
        },
    ]


class DemoSearchProvider(SearchProvider):
    """Built-in multi-continent B2B demo dataset so Feed, Animations & World Map work immediately."""

    provider_id = "demo"
    display_name = "Finder Verified Public Demo Directory"

    def is_enabled(self) -> bool:
        return config.enable_demo_provider

    async def search(self, request: SearchRequest) -> list[LeadDossier]:
        now = datetime.now(timezone.utc)
        preset_niche: str | None = None
        if request.preset_id:
            for preset in INDUSTRY_PRESETS:
                if preset.id == request.preset_id:
                    preset_niche = preset.niche
                    break

        results: list[LeadDossier] = []
        for idx, raw in enumerate(_raw_demo_records()):
            location = normalize_location(str(raw["city"]), office_address=str(raw["office"]))
            if not matches_location_or_tld(location, request.location, request.tld):
                continue
            if not is_within_bounds(location, request.bounds):
                continue

            niche = str(raw["industry_niche"])
            if preset_niche and preset_niche.lower() not in niche.lower():
                continue
            if request.niche and request.niche.strip().lower() not in niche.lower():
                continue
            if request.full_name and request.full_name.strip().lower() not in str(raw["full_name"]).lower():
                continue
            if request.job_title and request.job_title.strip().lower() not in str(raw["job_title"]).lower():
                continue
            if request.company and request.company.strip().lower() not in str(raw["company"]).lower():
                continue

            skills_list = [str(s) for s in raw["skills"]]  # type: ignore[union-attr]
            if request.skills:
                lowered_skills = " ".join(skills_list).lower()
                if not any(s.strip().lower() in lowered_skills for s in request.skills if s.strip()):
                    continue

            socials = SocialAccounts(**raw["socials"])  # type: ignore[arg-type]
            if request.social_platforms:
                social_dict = socials.model_dump()
                matched_platform = False
                for platform in request.social_platforms:
                    key = platform.strip().lower().replace("x (twitter)", "x_twitter").replace("x", "x_twitter")
                    if key == "twitter":
                        key = "x_twitter"
                    if social_dict.get(key):
                        matched_platform = True
                        break
                if not matched_platform:
                    continue

            if request.query and request.query.strip():
                tokens = [t for t in request.query.lower().split() if len(t) > 1]
                searchable = " ".join([
                    str(raw["full_name"]),
                    str(raw["headline"]),
                    str(raw["job_title"]),
                    str(raw["company"]),
                    niche,
                    " ".join(skills_list),
                    location.city,
                    location.country,
                ]).lower()
                if not any(tok in searchable for tok in tokens):
                    continue

            email_channels = [
                await verify_email(addr, assume_verified_for_demo=True)
                for addr in raw["emails"]  # type: ignore[union-attr]
            ]
            phones = [
                PhoneChannel(e164=e164, display=disp)
                for e164, disp in raw["phones"]  # type: ignore[union-attr]
            ]

            discovered_at = now - timedelta(minutes=idx * 7)
            dossier = LeadDossier(
                id=str(raw["id"]),
                full_name=str(raw["full_name"]),
                avatar_url=str(raw["avatar_url"]),
                headline=str(raw["headline"]),
                job_title=str(raw["job_title"]),
                company=str(raw["company"]),
                industry_niche=niche,
                skills=skills_list,
                location=location,
                emails=email_channels,
                phones=phones,
                socials=socials,
                attributions=[
                    SourceAttribution(
                        source_name=str(raw["source_name"]),
                        source_url=str(raw["source_url"]),
                        discovered_at=discovered_at,
                        robots_txt_compliant=True,
                    )
                ],
                confidence_score=int(raw["confidence"]),
                discovered_at=discovered_at,
                tags=[str(t) for t in raw["tags"]],  # type: ignore[union-attr]
                provider_id=self.provider_id,
            )
            results.append(dossier)

        return results[: request.limit]
