/// Ready-made reel formats for a phone shop. Each one is a short story that
/// Instagram viewers already understand, written in Hindi first.
///
/// Texts may contain {name} (product), {price} and {offer}; the maker fills
/// them in from what the person typed.
class ReelConcept {
  const ReelConcept({
    required this.id,
    required this.titleHi,
    required this.titleEn,
    required this.whyHi,
    required this.whyEn,
    required this.hook,
    required this.lines,
    required this.cta,
    required this.caption,
    required this.hashtags,
    this.secondsPerSlide = 2.3,
    this.minMedia = 3,
    this.maxMedia = 7,
    this.audioTip = 'Instagram में Add audio → Trending दबाओ और ऊपर तीर वाला गाना चुनो।',
    this.needsPrice = false,
  });

  final String id;
  final String titleHi;
  final String titleEn;
  final String whyHi;
  final String whyEn;

  /// First slide: the line that has to stop the thumb in the first second.
  final String hook;

  /// Middle slides, used in turn.
  final List<String> lines;

  /// Last content slide, before the Brandhoop end card.
  final String cta;

  /// The Instagram caption (Hindi + English mix).
  final String caption;
  final List<String> hashtags;
  final double secondsPerSlide;
  final int minMedia;
  final int maxMedia;
  final String audioTip;
  final bool needsPrice;

  String title(bool hindi) => hindi ? titleHi : titleEn;
  String why(bool hindi) => hindi ? whyHi : whyEn;
}

/// What the person typed in.
class ReelFill {
  const ReelFill({this.name = '', this.price = '', this.offer = ''});
  final String name;
  final String price;
  final String offer;

  String apply(String template) {
    String s = template;
    s = s.replaceAll('{name}', name.trim().isEmpty ? 'नया फ़ोन' : name.trim());
    s = s.replaceAll('{price}', price.trim().isEmpty ? 'बेस्ट रेट' : price.trim());
    s = s.replaceAll('{offer}', offer.trim().isEmpty ? 'गिफ़्ट पक्का' : offer.trim());
    return s;
  }
}

/// Hashtags every Brandhoop reel carries.
const List<String> kBrandTags = <String>['#BrandhoopMobilePoint', '#NeemKaThana', '#Rajasthan'];

class ReelConcepts {
  const ReelConcepts._();

  static const List<ReelConcept> all = <ReelConcept>[
    ReelConcept(
      id: 'new-arrival',
      titleHi: 'नया फ़ोन आ गया!',
      titleEn: 'New arrival reveal',
      whyHi: 'पहले सेकंड में सवाल, फिर फ़ोन की झलक, आख़िर में दुकान का पता।',
      whyEn: 'A hook in the first second, a quick look, then where to buy.',
      hook: 'रुको! {name} आ गया है',
      lines: <String>['देखो इसकी लुक', 'कैमरा और बैटरी दमदार', 'अभी दुकान पर उपलब्ध'],
      cta: 'आज ही देखने आओ',
      caption:
          'रुको! {name} अब Brandhoop Mobile Point पर 🔥\n{offer} — पहले आओ, पहले पाओ।\n📍 गेट नं. 5, कमला मोदी मार्केट, नीम का थाना\n📞 86197 67291 • 72399 38540\nWhatsApp करो, घर बैठे ऑर्डर करो!',
      hashtags: <String>['#NewPhone', '#PhoneUnboxing', '#SmartphoneDeals', '#MobileShop', '#ReelsIndia'],
    ),
    ReelConcept(
      id: 'price-drop',
      titleHi: 'इतने में फ़ोन?',
      titleEn: 'Price shock',
      whyHi: 'दाम सबसे पहले दिखाओ, लोग रुककर देखते हैं।',
      whyEn: 'Lead with the price; people stop for a surprising number.',
      hook: 'सिर्फ़ {price} में!',
      lines: <String>['{name}', 'EMI भी, एक्सचेंज भी', '{offer}'],
      cta: 'ऑफ़र सीमित समय का',
      caption: '{name} सिर्फ़ {price} में 😱\n{offer}\nEMI और पुराना फ़ोन एक्सचेंज भी।\n📍 Brandhoop Mobile Point, गेट नं. 5, कमला मोदी मार्केट, नीम का थाना\n📞 86197 67291 • 72399 38540',
      hashtags: <String>['#PriceDrop', '#BestPrice', '#EMIAvailable', '#PhoneOffer', '#MobileShop', '#Reels'],
      needsPrice: true,
    ),
    ReelConcept(
      id: 'lucky-draw',
      titleHi: 'फ़ोन लो, पर्ची उठाओ',
      titleEn: 'Lucky gift box',
      whyHi: 'इनाम का जोश: ग्राहक ख़ुद पर्ची उठाता है, यही रील का मज़ा है।',
      whyEn: 'The draw is the show: customers love watching a pick.',
      hook: 'फ़ोन लो, पर्ची उठाओ!',
      lines: <String>['इनाम पक्का', 'स्मार्ट वॉच, बड्स, पावर बैंक', '₹100–₹500 कैशबैक भी'],
      cta: 'लकी गिफ़्ट बॉक्स आपका इंतज़ार कर रहा है',
      caption: 'फ़ोन लो, पर्ची उठाओ — इनाम पक्का! 🎁\nस्मार्ट वॉच, वायरलेस बड्स, पावर बैंक, ब्लूटूथ स्पीकर या कैशबैक।\n📍 Brandhoop Mobile Point, नीम का थाना\n📞 86197 67291 • 72399 38540',
      hashtags: <String>['#LuckyDraw', '#GiftBox', '#FreeGift', '#MobileOffer', '#ReelsIndia'],
      audioTip: 'ट्रेंडिंग "drum roll" या सस्पेंस वाला गाना लगाओ और पर्ची खोलने के पल पर ख़त्म करो।',
    ),
    ReelConcept(
      id: 'repair-before-after',
      titleHi: 'टूटा फ़ोन, नया जैसा',
      titleEn: 'Repair before and after',
      whyHi: 'पहले-बाद की रील पर भरोसा बनता है। रिपेयर वाले ग्राहक लौटकर आते हैं।',
      whyEn: 'Before and after builds trust for repair customers.',
      hook: 'ये फ़ोन तो गया... या नहीं?',
      lines: <String>['पहले: टूटी स्क्रीन', 'हमारे हाथ में', 'अब: नया जैसा'],
      cta: 'रिपेयर भी, वारंटी भी',
      caption: 'टूटी स्क्रीन? ख़राब बैटरी? फ़ोन फेंकना मत! 🔧\nBrandhoop Mobile Point पर सही रेट में रिपेयर और वारंटी।\n📍 गेट नं. 5, कमला मोदी मार्केट, नीम का थाना\n📞 86197 67291 • 72399 38540',
      hashtags: <String>['#MobileRepair', '#ScreenReplacement', '#BeforeAfter', '#PhoneFix', '#Reels'],
      minMedia: 2,
      maxMedia: 6,
    ),
    ReelConcept(
      id: 'happy-delivery',
      titleHi: 'ख़ुश ग्राहक, नया फ़ोन',
      titleEn: 'Happy customer handover',
      whyHi: 'असली ग्राहक की ख़ुशी सबसे अच्छा विज्ञापन है। पहले उनसे पूछ लें।',
      whyEn: 'A real happy customer is the best advert. Ask permission first.',
      hook: 'बधाई हो! नया फ़ोन मुबारक',
      lines: <String>['{name} अब आपका', 'ख़ुशी देखने लायक', 'आप भी आइए'],
      cta: 'अगला नंबर आपका?',
      caption: 'हमारे ख़ुश ग्राहक को नया {name} मुबारक! 🎉\nआप भी आइए, Brandhoop Mobile Point पर।\n📍 गेट नं. 5, कमला मोदी मार्केट, नीम का थाना\n📞 86197 67291 • 72399 38540',
      hashtags: <String>['#HappyCustomer', '#NewPhoneDay', '#Congratulations', '#MobileShop', '#Reels'],
    ),
    ReelConcept(
      id: 'three-reasons',
      titleHi: '3 वजह Brandhoop क्यों',
      titleEn: 'Three reasons to buy here',
      whyHi: 'गिनती वाली रील लोग पूरी देखते हैं, और शेयर भी करते हैं।',
      whyEn: 'Numbered reels get watched to the end and shared.',
      hook: 'फ़ोन यहीं से क्यों लें?',
      lines: <String>['1. सही रेट, बिल के साथ', '2. आसान EMI, 0% डाउन पेमेंट', '3. रिपेयर और सर्विस भी यहीं'],
      cta: 'खुद आकर देखो',
      caption: 'फ़ोन Brandhoop Mobile Point से क्यों? ✅\n1) सही रेट + पक्का बिल\n2) आसान EMI\n3) रिपेयर और सर्विस भी यहीं\n📍 गेट नं. 5, कमला मोदी मार्केट, नीम का थाना\n📞 86197 67291 • 72399 38540',
      hashtags: <String>['#WhyUs', '#TrustedShop', '#EMI', '#PhoneShop', '#Reels'],
      minMedia: 4,
      maxMedia: 5,
    ),
    ReelConcept(
      id: 'festival-offer',
      titleHi: 'त्योहार ऑफ़र',
      titleEn: 'Festival offer',
      whyHi: 'त्योहार पर लोग पहले से ख़रीदारी के मूड में होते हैं।',
      whyEn: 'People are already in a buying mood around festivals.',
      hook: '{offer}!',
      lines: <String>['{name}', 'ख़ास त्योहार रेट', 'गिफ़्ट के साथ'],
      cta: 'ऑफ़र सिर्फ़ कुछ दिन',
      caption: '{offer} 🪔\n{name} ख़ास रेट पर, गिफ़्ट के साथ।\n📍 Brandhoop Mobile Point, नीम का थाना\n📞 86197 67291 • 72399 38540',
      hashtags: <String>['#FestivalOffer', '#MobileDeals', '#ShopLocal', '#Reels'],
    ),
  ];

  static ReelConcept byId(String id) => all.firstWhere((ReelConcept c) => c.id == id, orElse: () => all.first);
}

/// Turns a concept and what the person typed into the words for every slide.
class ReelScript {
  const ReelScript(this.slides, this.caption);

  /// Big line shown on each content slide, in order.
  final List<String> slides;
  final String caption;

  static ReelScript build(ReelConcept c, ReelFill fill, int mediaCount, {String? hookOverride, List<String> extraTags = const <String>[]}) {
    final int n = mediaCount < 1 ? 1 : (mediaCount > c.maxMedia ? c.maxMedia : mediaCount);
    final List<String> out = <String>[];
    for (int i = 0; i < n; i++) {
      if (i == 0) {
        out.add(fill.apply(hookOverride ?? c.hook));
      } else if (i == n - 1 && n > 1) {
        out.add(fill.apply(c.cta));
      } else {
        out.add(fill.apply(c.lines[(i - 1) % c.lines.length]));
      }
    }
    final List<String> tags = <String>[...kBrandTags, ...c.hashtags, ...extraTags];
    final Set<String> seen = <String>{};
    final String tagLine = tags.where((String t) => seen.add(t.toLowerCase())).take(12).join(' ');
    return ReelScript(out, '${fill.apply(c.caption)}\n\n$tagLine');
  }
}
