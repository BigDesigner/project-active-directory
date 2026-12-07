> 🌐 **Dil / Language:** [English](README.md) | **Türkçe**

# PowerShell Betikleri

Bu depodaki Active Directory GPO sıkılaştırma politikalarını uygulamak ve denetlemek için hazırlanmış, işletim sistemi dilinden bağımsız PowerShell betikleri.

## Betik Envanteri

| Betik | Tür | Gereksinimler | Ne İşe Yarar? |
| :--- | :--- | :--- | :--- |
| [Set-RdpSessionTimeout.ps1](Set-RdpSessionTimeout.ps1) | Uygulama | Yerel Yönetici (Administrator) | Bağlantısı kesilmiş (varsayılan 60 dk) ve isteğe bağlı boşta kalan RDP oturumları için yerel Terminal Services (`HKLM`) kayıt defteri anahtarlarını yapılandırır. Tekil sunucular veya GPO öncesi testler için uygundur. |
| [Verify-RdpSessionPolicy.ps1](Verify-RdpSessionPolicy.ps1) | Denetim (Salt Okunur) | Standart / Yönetici | Uygulanan Terminal Services zaman aşımı kayıt defteri değerlerini kontrol eder ve `query user` ile mevcut aktif/bağlantısı kesilmiş oturumları listeler. |
| [Set-PasswordExpirationPolicy.ps1](Set-PasswordExpirationPolicy.ps1) | Uygulama | Domain Admin + RSAT (`ActiveDirectory` modülü) | 45 günlük parola değiştirme politikasını tüm domain için (`-Scope Domain`) veya belirli bir güvenlik grubu için Fine-Grained Password Policy (`-Scope FGPP`) olarak yapılandırır. `-WhatIf` destekler. |
| [Verify-PasswordExpirationPolicy.ps1](Verify-PasswordExpirationPolicy.ps1) | Denetim (Salt Okunur) | RSAT (`ActiveDirectory` modülü) veya `net accounts` | Varsayılan Domain Parola Politikasını ve FGPP (PSO) kayıtlarını denetler, `PasswordNeverExpires` işaretli aktif hesapları raporlar ve süresi yaklaşan parolaları listeler. |
| [Set-DesktopWallpaperPolicy.ps1](Set-DesktopWallpaperPolicy.ps1) | Uygulama | Standart Kullanıcı (`C:\ProgramData` için Yönetici) | Kurumsal duvar kağıdını isteğe bağlı olarak yerel diske kopyalar ve `HKCU` Desktop Wallpaper ilke anahtarlarını (`Wallpaper`, `WallpaperStyle`, `NoChangingWallPaper`) yapılandırır. `-WhatIf` destekler. |
| [Verify-DesktopWallpaperPolicy.ps1](Verify-DesktopWallpaperPolicy.ps1) | Denetim (Salt Okunur) | Standart Kullanıcı | `HKCU` Desktop Wallpaper GPO kayıt defteri değerlerini kontrol eder ve yapılandırılan görsel dosyasına mevcut oturumdan erişilebildiğini doğrular. |

---

## Kullanım Örnekleri

### 1. RDP Oturum Zaman Sınırları
```powershell
# Kayıt defterinde değişiklik yapmadan önizleme
.\Set-RdpSessionTimeout.ps1 -DisconnectedMinutes 60 -IdleMinutes 120 -WhatIf

# 60 dakikalık bağlantısı kesilmiş oturum zaman aşımını uygula
.\Set-RdpSessionTimeout.ps1 -DisconnectedMinutes 60

# Uygulanan politikayı ve mevcut oturumları denetle
.\Verify-RdpSessionPolicy.ps1
```

### 2. 45 Günlük Parola Değiştirme Politikası
```powershell
# Domain geneli 45 günlük politika değişikliğini önizle
.\Set-PasswordExpirationPolicy.ps1 -Scope Domain -MaxPasswordAgeDays 45 -WhatIf

# Domain geneli 45 günlük politikayı uygula
.\Set-PasswordExpirationPolicy.ps1 -Scope Domain -MaxPasswordAgeDays 45

# 45 günlük politikayı yalnızca belirli bir AD güvenlik grubuna uygula (FGPP / PSO)
.\Set-PasswordExpirationPolicy.ps1 -Scope FGPP -PolicyName "PSO-45Day-Password-Policy" -TargetGroup "GRP-45Day-PasswordPolicy"

# Politikaları, süresi dolmayan hesapları ve 14 gün içinde süresi dolacak parolaları denetle
.\Verify-PasswordExpirationPolicy.ps1 -ExpiringWithinDays 14
```

### 3. Kurumsal Masaüstü Duvar Kağıdı Politikası
```powershell
# Değişiklikleri uygulamadan önizle
.\Set-DesktopWallpaperPolicy.ps1 -SourcePath "\\corp.example\NETLOGON\Wallpapers\corporate-wallpaper.jpg" -PreventChange -WhatIf

# Görseli C:\ProgramData\Corporate\wallpaper.jpg konumuna kopyala, Fill stiliyle uygula ve kullanıcı değişimini kilitle
.\Set-DesktopWallpaperPolicy.ps1 -SourcePath "\\corp.example\NETLOGON\Wallpapers\corporate-wallpaper.jpg" -Style Fill -PreventChange

# Uygulanan duvar kağıdı GPO anahtarlarını ve dosya erişimini denetle
.\Verify-DesktopWallpaperPolicy.ps1
```

---

## Güvenlik Notları

- Tüm **Uygulama (`Set-*`)** betikleri `-WhatIf` parametresini destekler; değişiklikleri uygulamadan önce güvenle önizleyebilirsiniz.
- Tüm **Denetim (`Verify-*`)** betikleri tamamen **salt okunurdur (read-only)**; sistemde veya Active Directory'de hiçbir değişiklik yapmaz.
- Betikler dil bağımsız Registry yolları, `.NET` rolleri ve AD cmdlet'leri kullandığı için İngilizce, Türkçe veya diğer dildeki Windows Server sürümlerinde sorunsuz çalışır.
