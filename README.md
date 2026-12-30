# PowerShell Configuration

إعدادات PowerShell شخصية لنظام Windows، تهدف إلى تجهيز بيئة عمل موحّدة واستعادتها بسهولة على جهاز جديد.

يعتمد المشروع على ملف Profile مقسّم إلى ملفات إعداد مستقلة، مع ثيم Gruvbox لـ [Oh My Posh](https://ohmyposh.dev/) وسكربت تثبيت رئيسي ينفّذ الإعدادات تلقائيًا.

## المزايا

- إعداد PowerShell Profile وتحميل الإعدادات تلقائيًا.
- إعداد **PSReadLine** للإكمال التنبؤي وعرض الاقتراحات.
- تحميل وحدتَي **modern-unix-win** و**Terminal-Icons**.
- أوامر عرض الملفات عبر **eza**: `ls` و`ll` و`la` و`lt` و`lta`.
- ربط **Oh My Posh** بملف ثيم Gruvbox المحفوظ داخل المستودع.
- تحميل إعدادات إكمال أوامر Chocolatey عند وجوده.
- تثبيت البرامج الناقصة عبر **winget**.
- تنزيل وتثبيت النسخة المحمولة ZIP من [InalTerm](https://github.com/gelenmedya/inalterm) بعد التحقق من بصمة SHA-256، دون تشغيل مثبت Setup.
- ضبط خط InalTerm الافتراضي على `MesloLGL Nerd Font Mono` لعرض رموز Oh My Posh.

## المتطلبات

- Windows 10 أو Windows 11.
- PowerShell 7 (يفضّل تشغيل الأوامر في `pwsh`).
- Git.
- Windows Package Manager (`winget`) لتثبيت البرامج تلقائيًا.
- اتصال بالإنترنت أثناء الاستنساخ والتثبيت.

> **ملاحظة:** يجب أن يكون Git وwinget متاحين من نافذة PowerShell. يأتي Broot حاليًا ضمن وحدة `modern-unix-win` ولا يُثبّت كحزمة مستقلة بواسطة هذا المشروع.

## التثبيت على جهاز جديد

### 1. استنساخ المستودع

افتح PowerShell ونفّذ:

```powershell
Set-Location $HOME

git clone https://github.com/waso99/PowerShell-Config.git

Set-Location .\PowerShell-Config
```

### 2. تشغيل المثبّت الرئيسي

نفّذ:

```powershell
.\Install.ps1
```

يقوم المثبّت بالخطوات التالية:

1. تثبيت البرامج الخارجية غير المتاحة على الجهاز عبر winget.
2. تثبيت وحدات PowerShell المطلوبة.
3. إنشاء مجلد Profile عند الحاجة.
4. أخذ نسخة احتياطية مؤرخة من Profile ومجلدات الإعدادات والثيمات الموجودة.
5. نشر ملف Profile ومجلدَي `Settings` و`Themes` إلى مسار PowerShell الحالي.

بعد اكتمال التثبيت، أغلق نافذة PowerShell وافتح نافذة جديدة لتطبيق الإعدادات.

> شغّل المثبّت من داخل مجلد المستودع. يُفضّل استخدام PowerShell 7 حتى تُنشر الإعدادات في مسار Profile الخاص به.

## خيارات المثبّت

يمكن تخطي تثبيت البرامج أو الوحدات عند الحاجة:

**نشر الإعدادات فقط**، دون تثبيت البرامج والوحدات:

```powershell
.\Install.ps1 -SkipApps -SkipModules
```

**تثبيت البرامج فقط مع نشر الإعدادات:**

```powershell
.\Install.ps1 -SkipModules
```

**تثبيت الوحدات فقط مع نشر الإعدادات:**

```powershell
.\Install.ps1 -SkipApps
```

## البرامج التي يجهزها المشروع

يتحقق `Install-Apps.ps1` من توفر الأوامر قبل تثبيت البرامج. البرامج التي يحاول تجهيزها هي:

| البرنامج | معرّف winget |
|---|---|
| Git | `Git.Git` |
| Oh My Posh | `JanDeDobbeleer.OhMyPosh` |
| eza | `eza-community.eza` |

ينزّل السكربت أحدث إصدار محمول من InalTerm بصيغة ZIP إلى مجلد مؤقت، ثم يتحقق من بصمة SHA-256 المنشورة ضمن بيانات إصدار GitHub قبل فك الضغط أو تثبيت أي ملف. بعد نجاح التحقق، يثبت الملفات في:

```text
%LOCALAPPDATA%\Programs\InalTerm
```

يحتوي الإصدار المحمول على `inalterm.exe` وملفات ConPTY المطلوبة بجواره. لا يشغّل السكربت التطبيق تلقائيًا، ولا يستخدم ملف `Setup.exe`. النسخة المحمولة لا تحدّث نفسها تلقائيًا؛ أعد تشغيل `Install-Apps.ps1` للحصول على أحدث إصدار.

**تنبيه أمني بشأن InalTerm:** أبلغ Windows Defender سابقًا عن مثبت Setup وصنّفه تهديدًا من فئة Trojan بدرجة خطورة Severe. أشار مطوّر المشروع في [Issue #27](https://github.com/gelenmedya/inalterm/issues/27) إلى أن المثبت غير موقّع رقميًا، وأن نسخة ZIP المحمولة أو البناء من المصدر يتجنبان هذا المثبت. لا يثبت ذلك وحده سلامة كل إصدار؛ لذلك يتحقق السكربت من بصمة SHA-256 المنشورة قبل استخدام أرشيف ZIP، ولا يتجاوز Windows Defender أو يضيف استثناءات له.

يضبط السكربت أيضًا `font_family = "MesloLGL Nerd Font Mono"` في `%APPDATA%\\inalterm\\settings.toml`، مع الحفاظ على بقية الإعدادات. يتحقق من وجود الخط في Windows ويعرض تحذيرًا إذا لم يكن مثبتًا؛ لا ينزّل ملفات الخط تلقائيًا. ثبّت ملفات TTF الخاصة بهذا الخط ثم أعد تشغيل InalTerm لتظهر رموز Oh My Posh بصورة صحيحة.

لا يثبّت السكربت Broot بصورة مستقلة؛ إذ يوفره إصدار وحدة `modern-unix-win` المستخدمة في هذا الإعداد.

## وحدات PowerShell

يقوم `Install-Modules.ps1` بتثبيت الوحدات التالية ضمن نطاق المستخدم (`CurrentUser`):

| الوحدة | الغرض |
|---|---|
| `modern-unix-win` | أدوات Unix حديثة على Windows، ومنها Broot |
| `Terminal-Icons` | إظهار أيقونات للملفات والمجلدات |

## بنية المستودع

```text
PowerShell-Config/
├── Install.ps1
├── Install-Apps.ps1
├── Install-Modules.ps1
├── Microsoft.PowerShell_profile.ps1
├── Settings/
│   ├── Modules.ps1
│   ├── PSReadLine.ps1
│   ├── Aliases.ps1
│   ├── Chocolatey.ps1
│   └── Theme.ps1
├── Themes/
│   └── gruvbox.omp.json
└── README.md
```

### وظيفة الملفات

- **Install.ps1**: المثبّت الرئيسي؛ يشغّل مثبّت البرامج والوحدات ثم ينشر ملفات الإعدادات.
- **Install-Apps.ps1**: تثبيت البرامج الخارجية وتنزيل نسخة InalTerm المحمولة بعد التحقق من SHA-256.
- **Install-Modules.ps1**: تثبيت وحدات PowerShell المطلوبة.
- **Microsoft.PowerShell_profile.ps1**: ملف بدء PowerShell، ويحمّل ملفات الإعدادات من مجلد `Settings`.
- **Settings/Modules.ps1**: تحميل الوحدات المثبتة.
- **Settings/PSReadLine.ps1**: إعداد PSReadLine.
- **Settings/Aliases.ps1**: الأسماء المختصرة ووظائف eza.
- **Settings/Chocolatey.ps1**: تحميل ملف إكمال أوامر Chocolatey عند توفره.
- **Settings/Theme.ps1**: ألوان PowerShell وتهيئة Oh My Posh.
- **Themes/gruvbox.omp.json**: ملف ثيم Gruvbox المستخدم مع Oh My Posh.

## النسخ الاحتياطي والاستعادة

قبل نشر الإعدادات، ينشئ `Install.ps1` نسخة احتياطية عند وجود إعدادات سابقة. تحفظ النسخ في:

```text
%USERPROFILE%\Documents\PowerShell\PowerShell-Config-Backup\
```

ينشئ كل تشغيل مجلدًا باسم التاريخ والوقت، ويحتفظ بنسخة من Profile ومجلدات `Settings` و`Themes` الموجودة.

لاستعادة إعداد سابق، انسخ الملفات المطلوبة من مجلد النسخة الاحتياطية إلى مجلد Profile الخاص بإصدار PowerShell الذي تستخدمه.

> ينشر المثبّت ملفات المستودع إلى Profile الحالي، ويستبدل مجلدَي `Settings` و`Themes` الموجودين بعد أخذ نسخة احتياطية منهما. تأكد من حفظ أي تعديلات شخصية داخل هذين المجلدين قبل إعادة النشر.

## تحديث الإعدادات

لتحديث نسخة المستودع المحلية:

```powershell
Set-Location "$HOME\PowerShell-Config"

git pull

.\Install.ps1 -SkipApps -SkipModules
```

ثم أعد تشغيل PowerShell.

## التحقق من التثبيت

بعد فتح نافذة PowerShell جديدة، يمكنك التحقق من الأوامر والإعدادات:

```powershell
$PROFILE
Test-Path $PROFILE

Get-Command ls,ll,la,lt,lta
Get-Command oh-my-posh
Get-Module modern-unix-win, Terminal-Icons, PSReadLine

oh-my-posh version
```

## ملاحظات

- يستخدم المثبّت مسار Profile الذي تعرضه قيمة `$PROFILE` في جلسة PowerShell الحالية؛ لذلك شغّله من الإصدار الذي تريد إعداد Profile له.
- يقوم `Install-Apps.ps1` بتجاوز تثبيت التطبيق إذا وجد الأمر التنفيذي متاحًا بالفعل. إذا ثُبّت برنامج حديثًا ولم يظهر في الجلسة الحالية، افتح نافذة PowerShell جديدة ثم أعد تشغيل المثبّت عند الحاجة.
- يحفظ المستودع ثيم Oh My Posh، لكنه لا يصدّر تلقائيًا إعدادات InalTerm الخاصة بالبرنامج أو إعدادات الخطوط والخطوط الرمزية (Nerd Fonts).

## الترخيص

راجع ملف الترخيص في المستودع إن وُجد.
