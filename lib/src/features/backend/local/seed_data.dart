import '../../../core/contracts/contracts.dart';

/// Clearly labeled local demo seed data.
const String demoBuyerUserId = 'demo_buyer_1';
const String demoSellerUserId = 'demo_seller_lakshmi';
const String demoSellerShopId = 'shop_lakshmi_pottery';
const String demoSellerShopName = 'Lakshmi Pottery';

const demoBuyerAccount = UserAccount(
  id: demoBuyerUserId,
  displayName: 'Demo shopper',
  preferredLanguage: 'en',
  roles: {UserRole.buyer, UserRole.seller},
  authStatus: AuthStatus.demo,
  isDemo: true,
);

const demoSellerShops = <SellerShop>[
  SellerShop(
    id: demoSellerShopId,
    ownerUserId: demoSellerUserId,
    shopName: demoSellerShopName,
    artisanName: 'Lakshmi',
    descriptionEn: 'Sample pottery shop in the local demo.',
    descriptionHi: 'स्थानीय डेमो में मिट्टी के बर्तनों की नमूना दुकान।',
    categories: [Category.pottery],
    city: 'Jaipur',
    state: 'Rajasthan',
    imageAssets: ['hero', 'diyas', 'vases'],
    approvalStatus: SellerApprovalStatus.approved,
    isDemo: true,
  ),
  SellerShop(
    id: 'shop_thread_and_loom',
    ownerUserId: 'demo_seller_thread',
    shopName: 'Thread & Loom',
    artisanName: 'Meera',
    descriptionEn: 'Sample handloom textile studio in the local demo.',
    descriptionHi: 'स्थानीय डेमो में हथकरघा वस्त्र स्टूडियो।',
    categories: [Category.textiles],
    city: 'Varanasi',
    state: 'Uttar Pradesh',
    imageAssets: ['textile'],
    approvalStatus: SellerApprovalStatus.approved,
    isDemo: true,
  ),
  SellerShop(
    id: 'shop_kora_studio',
    ownerUserId: 'demo_seller_kora',
    shopName: 'Kora Studio',
    artisanName: 'Arjun',
    descriptionEn: 'Sample woven decor studio in the local demo.',
    descriptionHi: 'स्थानीय डेमो में बुनाई सजावट स्टूडियो।',
    categories: [Category.decor],
    city: 'Guwahati',
    state: 'Assam',
    imageAssets: ['basket'],
    approvalStatus: SellerApprovalStatus.approved,
    isDemo: true,
  ),
];

const catalog = <Product>[
  Product(
    'diyas',
    'Clay diya set',
    'मिट्टी के दीये',
    249,
    Category.pottery,
    'diyas',
    0.89,
    shop: demoSellerShopName,
    shopId: demoSellerShopId,
    sellerUserId: demoSellerUserId,
  ),
  Product(
    'textile',
    'Woven sari',
    'बुनी हुई साड़ी',
    1249,
    Category.textiles,
    'textile',
    0.72,
    shop: 'Thread & Loom',
    shopId: 'shop_thread_and_loom',
    sellerUserId: 'demo_seller_thread',
  ),
  Product(
    'vases',
    'Studio ceramic vase',
    'सिरेमिक फूलदान',
    799,
    Category.pottery,
    'vases',
    0.76,
    shop: demoSellerShopName,
    shopId: demoSellerShopId,
    sellerUserId: demoSellerUserId,
  ),
  Product(
    'basket',
    'Woven basket',
    'बुनी हुई टोकरी',
    649,
    Category.decor,
    'basket',
    1.05,
    shop: 'Kora Studio',
    shopId: 'shop_kora_studio',
    sellerUserId: 'demo_seller_kora',
  ),
];
