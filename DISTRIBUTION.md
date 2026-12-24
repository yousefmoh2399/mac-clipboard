# نشر ClipVault مجانًا — Distribution notes

## الوضع الحالي
- الكود كامل وجاهز للبناء على أي Mac بـ`./build.sh`.
- التوقيع في `build.sh` توقيع محلي (ad-hoc) يكفي للتشغيل على جهازك وأجهزة من يبنيه بنفسه.

## لو عايز توزع ملف .app جاهز للناس (من غير ما يبنوه)
macOS بيحذر من التطبيقات غير الموثّقة (Gatekeeper). عشان التوزيع الاحترافي:
1. اشترك في Apple Developer Program (99$/سنة) — دي التكلفة الوحيدة المحتملة، والأداة نفسها تفضل مجانية.
2. وقّع بشهادة Developer ID:
   `codesign --force --options runtime --sign "Developer ID Application: NAME (TEAMID)" ClipVault.app`
3. وثّق (notarize) بـ`xcrun notarytool submit` ثم `xcrun stapler staple`.
4. وزّع كـ`.dmg` أو zip على GitHub Releases مثلًا، مع صفحة تعريفية بسيطة ولقطات.

## بديل مجاني بالكامل من غير اشتراك
انشر الكود على GitHub (MIT) وخلي الناس تبنيه بـ`./build.sh --install`، أو وزّع الـ.app بتوقيع ad-hoc مع شرح خطوة «Open Anyway» من إعدادات الخصوصية — شغال لكنه أقل احترافية.

## أفكار نمو (اختيارية)
- صفحة هبوط بسيطة + فيديو 20 ثانية يوضح ⌘⇧V.
- نشر على Product Hunt ومجتمعات Mac.
- لاحقًا: مزامنة iCloud اختيارية، مقتطفات (snippets)، OCR للصور — كلها إضافات لا تمس خفة الأساس.
