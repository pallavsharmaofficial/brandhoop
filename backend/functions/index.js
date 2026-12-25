// Sends the owner's phone(s) a push notification the moment a customer's order
// or enquiry arrives. Deploy with `firebase deploy --only functions`
// (needs the Blaze plan; at a shop's volume the bill is normally zero).
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

const TITLES = {
  order: { hi: '🛒 नया ऑर्डर!', en: '🛒 New order!' },
  repair: { hi: '🔧 रिपेयर की पूछताछ', en: '🔧 Repair enquiry' },
  exchange: { hi: '🔄 एक्सचेंज की पूछताछ', en: '🔄 Exchange enquiry' },
  service: { hi: '🛎️ सर्विस की पूछताछ', en: '🛎️ Service enquiry' },
  product: { hi: '📱 फ़ोन की पूछताछ', en: '📱 Phone enquiry' },
  other: { hi: '💬 नया संदेश', en: '💬 New message' },
};

exports.notifyNewEnquiry = onDocumentCreated({ document: 'enquiries/{id}', region: 'asia-south1' }, async (event) => {
  const d = event.data && event.data.data();
  if (!d) return;
  const db = getFirestore();
  const devices = await db.collection('ownerDevices').get();
  const tokens = devices.docs.map((x) => x.id);
  if (tokens.length === 0) return;

  const t = TITLES[d.kind] || TITLES.other;
  // The owner's app language is not known here, so lead with Hindi.
  const body = String(d.text || '').replace(/\s+/g, ' ').slice(0, 180);
  const res = await getMessaging().sendEachForMulticast({
    tokens,
    notification: { title: t.hi, body },
    android: { priority: 'high', notification: { channelId: 'bh_orders', sound: 'default' } },
    data: { enquiryId: event.params.id, kind: String(d.kind || 'other') },
  });

  // Forget phones that no longer exist (app uninstalled, signed out elsewhere).
  const dead = [];
  res.responses.forEach((r, i) => {
    const code = r.error && r.error.code;
    if (code === 'messaging/registration-token-not-registered' || code === 'messaging/invalid-registration-token') dead.push(tokens[i]);
  });
  await Promise.all(dead.map((tk) => db.collection('ownerDevices').doc(tk).delete()));
});
