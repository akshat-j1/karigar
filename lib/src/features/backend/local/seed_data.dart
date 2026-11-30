import '../../../core/contracts/contracts.dart';

/// Clearly labeled local demo seed data.
const String demoBuyerUserId = 'demo_buyer_1';
const String demoSellerUserId = 'demo_seller_lakshmi';
const String demoSellerShopId = 'shop_lakshmi_pottery';
const String demoSellerShopName = 'Lakshmi Pottery';

const recordingSeller = UserAccount(
  id: 'demo_recording_meera',
  displayName: 'Meera',
  roles: {UserRole.buyer, UserRole.seller},
);
const recordingAdmin = UserAccount(
  id: 'demo_recording_admin',
  displayName: 'Demo admin',
  roles: {UserRole.admin},
);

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
    descriptionEn: 'Sample set of six wheel-thrown terracotta oil lamps kiln-fired for warm evening glow.',
    descriptionHi:
        'चाक पर बने छह टेराकोटा दीयों का नमूना सेट, भट्टी में पकाया गया।',
    storyEn: 'Crafted from local river clay in Jaipur using traditional wooden paddles and slow wood-fired kilns.',
    storyHi: 'जयपुर की स्थानीय नदी की मिट्टी और पारंपरिक लकड़ी की भट्टी में धीरे-धीरे पकाकर तैयार।',
    media: [
      ProductMedia(
        id: 'diyas_1',
        productId: 'diyas',
        urlOrAsset: 'diyas',
        aspectRatio: 0.89,
        sortOrder: 0,
      ),
      ProductMedia(
        id: 'diyas_2',
        productId: 'diyas',
        urlOrAsset: 'hero',
        aspectRatio: 1.0,
        sortOrder: 1,
      ),
    ],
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
    descriptionEn: 'Sample breathable cotton-silk handloom sari with woven geometric border.',
    descriptionHi:
        'बुनी हुई किनारी के साथ हल्की सूती-रेशमी हथकरघा साड़ी का नमूना।',
    storyEn: 'Hand-woven over four days on a pit loom in Varanasi with natural madder and indigo accents.',
    storyHi: 'वाराणसी के पिट लूम पर चार दिनों की बुनाई और प्राकृतिक रंगों के साथ तैयार।',
    media: [
      ProductMedia(
        id: 'textile_1',
        productId: 'textile',
        urlOrAsset: 'textile',
        aspectRatio: 0.72,
        sortOrder: 0,
      ),
      ProductMedia(
        id: 'textile_2',
        productId: 'textile',
        urlOrAsset: 'hero',
        aspectRatio: 1.0,
        sortOrder: 1,
      ),
    ],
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
    descriptionEn: 'Sample stoneware vase finished in warm matte sandstone glaze for dried stems.',
    descriptionHi:
        'सूखे फूलों के लिए मैट सैंडस्टोन ग्लेज़ वाला नमूना सिरेमिक फूलदान।',
    storyEn: 'Hand-glazed twice in Lakshmi Pottery’s Jaipur studio to bring subtle earthy texture to each curve.',
    storyHi: 'जयपुर स्टूडियो में दो बार हाथ से ग्लेज़ किया गया ताकि हर आकार में प्राकृतिक बनावट रहे।',
    media: [
      ProductMedia(
        id: 'vases_1',
        productId: 'vases',
        urlOrAsset: 'vases',
        aspectRatio: 0.76,
        sortOrder: 0,
      ),
      ProductMedia(
        id: 'vases_2',
        productId: 'vases',
        urlOrAsset: 'diyas',
        aspectRatio: 0.89,
        sortOrder: 1,
      ),
    ],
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
    descriptionEn: 'Sample hand-braided cane storage basket ideal for tabletops and throws.',
    descriptionHi:
        'मेज़ और घरेलू सजावट के लिए हाथ से बुनी बेंत की नमूना टोकरी।',
    storyEn: 'Split, sun-cured, and woven by Kora Studio artisans in Guwahati using sustainable river reed.',
    storyHi: 'गुवाहाटी के कोरा स्टूडियो में धूप में सुखाई गई सरकंडे की टहनियों से हाथ से बुनी।',
    media: [
      ProductMedia(
        id: 'basket_1',
        productId: 'basket',
        urlOrAsset: 'basket',
        aspectRatio: 1.05,
        sortOrder: 0,
      ),
    ],
  ),
];

final List<SocialPost> demoSocialPosts = [
  SocialPost(
    id: 'story_lakshmi_kiln',
    sellerShopId: demoSellerShopId,
    authorUserId: demoSellerUserId,
    captionEn: 'Unloading a fresh terracotta batch at dawn in Jaipur — clay diyas ready for evening warm light.',
    captionHi:
        'जयपुर में भोर के समय पके मिट्टी के दीयों का नया बैच निकाला जा रहा है।',
    productIds: const ['diyas', 'vases'],
    mediaUrlOrAsset: 'diyas',
    createdAt: DateTime.utc(2026, 3, 4, 8, 30),
  ),
  SocialPost(
    id: 'story_thread_loom',
    sellerShopId: 'shop_thread_and_loom',
    authorUserId: 'demo_seller_thread',
    captionEn: 'Inside our Varanasi weaving pit-loom: silk warp threads set for this week’s handloom saris.',
    captionHi: 'वाराणसी के हमारे पिट-लूम में इस सप्ताह की हथकरघा साड़ियों के लिए रेशमी ताना तैयार।',
    productIds: const ['textile'],
    mediaUrlOrAsset: 'textile',
    createdAt: DateTime.utc(2026, 3, 5, 11, 15),
  ),
  SocialPost(
    id: 'story_kora_reed',
    sellerShopId: 'shop_kora_studio',
    authorUserId: 'demo_seller_kora',
    captionEn: 'Sun-cured Assam river reed braided by hand into sturdy everyday storage baskets.',
    captionHi:
        'असम की धूप में सुखाई सरकंडे की टहनियों से हाथ से बुनी मजबूत टोकरियाँ।',
    productIds: const ['basket'],
    mediaUrlOrAsset: 'basket',
    createdAt: DateTime.utc(2026, 3, 6, 15, 45),
  ),
];
