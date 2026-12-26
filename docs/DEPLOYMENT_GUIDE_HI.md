# Shubh Vivah Studio — Deployment Guide (Hindi)

## मौजूदा स्थिति
- GitHub repository: `shubhvivahstudio/shubh-vivah-studio-website`
- Main website: root `index.html`
- Customer portal: `saved.html`
- Admin workspace: `admin.html`
- Owner Video Studio: `index (3).html`
- Guest invitation pages: `cards/card-01/index.html`, `cards/card-02/index.html`, `cards/card-03/index.html`
- हर कार्ड का editor उसी folder में `editor.html` है।

## Deployment नियम
1. मौजूदा repository का backup बनाए रखें।
2. सिर्फ verified changed files ही सही paths पर commit करें; पूरा project या folders बार-बार upload करने की जरूरत नहीं।
3. GitHub Pages deployment पूरा होने के बाद browser cache clear करके site check करें।
4. `config.js` में केवल Supabase URL, public publishable key और WhatsApp number रखें।
5. Razorpay secret और Supabase service-role key कभी भी browser files या GitHub में न रखें।

## Customer workflow
1. ग्राहक account बनाकर login करे।
2. तीन invitation designs में से चुने।
3. अपने card editor में details और photos edit करे।
4. Invitation save करे; उसका guest link share करे।
5. Customer portal में अपनी saved invitations और orders देखे।

## Owner workflow
- `admin.html` में Admin account से login करें।
- Customer invitation चुनकर Owner Video Studio खोलें।
- `index (3).html` में preview, timeline और MP4 export controls उपलब्ध हैं।
- MP4 export के लिए compatible Chrome/Edge और WebCodecs support जरूरी है।

## Test के बिना launch घोषित न करें
- अलग customer account से ownership isolation check।
- तीनों guest card links check।
- Admin access check।
- Razorpay Test Mode checkout check।
- Android Chrome पर MP4 sample export check।
