> 🌐 **Dil / Language:** [English](../gpo/rdp-session-time-limits.md) | **Türkçe**

# GPO Rehberi: Uzak Masaüstü (RDP) Oturum Zaman Sınırları

## 1. Güvenlik Gerekçesi

Yöneticiler veya kullanıcılar bir Uzak Masaüstü (`mstsc`) penceresini oturumu kapatmak (**Sign out / Oturumu kapat**) yerine sağ üstteki **`X`** düğmesiyle kapattıklarında, Windows varsayılan olarak bu oturumu süresiz biçimde **`Disconnected` (`Disc`)** (bağlantısı kesilmiş) durumunda bırakır.

Bu durum üç önemli operasyonel ve güvenlik riski doğurur:
1. **Bellekte Kimlik Bilgisi (Credential) Maruziyeti:** Ayrıcalıklı oturumlar (ör. Domain Admins, Server Operators) günler veya haftalar boyunca `lsass.exe` belleğinde yüklü kalır; bu da kimlik bilgisi dökümü (credential dumping) saldırılarının etki alanını genişletir (MITRE ATT&CK **T1003.001**).
2. **Sürekli Ayrıcalıklı Oturum Açma Gürültüsü:** Bağlantısı kesilmiş oturumlar içindeki arka plan işlemleri (`explorer.exe`, senkronizasyon istemcileri, iç içe RDP istemcileri) Domain Controller'lara karşı periyodik olarak Kerberos biletlerini ve GPO/SMB bağlantılarını yeniler. Bu da SIEM platformlarında gereksiz **Event ID 4672** (*Special privileges assigned to new logon*) alarmlarına yol açar.
3. **Kaynak Tüketimi:** Sahipsiz kalmış masaüstü oturumları sunucu RAM ve CPU kaynaklarını gereksiz yere tüketir.

Active Directory Group Policy üzerinden **RDP Oturum Zaman Sınırları (Session Time Limits)** zorunlu kılındığında, bağlantısı kesilmiş oturumların belirli bir süre içinde (önerilen: **60 dakika**) otomatik olarak kapatılması (logoff) sağlanır.

---

## 2. Adım Adım Group Policy Yapılandırması (GPMC)

Aşağıdaki adımları bir Domain Controller üzerinde veya **Group Policy Management Console (`gpmc.msc`)** kurulu bir yönetim iş istasyonunda uygulayın:

### Adım 1: GPO Oluşturma ve Bağlama (Link)
1. **`gpmc.msc`** konsolunu açın.
2. Üye sunucularınızın bulunduğu Organizational Unit (OU) altına gidin (ör. `OU=Servers,DC=corp,DC=example`).
   > **En İyi Uygulama (Best Practice):** Kullanıcıların bilinçli olarak uzun süreli bağlantısı kesilmiş oturumlar bırakabildiği özel RDS/Terminal Server çiftliklerini değerlendirmeden, agresif oturum zaman aşımlarını doğrudan kök etki alanına (`Default Domain Policy`) bağlamayın. Öncelikle özel bir **Servers OU** hedefleyin.
3. Hedef OU'ya sağ tıklayın → **Create a GPO in this domain, and Link it here...**
4. GPO'ya anlaşılır bir ad verin, örneğin: `SEC-SRV-RDP-Session-Timeouts`.
5. Yeni GPO'ya sağ tıklayın → **Edit...**

### Adım 2: Oturum Zaman Sınırlarını Yapılandırma
Aşağıdaki yola gidin:

```text
Computer Configuration
 └── Policies
      └── Administrative Templates
           └── Windows Components
                └── Remote Desktop Services
                     └── Remote Desktop Session Host
                          └── Session Time Limits
```

Aşağıdaki ilkeleri yapılandırın:

| İlke Adı (Policy Name) | Önerilen Durum | Önerilen Değer | Etki |
| :--- | :--- | :--- | :--- |
| **Set time limit for disconnected sessions** | **Enabled** | **`1 hour`** (60 dk) | `Disconnected` durumunda bırakılan tüm oturumları 60 dakika sonra otomatik olarak sonlandırır (`logoff`). |
| **End session when time limits are reached** | **Enabled** | *(Enabled)* | Zaman sınırına ulaşıldığında oturumun yalnızca bağlantısının kesilmesi yerine tamamen **kapatılmasını (logoff)** sağlayarak bellek ve token'ları temizler. |
| **Set time limit for active but idle Remote Desktop Services sessions** *(İsteğe bağlı)* | **Enabled** | **`2 hours`** | 2 saat boyunca işlem yapılmayan boşta (idle) RDP oturumlarını `Disconnected` durumuna geçirir (ve 1 saat sonra tamamen kapatır). |

### Adım 3: İlkeyi Hedef Sunuculara Uygulama
Group Policy ayarları varsayılan olarak ~90 dakikada bir (rastgele sapma ile) otomatik yenilenir. Hedef bir sunucuda hemen uygulamak için yönetici (elevated) PowerShell/CMD açıp şu komutu çalıştırın:

```powershell
gpupdate /force
```

> **Not:** İlke uygulanmadan *önce* zaten bağlantısı kesilmiş olan mevcut oturumlar için, `query user` çıktısını kontrol ettikten sonra tek seferlik manuel `logoff <SessionID>` gerekebilir.

---

## 3. Arka Plandaki Kayıt Defteri (Registry) Anahtarları

GPO başarıyla uygulandığında Windows aşağıdaki ilke değerlerini şu anahtar altına yazar:

`HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services`

| Kayıt Defteri Değeri | Tür | Değer (Hex / Dec) | Anlamı |
| :--- | :--- | :--- | :--- |
| `MaxDisconnectionTime` | `REG_DWORD` | `3600000` (ms) | 60 dakika (`60 * 60 * 1000`) |
| `fResetBroken` | `REG_DWORD` | `1` | Zaman sınırına ulaşıldığında oturumu sonlandır (logoff) |
| `MaxIdleTime` | `REG_DWORD` | `7200000` (ms) | *(İsteğe bağlı)* 2 saat boşta kalma zaman aşımı (`120 * 60 * 1000`) |

---

## 4. Doğrulama

### Seçenek A: Otomatik Denetim Betiği (Audit Script)
Depoda yer alan doğrulama betiğini herhangi bir hedef sunucuda çalıştırın:

```powershell
.\scripts\Verify-RdpSessionPolicy.ps1
```

### Seçenek B: Manuel PowerShell Kontrolü
```powershell
Get-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services" |
    Select-Object MaxDisconnectionTime, MaxIdleTime, fResetBroken
```

60 dakikalık bağlantısı kesilmiş oturum zaman aşımı için beklenen çıktı:
```text
MaxDisconnectionTime MaxIdleTime fResetBroken
-------------------- ----------- ------------
             3600000                        1
```

Ayarı hangi GPO'nun uyguladığını doğrulamak için:
```powershell
gpresult /r /scope computer
```

---

## 5. Referanslar

- Microsoft Learn — [Session Time Limits Group Policy Settings](https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/rds-roles)
- CIS Benchmark for Microsoft Windows Server — *Remote Desktop Session Host / Session Time Limits*
- MITRE ATT&CK — [T1003.001: OS Credential Dumping: LSASS Memory](https://attack.mitre.org/techniques/T1003/001/)
