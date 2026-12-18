# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

एक रक्षात्मक टूल जो “PC App Store” (FAST CORPORATION LTD) का पता लगाता है और उसे Windows से हटाता है।

**Anas Alluhaibi (JABALF15) — मदीना मुनव्वरा, सऊदी अरब**

## उपयोग

1. `PCAppStore-Detector-Remover.ps1` डाउनलोड करें।
2. **केवल जाँच** — केवल पढ़ता है, कुछ नहीं बदलता:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **हटाना** — PowerShell को एडमिनिस्ट्रेटर के रूप में खोलें (*Run as administrator*), फिर:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. हटाने के बाद टूल दोबारा जाँच करता है और जो कुछ बचा हो, वह दिखाता है।

`-ExecutionPolicy Bypass` सिर्फ़ इसी बार चलाने पर लागू होता है और आपकी सेटिंग्स नहीं बदलता।

टूल अपने संदेश अंग्रेज़ी में दिखाता है। एग्ज़िट कोड से नतीजा पता चलता है:

| एग्ज़िट कोड | अर्थ |
|---|---|
| 0 | कुछ नहीं मिला, या हटाने की पुष्टि हो गई |
| 1 | मिला (केवल जाँच मोड, कुछ नहीं बदला) |
| 2 | `-Remove` के लिए एडमिनिस्ट्रेटर अधिकार ज़रूरी हैं |
| 3 | हटाने के बाद भी कुछ बचा है |

## यह क्या करता है

**जाँच:** इंस्टॉल फ़ोल्डर, `PcAppStoreSRV` सर्विस, उसके प्रोसेस, उसकी फ़ाइलें (ज्ञात SHA-256 या FAST CORPORATION LTD द्वारा साइन की गई), रजिस्ट्री कुंजियाँ, क्रैश-डंप सेटिंग्स, स्टार्टअप प्रविष्टियाँ, `PC App Store.lnk` शॉर्टकट और शेड्यूल्ड टास्क।

**हटाना** (`-Remove` के साथ, इस क्रम में):

1. सर्विस को रोकना और अक्षम करना, ताकि वह बाकी हिस्सों को फिर से शुरू न कर सके।
2. प्रोसेस बंद करना, सबसे पहले Watchdog (यह बाकियों को फिर से शुरू करता है)।
3. शेड्यूल्ड टास्क, स्टार्टअप प्रविष्टियाँ और शॉर्टकट हटाना।
4. सर्विस हटाना।
5. इंस्टॉल फ़ोल्डर हटाना।
6. रजिस्ट्री कुंजियाँ हटाना।
7. दोबारा जाँचकर नतीजा बताना।

- यह प्रोग्राम की अपनी कोई भी फ़ाइल कभी नहीं चलाता, `Uninstaller.exe` भी नहीं, जो ख़ुद कंपनी के सर्वरों से संपर्क करती है।
- आम नाम वाले प्रोसेस (जैसे `AutoUpdater.exe`) को तभी छुआ जाता है जब वे PC App Store के फ़ोल्डर से चल रहे हों।
- `-Remove` के साथ `-AlsoUnblock` वे नेटवर्क रोकें भी हटा देता है जो आपने प्रोग्राम को अलग रखने के लिए लगाई थीं: PCAppStore नाम वाले फ़ायरवॉल ब्लॉक नियम, और उसके डोमेन के लिए hosts फ़ाइल की पंक्तियाँ। इसके अलावा कुछ नहीं।

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## संकेतक

- प्रमाणपत्र का सीरियल नंबर: `0EB3C78F7B29D03CD31F438240EAFF3B`
- सर्विस: `PcAppStoreSRV`
- फ़ोल्डर: `C:\Program Files (x86)\PCAppStore`

SHA-256, बिल्ड `fa.2050g`:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

हर आइटम के स्रोत के साथ पूरी सूची: [`iocs/iocs.csv`](iocs/iocs.csv)

## सत्यापन

- संक्रमित कंप्यूटर पर केवल-जाँच मोड में लाइव रन: सभी घटक मिले, कुछ नहीं बदला — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- उसी कंप्यूटर पर लाइव हटाना, फिर केवल-जाँच मोड में दोबारा स्कैन: कोई निशान नहीं मिला, एग्ज़िट कोड 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- YARA नियम: 5 में से 5 असली फ़ाइलें पकड़ीं; 517 साफ़ फ़ाइलों पर 0 गलत अलार्म।
- एंड-टू-एंड टेस्ट: 48 में से 48 सफल।

पूरा विवरण: [README.md](README.md)

## हम क्या दावा नहीं करते

- प्रोग्राम के फ़ोल्डर में मौजूद `History` और `Login Data` फ़ाइलें उसके अपने अंदरूनी ब्राउज़र (WebView2) की हैं। इसका कोई सबूत नहीं कि यह आपके ब्राउज़र का डेटा पढ़ता है।
- `AutoUpdater.exe` डाउनलोड, फ़ाइल लिखने और प्रोसेस चलाने के फ़ंक्शन इम्पोर्ट करता है। यह फ़ाइल में मौजूद क्षमता है, देखा गया व्यवहार नहीं।
- 9 में से 3 डोमेन केवल सार्वजनिक रिपोर्टों (OSINT) से लिए गए हैं: हमें ये न इन फ़ाइलों में मिले, न संक्रमित कंप्यूटर पर।

## अस्वीकरण

रक्षात्मक टूल, जैसा है वैसा, बिना किसी वारंटी के उपलब्ध। कोड की समीक्षा करें और पहले केवल-जाँच मोड चलाएँ।

लाइसेंस: MIT — [LICENSE](LICENSE)
