> 🌐 **Dil / Language:** [English](README.md) | **Türkçe**

# Active Directory Güvenlik ve Group Policy Sıkılaştırma (Hardening)

Kurumsal Windows Server ortamları için üreticiden bağımsız, evrensel **Active Directory (AD) Group Policy (GPO)** sıkılaştırma rehberleri, operasyonel kılavuzlar ve PowerShell doğrulama betikleri.

## Bu Depo Neden Var?

Varsayılan Windows Server yapılandırmaları sıklıkla kritik güvenlik açıkları bırakır—örneğin Uzak Masaüstü (RDP) oturumlarının süresiz olarak bağlantısı kesilmiş (`Disc`) durumda kalması ve ayrıcalıklı Kerberos TGT ile NTLM kimlik bilgilerinin günlerce veya haftalarca `lsass.exe` belleğinde tutulması gibi. Bu depo, herhangi bir Active Directory etki alanında uygulanabilecek temiz, tekrarlanabilir, en az ayrıcalık (least-privilege) odaklı GPO temelleri ve doğrulama betikleri sunar.

## İçindekiler

| Kategori | Belge / Betik | Amaç |
| :--- | :--- | :--- |
| **GPO Rehberi (TR)** | [gpo-tr/rdp-session-time-limits.md](gpo-tr/rdp-session-time-limits.md) | Active Directory GPO ile bağlantısı kesilmiş ve boşta kalan RDP oturumları için otomatik oturum kapatma (logoff) zorunlu kılma |
| **GPO Rehberi (EN)** | [gpo/rdp-session-time-limits.md](gpo/rdp-session-time-limits.md) | Aynı rehberin İngilizce sürümü |
| **GPO Rehberi (TR)** | [gpo-tr/password-expiration-policy.md](gpo-tr/password-expiration-policy.md) | Default Domain Policy veya Fine-Grained Password Policy (FGPP) ile 45 günde bir otomatik parola değiştirme zorunluluğu |
| **GPO Rehberi (EN)** | [gpo/password-expiration-policy.md](gpo/password-expiration-policy.md) | 45 günlük parola değiştirme rehberinin İngilizce sürümü |
| **GPO Rehberi (TR)** | [gpo-tr/desktop-wallpaper-policy.md](gpo-tr/desktop-wallpaper-policy.md) | Domaindeki tüm Windows istemcilerde ortak kurumsal duvar kağıdı uygulama (çevrimdışı uyumlu yerel kopyalama ile) |
| **GPO Rehberi (EN)** | [gpo/desktop-wallpaper-policy.md](gpo/desktop-wallpaper-policy.md) | Kurumsal masaüstü duvar kağıdı rehberinin İngilizce sürümü |
| **Betik Rehberi (TR / EN)** | [scripts/README.tr.md](scripts/README.tr.md) · [scripts/README.md](scripts/README.md) | Tüm PowerShell betiklerinin açıklamaları, gereksinimleri ve kullanım örnekleri |
| **PowerShell (Uygulama)** | [scripts/Set-RdpSessionTimeout.ps1](scripts/Set-RdpSessionTimeout.ps1) | Terminal Services zaman aşımı ilke anahtarlarını yapılandırmak için yerel/tekil (standalone) yedek betik |
| **PowerShell (Denetim)** | [scripts/Verify-RdpSessionPolicy.ps1](scripts/Verify-RdpSessionPolicy.ps1) | Uygulanan GPO kayıt defteri değerlerini doğrulayan ve eski bağlantısı kesilmiş oturumları tespit eden salt okunur denetim betiği |
| **PowerShell (Uygulama)** | [scripts/Set-PasswordExpirationPolicy.ps1](scripts/Set-PasswordExpirationPolicy.ps1) | 45 günlük parola değiştirme politikasını domain genelinde veya FGPP (PSO) ile uygulayan betik |
| **PowerShell (Denetim)** | [scripts/Verify-PasswordExpirationPolicy.ps1](scripts/Verify-PasswordExpirationPolicy.ps1) | Domain/FGPP parola politikalarını, `PasswordNeverExpires` hesaplarını ve süresi yaklaşan kullanıcıları denetleyen salt okunur betik |
| **PowerShell (Uygulama)** | [scripts/Set-DesktopWallpaperPolicy.ps1](scripts/Set-DesktopWallpaperPolicy.ps1) | Kurumsal duvar kağıdını yerel diske kopyalayıp Desktop Wallpaper ilke anahtarlarını uygulayan betik |
| **PowerShell (Denetim)** | [scripts/Verify-DesktopWallpaperPolicy.ps1](scripts/Verify-DesktopWallpaperPolicy.ps1) | Desktop Wallpaper GPO kayıt defteri değerlerini ve görsel dosyasına erişimi kontrol eden salt okunur betik |

## Hızlı Başlangıç

1. Adım adım GPO rehberini okuyun: [gpo-tr/rdp-session-time-limits.md](gpo-tr/rdp-session-time-limits.md)
2. GPO'yu oluşturun ve hedef **Servers OU** altına bağlayın (farklı SLA geçerliyse çok kullanıcılı RDS/VDI çiftliklerini hariç tutun).
3. Hedef sunucularda ilke güncellemesini zorlayın:
   ```powershell
   gpupdate /force
   ```
4. İlkenin uygulandığını doğrulayın:
   ```powershell
   .\scripts\Verify-RdpSessionPolicy.ps1
   ```

## Lisans

MIT Lisansı — ayrıntılar için [LICENSE](LICENSE) dosyasına bakın.
