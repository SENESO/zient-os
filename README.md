# Zient OS 🚀

نظام تشغيل حديث مبني على **Pop!_OS 24.04 LTS** مصمم ليجمع بين **بساطة Windows وجمال وسلاسة macOS وقوة Linux** — **بدون أي تعقيد أو أوامر ترمنال** للاستخدام اليومي.

> A modern, zero-terminal operating system based on **Pop!_OS 24.04 LTS**, combining Windows familiarity & app compatibility, macOS-grade polish, and Linux performance.

---

## المميزات الأساسية (Core Pillars)

1. **واجهة تجمع Windows و macOS (`Zient Shell`)**: مبنية على **COSMIC** (Rust + Wayland) مع دعم كامل للغتين **العربية (RTL)** والإنجليزية.
2. **تشغيل برامج وألعاب ويندوز (`Zient Bridge`)**:
   - دبل كليك على أي ملف `.exe` أو `.msi` لفتح معالج تنصيب رسومي تلقائي.
   - عزل تلقائي لكل تطبيق (**Isolated Prefix**) مع تثبيت الاعتماديات (`VC++`, `.NET`, الخطوط).
   - دعم كامل للألعاب عبر **Proton-GE + DXVK + VKD3D + GameMode** مع **Steam** و **Heroic Games Launcher**.
   - **فحص توافق صادق قبل التثبيت**: يخبرك إن كان البرنامج يعمل مباشرة أو بطبقة التوافق أو يحتاج Windows VM (مثل ألعاب Kernel Anti-Cheat).
3. **مثبّت رسومي شبيه بـ Windows (`Zient Setup`)**:
   - اختيار بارتشن معين للتنصيب، **Create / Delete / Format** (`ext4`, `btrfs`, `FAT32`, `NTFS`).
   - اكتشاف تلقائي لنظام **Windows** ودعم **Dual Boot** آمن عبر **EFI + GRUB (`os-prober`)**.
4. **تجربة بدون ترمنال (`Zero-Terminal UX`)**:
   - متجر موحد (`Flatpak` + `.deb` + `AppImage` + وصفات ويندوز).
   - نقاط استعادة تلقائية (**Timeshift / Btrfs Snapshots**) قبل كل تحديث.

---

## هيكل المشروع (Repository Layout)

```text
Zient/
├── branding/        # الهوية البصرية، os-release، وثيم المثبّت
├── build/           # سكربتات بناء ملف Zient.iso من Pop!_OS وقائمة الحزم
├── zient-bridge/    # محرك تشغيل برامج وألعاب ويندوز (.exe / .msi) مع معالج رسومي
├── zient-setup/     # إعدادات مثبّت Calamares والبارتشنات والـ Dual Boot الآمن
├── zient-defaults/  # إعدادات ما بعد التثبيت، First-Boot، GRUB، ونقاط الاستعادة
├── docs/            # المعمارية الهندسية الكاملة
└── .github/         # GitHub Actions لبناء الـ ISO واختبار الكود تلقائياً
```

---

## البدء السريع (Quick Start)

### 1. اختبار `zient-bridge` محلياً (Windows أو Linux)
```bash
python -m unittest discover -s zient-bridge/tests -v
python -m zient_bridge.cli check "setup.exe"
```
(مع إضافة `PYTHONPATH=zient-bridge`.)

### 2. بناء ملف `Zient OS .iso`
بما إن بناء ملف `.iso` لنظام Linux يحتاج بيئة Ubuntu/Debian:
- **الطريقة الأسهل (سحابية)**: ارفع المشروع على **GitHub** وشغّل Workflow الموجود في `.github/workflows/build-zient-iso.yml`.
- **الطريقة المحلية (Ubuntu / WSL2)**:
  ```bash
  sudo bash build/build-iso.sh /path/to/pop-os_24.04_amd64.iso out/zient-os-24.04-amd64.iso
  ```

---

## المعمارية الهندسية
راجع التفاصيل الكاملة في [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).
