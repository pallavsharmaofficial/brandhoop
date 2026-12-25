/// The owner's playbook: short, practical things a mobile shop can do today.
/// Hindi first, English beside it. Nothing here promises a result; these are
/// habits that shops of this kind commonly build their sales on.
enum TipTopic { sales, gifts, emi, repair, accessories, social, customers, money, stock }

class Tip {
  const Tip(this.topic, this.hi, this.en);

  final TipTopic topic;
  final String hi;
  final String en;

  String text(bool hindi) => hindi ? hi : en;
}

class SalesTips {
  const SalesTips._();

  static const Map<TipTopic, ({String hi, String en})> topics = <TipTopic, ({String hi, String en})>{
    TipTopic.sales: (hi: 'बिक्री बढ़ाएँ', en: 'Sell more'),
    TipTopic.gifts: (hi: 'गिफ़्ट और स्कीम', en: 'Gifts and schemes'),
    TipTopic.emi: (hi: 'EMI', en: 'EMI'),
    TipTopic.repair: (hi: 'रिपेयर', en: 'Repair'),
    TipTopic.accessories: (hi: 'एक्सेसरी', en: 'Accessories'),
    TipTopic.social: (hi: 'Instagram / WhatsApp', en: 'Instagram / WhatsApp'),
    TipTopic.customers: (hi: 'ग्राहक सँभालना', en: 'Customer care'),
    TipTopic.money: (hi: 'हिसाब-किताब', en: 'Money'),
    TipTopic.stock: (hi: 'स्टॉक और भाव', en: 'Stock and prices'),
  };

  static const List<Tip> all = <Tip>[
    // ---- Sell more ----
    Tip(TipTopic.sales, 'ग्राहक का बजट पहले पूछो, फिर फ़ोन दिखाओ। 3 फ़ोन से ज़्यादा मत खोलो, चुनाव ज़्यादा हो तो ग्राहक सोचने चला जाता है।', 'Ask the budget first, then show phones. Show at most three; too much choice sends people home to think.'),
    Tip(TipTopic.sales, 'हर फ़ोन के साथ एक ही लाइन में 3 फ़ायदे बताओ: कैमरा, बैटरी, स्पीड। लंबी स्पेक्स लिस्ट मत पढ़ो।', 'Give three benefits in one line per phone: camera, battery, speed. Do not read out the spec sheet.'),
    Tip(TipTopic.sales, 'दाम पूछने पर सीधा दाम मत बोलो, पहले पूछो "किस काम के लिए चाहिए?" फिर उसी काम वाला फ़ोन और दाम बताओ।', 'When asked the price, first ask what the phone is for, then quote the one that fits.'),
    Tip(TipTopic.sales, 'जो ग्राहक आज नहीं ख़रीदा उसका नाम, नंबर और पसंद का फ़ोन नोट करो। 2 दिन बाद WhatsApp पर "आपका फ़ोन आ गया / भाव कम हुआ" भेजो।', 'Note the name, number and phone of every walk-out. Two days later send "your phone is in stock / price dropped" on WhatsApp.'),
    Tip(TipTopic.sales, 'फ़ोन बेचते समय कवर और टेम्पर्ड ग्लास साथ में ही लगाकर दो। "लगा दूँ?" पूछना "चाहिए?" पूछने से ज़्यादा काम करता है।', 'Fit the case and screen guard when you sell the phone. "Shall I fit it?" works better than "do you want one?".'),
    Tip(TipTopic.sales, 'शाम 6 से 9 बजे भीड़ सबसे ज़्यादा होती है। उस वक़्त एक आदमी सिर्फ़ काउंटर और दूसरा सिर्फ़ ग्राहक सँभाले।', 'The evening rush is the busiest time. Keep one person on the counter and one on customers.'),
    Tip(TipTopic.sales, 'हर महीने अपना सबसे ज़्यादा बिकने वाला फ़ोन देखो और उसका स्टॉक कभी ख़त्म मत होने दो।', 'Every month find your best seller and never let it run out.'),
    Tip(TipTopic.sales, 'कम बजट (₹10-15 हज़ार) के 2-3 फ़ोन हमेशा सामने रखो। गाँव के ग्राहक ज़्यादातर इसी रेंज में आते हैं।', 'Always keep two or three ₹10-15k phones in front; most village customers shop in that range.'),
    Tip(TipTopic.sales, 'ग्राहक को पुराना फ़ोन लाने को बोलो। एक्सचेंज बताने से नया फ़ोन लेना आसान लगता है।', 'Ask people to bring the old phone. An exchange makes the new phone feel easier to buy.'),
    // ---- Gifts ----
    Tip(TipTopic.gifts, 'लकी गिफ़्ट बॉक्स बाहर काउंटर पर रखो ताकि हर आने वाला उसे देखे। पर्ची खुद ग्राहक से उठवाओ, मज़ा तभी आता है।', 'Keep the lucky gift box on the counter where everyone sees it, and let the customer pick the slip.'),
    Tip(TipTopic.gifts, 'हर गिफ़्ट का दाम मत छुपाओ। "₹499 का ईयरफ़ोन फ़्री" लिखा हो तो ग्राहक को असली फ़ायदा दिखता है।', 'Show the value of each gift. "₹499 earphones free" shows the real benefit.'),
    Tip(TipTopic.gifts, 'हर स्कीम की आख़िरी तारीख़ लिखो। तारीख़ हो तो ग्राहक आज ही फ़ैसला करता है।', 'Put an end date on every offer. A date makes people decide today.'),
    Tip(TipTopic.gifts, 'गिफ़्ट की गिनती दुकान पर रोज़ गिनो। जो गिफ़्ट ख़त्म हो गया उसकी पर्ची जार से निकाल दो, वरना ग्राहक नाराज़ होगा।', 'Count the gifts every day and take the slip of anything finished out of the jar.'),
    Tip(TipTopic.gifts, 'त्योहार से 15 दिन पहले ही गिफ़्ट और स्कीम तय कर लो। आख़िरी हफ़्ते में सामान मिलना महँगा और मुश्किल होता है।', 'Fix festival gifts 15 days ahead. Stock in the last week is costly and hard to find.'),
    // ---- EMI ----
    Tip(TipTopic.emi, 'EMI के लिए ग्राहक को पहले ही बता दो कि 3 चीज़ें चाहिए: पैन कार्ड, आधार, बैंक पासबुक। फिर वो दोबारा चक्कर नहीं लगाएगा।', 'Tell EMI customers upfront about the three documents: PAN, Aadhaar, bank passbook. It saves a second trip.'),
    Tip(TipTopic.emi, 'EMI में पूरा दाम नहीं, "महीने का कितना" बताओ। ₹20,000 का फ़ोन "₹1,700 महीना" सुनकर आसान लगता है। पर ब्याज और कुल रक़म भी साफ़ बताओ।', 'Quote the monthly amount, but also state the interest and total clearly. Hidden costs cost you the customer later.'),
    Tip(TipTopic.emi, 'EMI अप्रूवल लेंडर का फ़ैसला है, अपना नहीं। ग्राहक से "पक्का हो जाएगा" मत कहो, "हम पूरी कोशिश करेंगे" कहो।', 'Approval is the lender\'s call. Never promise "it will be approved"; say you will try.'),
    // ---- Repair ----
    Tip(TipTopic.repair, 'रिपेयर के लिए फ़ोन लेते समय फ़ोटो खींचकर जॉब पर्ची बना दो और ग्राहक का नंबर लिख लो। बाद में झगड़ा नहीं होता।', 'Photograph the phone and write a job slip with the number when taking it in. It avoids disputes later.'),
    Tip(TipTopic.repair, 'रिपेयर का दाम पहले बताओ और ज़्यादा लगे तो ग्राहक से पूछकर ही काम करो। हैरान ग्राहक दोबारा नहीं आता।', 'Quote repair first, and ask before going over the quote. Surprised customers do not return.'),
    Tip(TipTopic.repair, 'रिपेयर देते समय "30 दिन की वारंटी" की पर्ची साथ दो। यही भरोसा सबसे ज़्यादा बिकता है।', 'Give a warranty slip with every repair. Trust is what sells.'),
    Tip(TipTopic.repair, 'रिपेयर के लिए आया ग्राहक अक्सर नया कवर, ग्लास या चार्जर भी ख़रीदता है। उसे दिखाना मत भूलो।', 'Repair customers often buy a case, glass or charger. Show them.'),
    Tip(TipTopic.repair, 'फ़ोन तैयार होते ही ग्राहक को WhatsApp या फ़ोन करो। रोज़ 5 पुराने तैयार फ़ोन पड़े रहें तो जगह और भरोसा दोनों जाता है।', 'Message the customer the moment a phone is ready. Old finished phones on the shelf cost space and trust.'),
    // ---- Accessories ----
    Tip(TipTopic.accessories, 'एक्सेसरी में मुनाफ़ा फ़ोन से ज़्यादा होता है। काउंटर के पास चार्जर, केबल, ग्लास सजाकर रखो।', 'Accessories usually earn more per rupee than phones. Display chargers, cables and glass near the counter.'),
    Tip(TipTopic.accessories, 'कॉम्बो बनाओ: कवर + ग्लास + चार्जर एक दाम में। "अलग-अलग ₹x, कॉम्बो ₹y" लिखा हो तो ग्राहक कॉम्बो लेता है।', 'Make combos: case + glass + charger at one price, with the separate total beside it.'),
    Tip(TipTopic.accessories, 'सस्ती और असली चार्जर का फ़र्क़ ग्राहक को समझाओ। "ये 6 महीने की गारंटी वाला है" कहना काफ़ी होता है।', 'Explain cheap vs genuine chargers. A six-month guarantee is a strong line.'),
    Tip(TipTopic.accessories, 'ईयरफ़ोन और पावर बैंक त्योहार, शादी के सीज़न में ख़ूब बिकते हैं। एक महीना पहले स्टॉक बढ़ाओ।', 'Earphones and power banks sell in festival and wedding seasons. Stock up a month ahead.'),
    // ---- Instagram / WhatsApp ----
    Tip(TipTopic.social, 'हफ़्ते में 3 रील या स्टेटस डालो: नया फ़ोन आया, ग्राहक को फ़ोन दिया, आज की स्कीम। नियमित रहना ज़्यादा मायने रखता है।', 'Post three reels or statuses a week: new arrival, a happy delivery, today\'s offer. Consistency matters most.'),
    Tip(TipTopic.social, 'हर ग्राहक को फ़ोन देते समय उसकी इजाज़त से फ़ोटो खींचो। असली ग्राहक की फ़ोटो विज्ञापन से ज़्यादा भरोसा देती है।', 'With permission, photograph each delivery. Real customers build more trust than ads.'),
    Tip(TipTopic.social, 'WhatsApp ब्रॉडकास्ट लिस्ट बनाओ और महीने में 2 बार नए फ़ोन या ऑफ़र भेजो। ज़्यादा भेजोगे तो लोग ब्लॉक करेंगे।', 'Build a WhatsApp broadcast list and send two updates a month. More than that gets you blocked.'),
    Tip(TipTopic.social, 'Google पर दुकान का प्रोफ़ाइल रखो, फ़ोटो डालो, और हर ख़ुश ग्राहक से 5 स्टार रिव्यू माँगो। QR काउंटर पर लगाओ।', 'Keep the Google profile fresh with photos and ask happy customers for a review. Put the QR at the counter.'),
    Tip(TipTopic.social, 'हर पोस्ट के अंत में एक काम बताओ: "फ़ोन करो", "WhatsApp करो", "दुकान आओ"। ग्राहक को पता होना चाहिए आगे क्या करना है।', 'End every post with one action: call, WhatsApp or visit.'),
    // ---- Customers ----
    Tip(TipTopic.customers, 'ग्राहक आए तो 10 सेकंड में नमस्ते बोलो और बैठाओ। बिना बोले छोड़ देना सबसे बड़ा नुक़सान है।', 'Greet within ten seconds and offer a seat. Ignoring a visitor is the costliest mistake.'),
    Tip(TipTopic.customers, 'फ़ोन बेचने के 7 दिन बाद ग्राहक को हाल पूछने के लिए फ़ोन करो। ऐसे ग्राहक दोस्तों को भी भेजते हैं।', 'Call the customer seven days after the sale. They send friends.'),
    Tip(TipTopic.customers, 'पुराने ग्राहक का जन्मदिन या त्योहार पर एक लाइन का मैसेज भेजो। याद रखे जाने से लोग वापस आते हैं।', 'A one-line greeting on a festival keeps old customers coming back.'),
    Tip(TipTopic.customers, 'किसी ग्राहक से शिकायत आए तो पहले पूरी बात सुनो, फिर हल बताओ। बहस मत करो।', 'Listen to the whole complaint first, then offer a fix. Never argue.'),
    Tip(TipTopic.customers, 'रेफ़रल पर छोटा इनाम दो (जैसे कवर फ़्री)। भरोसे वाली सिफ़ारिश सबसे सस्ता विज्ञापन है।', 'Reward referrals with something small. A trusted recommendation is the cheapest ad.'),
    // ---- Money ----
    Tip(TipTopic.money, 'रोज़ रात गल्ला मिलाओ और दिन की बिक्री एक जगह लिखो। रोज़ 5 मिनट, महीने में भारी बचत।', 'Reconcile the till and record the day\'s sales every night. Five minutes a day saves a lot.'),
    Tip(TipTopic.money, 'हर फ़ोन का ख़रीद भाव और बेच भाव लिखो। मुनाफ़ा पता न हो तो स्कीम से नुक़सान होता रह सकता है।', 'Record purchase and selling price for every phone. Without margin you can lose money on offers.'),
    Tip(TipTopic.money, 'उधार देना हो तो नाम, नंबर और तारीख़ लिखो और हफ़्ते भर में याद दिलाओ। उधार जितना पुराना, वसूली उतनी मुश्किल।', 'Record every credit sale and remind within a week. The older the debt, the harder it is to collect.'),
    Tip(TipTopic.money, 'महीने के अंत में देखो: सबसे ज़्यादा कमाई कहाँ से आई, फ़ोन, एक्सेसरी या रिपेयर? उसी पर ज़्यादा ध्यान दो।', 'At month end see where profit came from and put more effort there.'),
    // ---- Stock ----
    Tip(TipTopic.stock, 'फ़ोन के भाव अक्सर बदलते हैं। हफ़्ते में एक बार (सोमवार) सारे भाव दोबारा देखकर ऐप में अपडेट करो।', 'Phone prices change often. Re-check and update every price once a week.'),
    Tip(TipTopic.stock, 'जो फ़ोन 45 दिन से नहीं बिका उस पर छोटी स्कीम या गिफ़्ट लगाओ। पड़ा हुआ माल पैसा रोके रखता है।', 'A phone unsold for 45 days needs a small scheme or gift; stock ties up money.'),
    Tip(TipTopic.stock, 'नया मॉडल आने की ख़बर पर पुराने मॉडल का स्टॉक कम रखो। सस्ता मिलता है तो भी मत भरो।', 'When a new model is coming, keep less of the old one even if it is cheap.'),
    Tip(TipTopic.stock, 'हर हफ़्ते 10 मिनट शेल्फ़ गिनो। जो 2 से कम बचा है उसे अभी मँगाओ।', 'Count the shelf for ten minutes weekly. Reorder anything with fewer than two left.'),
  ];

  /// One tip per day that does not repeat until the whole list has been used.
  static Tip today(DateTime now) {
    final int day = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(2024)).inDays;
    return all[day % all.length];
  }

  static List<Tip> byTopic(TipTopic t) => all.where((Tip x) => x.topic == t).toList();
}
