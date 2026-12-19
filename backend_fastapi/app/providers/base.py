from __future__ import annotations

from abc import ABC, abstractmethod

from app.models.schemas import IndustryPreset, LeadDossier, SearchRequest

INDUSTRY_PRESETS: list[IndustryPreset] = [
    IndustryPreset(
        id="shipping_logistics",
        name="Shipping & Logistics",
        icon="local_shipping",
        niche="Shipping & Logistics",
        boolean_query='("Freight" OR "Maritime" OR "Supply Chain" OR "3PL") AND ("Director" OR "VP" OR "Head of Logistics")',
        suggested_titles=["VP Supply Chain", "Maritime Operations Director", "Freight Forwarding Lead"],
        description="Port operators, ocean freight forwarders, cold-chain and 3PL directors.",
    ),
    IndustryPreset(
        id="marketing",
        name="Marketing & Growth",
        icon="campaign",
        niche="Marketing",
        boolean_query='("CMO" OR "Growth" OR "Brand Director" OR "Performance Marketing") AND ("Agency" OR "B2B")',
        suggested_titles=["Chief Marketing Officer", "Head of Performance Growth", "Brand Partnerships Director"],
        description="CMOs, digital agencies, demand-gen leaders, and creator partnerships.",
    ),
    IndustryPreset(
        id="wine_beverage",
        name="Wine & Beverage",
        icon="wine_bar",
        niche="Wine & Beverage",
        boolean_query='("Winery" OR "Spirits" OR "Beverage" OR "Sommelier" OR "Export Director")',
        suggested_titles=["Global Export Director", "Head Winemaker", "Beverage Distribution VP"],
        description="Vintners, craft spirits houses, beverage importers, and export leads.",
    ),
    IndustryPreset(
        id="bottling_manufacturing",
        name="Bottling & Manufacturing",
        icon="precision_manufacturing",
        niche="Bottling & Manufacturing",
        boolean_query='("Bottling" OR "Packaging" OR "FMCG Plant" OR "Industrial Manufacturing") AND ("Operations" OR "Plant Manager")',
        suggested_titles=["Plant Operations Director", "Packaging Engineering Lead", "Industrial Supply Manager"],
        description="Beverage bottling plants, automated packaging lines, and industrial OEMs.",
    ),
    IndustryPreset(
        id="retail_shopping",
        name="Retail & Shopping",
        icon="storefront",
        niche="Retail & Shopping",
        boolean_query='("Retail" OR "Merchandising" OR "Omnichannel" OR "Store Operations") AND ("Buyer" OR "Director")',
        suggested_titles=["Head of Merchandising", "Omnichannel Retail Director", "Category Buyer"],
        description="Department stores, specialty retail chains, and wholesale buyers.",
    ),
    IndustryPreset(
        id="ecommerce",
        name="E-commerce & DTC",
        icon="shopping_bag",
        niche="E-commerce",
        boolean_query='("Shopify" OR "DTC" OR "Marketplace" OR "E-commerce") AND ("Founder" OR "Head of Ecommerce")',
        suggested_titles=["Head of E-Commerce", "DTC Founder", "Marketplace Growth Lead"],
        description="Direct-to-consumer founders, cross-border sellers, and fulfillment leads.",
    ),
    IndustryPreset(
        id="investment_vc",
        name="Investment & VC",
        icon="trending_up",
        niche="Investment & VC",
        boolean_query='("Venture Capital" OR "Private Equity" OR "General Partner" OR "Angel Syndicate")',
        suggested_titles=["Managing Partner", "Principal Investor", "Head of Deal Flow"],
        description="Venture funds, PE principals, family offices, and institutional LPs.",
    ),
    IndustryPreset(
        id="financial_institutions",
        name="Financial Institutions",
        icon="account_balance",
        niche="Financial Institutions",
        boolean_query='("Banking" OR "Fintech" OR "Payments" OR "Treasury" OR "Compliance") AND ("VP" OR "MD")',
        suggested_titles=["Managing Director", "Head of Cross-Border Payments", "Chief Risk Officer"],
        description="Commercial banks, payment processors, FX desks, and fintech leaders.",
    ),
    IndustryPreset(
        id="crypto_web3",
        name="Crypto & Web3",
        icon="currency_bitcoin",
        niche="Crypto & Web3",
        boolean_query='("Web3" OR "DeFi" OR "Layer 2" OR "Digital Assets" OR "Protocol") AND ("Ecosystem" OR "Founder")',
        suggested_titles=["Ecosystem Lead", "Protocol Co-Founder", "Institutional Digital Assets VP"],
        description="Blockchain foundations, institutional custodians, DeFi & validator teams.",
    ),
]


class SearchProvider(ABC):
    """Abstract pluggable SearchProvider interface for public B2B data sources."""

    provider_id: str = "base"
    display_name: str = "Base Provider"

    @abstractmethod
    def is_enabled(self) -> bool:
        raise NotImplementedError

    @abstractmethod
    async def search(self, request: SearchRequest) -> list[LeadDossier]:
        raise NotImplementedError
