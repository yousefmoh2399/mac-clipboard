# نشر ClipVault على GitHub — أوامر نسخ/لصق

استبدل `YOUR-USERNAME` باسم حسابك على GitHub في كل الأوامر والملفات
(ابحث عن `OWNER` في README.md وSources/ClipVault/Settings.swift واستبدله).

## الطريق أ — بأداة GitHub CLI (الأسرع)
ثبّت الأداة مرة واحدة: https://cli.github.com ثم:

```bash
gh auth login
cd mac-clipboard
git init -b main
git add .
git commit -m "ClipVault 1.1.0 — clipboard history for Mac"
gh repo create ClipVault --public --source=. --remote=origin --push \
  --description "Clipboard history for Mac — simple, native, free. One click to copy and paste, ⌘⇧V like Windows+V."
git tag v1.1.0
git push origin v1.1.0
```

آخر أمرين بيطلقوا workflow الإصدار: GitHub بيبني التطبيق على Mac حقيقي
وينشئ Release فيه `ClipVault.dmg` و`ClipVault-macOS.zip` جاهزين للتنزيل.
رابط التنزيل للناس: `https://github.com/YOUR-USERNAME/ClipVault/releases`

## الطريق ب — من موقع GitHub (من غير أدوات)
1. افتح https://github.com/new واعمل Repository اسمه `ClipVault`، Public،
   من غير README أو .gitignore (موجودين في المشروع).
2. على جهازك:
```bash
cd mac-clipboard
git init -b main
git add .
git commit -m "ClipVault 1.1.0 — clipboard history for Mac"
git remote add origin https://github.com/YOUR-USERNAME/ClipVault.git
git push -u origin main
git tag v1.1.0
git push origin v1.1.0
```

## بعد النشر (لمسة احترافية)
- في صفحة الريبو: About → أضف الوصف والمواضيع:
  `macos`, `clipboard`, `swift`, `menu-bar`, `productivity`, `swiftui`
- فعّل Discussions لو حابب، وثبّت أول Release.
- أي إصدار جديد بعد كده: حدّث CHANGELOG والنسخة، ثم
  `git tag v1.2.0 && git push origin v1.2.0` والباقي تلقائي.
- ملحوظة: النسخة غير موثقة من Apple (notarization تحتاج حساب مطور
  99$/سنة)، فأول تشغيل عند الناس: كليك يمين → Open. موضّح في README.
