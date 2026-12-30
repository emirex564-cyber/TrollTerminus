# TrollTerminus (IPA: TrollTerminus-unsigned.ipa)

iPhone 11 · iOS 27.2.1 (24B156) için **Terminus kernel RW + PPL bypass** tabanlı jailbreak uygulaması.
Zenmine/Dopamine tabanlıdır; **TrollStore Lite fork'u** ile birleştirilmiştir.

## Özellikler
- **Jailbreak butonu = "Install TrollStore"**: butona basınca exploit (Terminus) + bootstrap kurulur.
- **Select Store**: Sileo/Zebra kaldırıldı; tek seçenek **TrollStore Lite** (fork).
- Jailbreak tamamlanınca TrollStore Lite **/var/jb/Applications/TrollStoreLite.app** altına otomatik kurulur,
  uicache ile System olarak kayıt edilir, **silinemez** (IsDeletable=NO + /var/jb yolu).
- **TrollStore Lite fork** (kaynak: TrollStoreLite-Fork/):
  - ldid gömülü, jb.pmap_cs.custom_trust=PMAP_CS_APP_STORE ile ad-hoc imza → iOS 27 pmap_cs uyumlu.
  - **Entitlement Manager**: uygulama menüsü → "Entitlement Manager": yetkileri görüntüle,
    özel entitlement ekle/sil (get-task-allow, platform-application, no-sandbox, tcc, ...),
    "Apply & Re-sign Now" ile anında yeniden imzala + kaydı yenile.
  - Kurulumda **Install (System)** / **Install as User** seçenekleri.
  - Her IPA'yı kurabilir (TrollStore Lite ile aynı yetenekler).
- **Troll face** ikonu/başlığı, yeşil tema (Zenmine/Dopamine markası kaldırıldı).
- Profil: iPhone12,1-24B156.json + kernelcache/sptm/txm (24B156), scripts/verify_profiles.py.

## Derleme (bulut Linux)
    bash scripts/derle.sh          # TrollTerminus IPA'sını (incremental) derler -> dist/TrollTerminus-unsigned.ipa
    bash scripts/build_trollstorelite.sh   # TrollStore Lite fork -> Embedded/TrollStoreLite.app

## Kurulum (telefon)
1. TrollTerminus-unsigned.ipa'yı LCSign ile imzala, eski Zenmine/TrollTerminus'u silip kur.
2. Uygulamayı aç → **Install TrollStore** → "Select Store" ekranında **TrollStore Lite**'ı seç → devam et.
3. Jailbreak bitince TrollStore Lite ana ekrana gelir (silinemez). Onunla istediğin IPA'yı kur;
   uygulama menüsünden **Entitlement Manager**, **Switch to User/System Registration** kullanılabilir.

## v1.1 (Installer update)
- Uygulama adı: **TrollTerminus Installer (Trollstore Lite)**. Ana ekran yeniden tasarlandı (durum kartı, kutucuk menü, yeşil gradyan buton).
- **Ayarlar ekranı yeniden yazıldı**: iOS 27'de çalışmayan özel Preferences.framework tabanlı liste kaldırıldı; artık native UIKit ayarlar ekranı (exploit seçimi, tweak/JIT/iDownload/jetsam, aksiyonlar, tema, boot logo, kaynak kodu).
- **"Ortam Başlatılıyor" takılması düzeltildi**: launchd hook enjeksiyonu artık adım adım loglanıyor, jbctl/opainject/launchdhook bekleme adımları zaman aşımına sahip ve bir kez otomatik yeniden deneniyor; hata olursa takılmak yerine opainject çıktısıyla birlikte hata ekranı gösteriliyor.
- BaseBin (jbctl, opainject, launchdhook, boomerang, libjailbreak...) doğrulanmış upstream zenmine v1.0.5 Xcode derlemesiyle değiştirildi (arm64e ABI v2).
- Credits ekranı da native UIKit'e taşındı; güncelleme kontrolü kendi deposuna yönlendirildi.
