> 🌐 **Dil / Language:** [English](../gpo/desktop-wallpaper-policy.md) | **Türkçe**

# GPO Rehberi: Kurumsal Masaüstü Duvar Kağıdı (Desktop Wallpaper) Politikası

## 1. Operasyonel ve Güvenlik Gerekçesi

Domain'e dahil tüm Windows istemcilerde standart bir **Masaüstü Duvar Kağıdı (Desktop Wallpaper)** uygulamak; kurumsal kimlik bütünlüğü sağlar, yönetilen cihazların/ortamların görsel olarak ayırt edilmesini kolaylaştırır ve gerekirse BT destek bilgilerinin veya kullanım kurallarının masaüstünde görünür olmasını sağlar.

Temel mimari noktalar:
1. **Çevrimdışı ve Uzak Dizüstü Bilgisayar Güvenilirliği:** Duvar kağıdı GPO'sunda doğrudan ağ paylaşımı (`\\domain\NETLOGON\wallpaper.jpg`) göstermek, dizüstü bilgisayarlar VPN bağlanmadan çevrimdışı oturum açtığında **siyah ekran (boş duvar kağıdı)** sorununa yol açar. Önerilen kurumsal yöntem, görseli **Group Policy Preferences (Files)** ile **yerel diske kopyalayıp** politikada yerel yolu göstermektir.
2. **Ekran Oranı Uyumluluğu:** Modern cihaz parklarında 16:9, 16:10 ve geniş ekranlar bir arada bulunur. **`Fill` (Doldur)** stili, görseli bozmadan veya siyah kenarlık bırakmadan tüm çözünürlüklere uyarlar.
3. **Kullanıcı Değişikliğini Engelleme:** Politikayı **Prevent changing desktop background** ayarıyla birleştirmek, kullanıcıların kurumsal duvar kağıdını değiştirmesini engeller.

---

## 2. Adım Adım Group Policy Yapılandırması (GPMC)

Aşağıdaki adımları bir Domain Controller üzerinde veya **Group Policy Management Console (`gpmc.msc`)** kurulu yönetim iş istasyonunda uygulayın:

### Adım 1: Duvar Kağıdı Görselini NETLOGON / SYSVOL Altına Koyma
1. Yüksek çözünürlüklü bir **`.jpg`** görseli hazırlayın (önerilen: `1920x1080` veya `3840x2160`, `< 2 MB`).
   > **İpucu:** Tüm Windows 10/11 sürümlerinde ve GPO önbelleklemesinde en yüksek uyumluluk için `.png` yerine **`.jpg`** tercih edin.
2. Görseli tüm Domain Controller'lara otomatik replike olması için domain'in `NETLOGON` paylaşımına kopyalayın:
   `\\<domain-adiniz>\NETLOGON\Wallpapers\corporate-wallpaper.jpg`
   *(Varsayılan olarak `Authenticated Users` okuma iznine sahiptir.)*

### Adım 2: GPO Oluşturma ve Bağlama (Link)
1. **`gpmc.msc`** konsolunu açın.
2. Hedef **Users OU** (veya tüm domain kullanıcıları için Domain kökü) üzerine sağ tıklayın → **Create a GPO in this domain, and Link it here...**
3. GPO'ya anlaşılır bir ad verin, örneğin: `USR-CLI-Corporate-Desktop-Wallpaper`.
4. Yeni GPO'ya sağ tıklayın → **Edit...**

> **Sadece İstemci Bilgisayarları Hedefleme (Sunucuları Hariç Tutma):** `Desktop Wallpaper` bir **User Configuration** ayarıdır. Duvar kağıdının yalnızca **istemci bilgisayarlarda (Workstations)** uygulanmasını ve sunucuları etkilememesini istiyorsanız, GPO'yu **Workstations OU** altına bağlayın ve şu ayarı **Enabled (`Merge`)** yapın:
> `Computer Configuration → Policies → Administrative Templates → System → Group Policy → Configure user Group Policy loopback processing mode`.

### Adım 3: Görseli GPP Files ile Yerel Diske Kopyalama *(Önerilen)*
Uzak/çevrimdışı dizüstü bilgisayarlarda siyah arka plan oluşmaması için görseli istemcinin yerel diskine dağıtın:

```text
Computer Configuration
 └── Preferences
      └── Windows Settings
           └── Files
```

1. **Files** üzerine sağ tıklayın → **New → File**.
2. Aşağıdaki alanları doldurun:
   - **Action:** `Update` (görseli değiştireceğinizde `Replace`)
   - **Source file(s):** `\\<domain-adiniz>\NETLOGON\Wallpapers\corporate-wallpaper.jpg`
   - **Destination File:** `C:\ProgramData\Corporate\wallpaper.jpg`

### Adım 4: Desktop Wallpaper İlkesini Yapılandırma
Aşağıdaki yola gidin:

```text
User Configuration
 └── Policies
      └── Administrative Templates
           └── Desktop
                └── Desktop
```

**Desktop Wallpaper** ilkesini yapılandırın:

| Ayar | Önerilen Değer | Etki |
| :--- | :--- | :--- |
| **Desktop Wallpaper** | **Enabled** | Belirtilen masaüstü arka plan görselini zorunlu kılar. |
| **Wallpaper Name** | `C:\ProgramData\Corporate\wallpaper.jpg` | Adım 3'te yerele kopyalanan yol *(yalnızca sürekli LAN'a bağlı masaüstü PC'lerde doğrudan UNC yolu `\\<domain>\NETLOGON\Wallpapers\corporate-wallpaper.jpg` de kullanılabilir)*. |
| **Wallpaper Style** | **`Fill`** | Görseli oranını bozmadan her monitör çözünürlüğünü dolduracak şekilde ölçekler. |

### Adım 5: Kullanıcıların Duvar Kağıdını Değiştirmesini Engelleme *(İsteğe Bağlı)*
Aşağıdaki yola gidin:

```text
User Configuration
 └── Policies
      └── Administrative Templates
           └── Control Panel
                └── Personalization
```

| İlke Adı (Policy Name) | Önerilen Durum | Etki |
| :--- | :--- | :--- |
| **Prevent changing desktop background** | **Enabled** | Windows Kişiselleştirme (Personalization) ekranında duvar kağıdı değişimini kilitler. |

### Adım 6: İlkeyi Hedef İstemcilerde Uygulama
İstemci bilgisayarda şu komutu çalıştırın:

```powershell
gpupdate /force
```

> **Not:** Masaüstü duvar kağıdı GPO değişiklikleri bir sonraki **Oturumu Kapat / Aç (Sign out / Sign in)** işleminde (veya `explorer.exe` yeniden başlatıldığında) aktif olur.

---

## 3. Arka Plandaki Kayıt Defteri (Registry) Anahtarları

GPO kullanıcı oturumuna uygulandığında Windows aşağıdaki değerleri kullanıcı kayıt defteri (`HKCU`) altına yazar:

### Duvar Kağıdı İlkesi (`HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System`)
| Kayıt Defteri Değeri | Tür | Değer | Anlamı |
| :--- | :--- | :--- | :--- |
| `Wallpaper` | `REG_SZ` | `C:\ProgramData\Corporate\wallpaper.jpg` | Zorunlu kılınan duvar kağıdı görselinin tam yolu |
| `WallpaperStyle` | `REG_SZ` | `10` | `10` = Fill, `6` = Fit, `2` = Stretch, `0` = Center, `22` = Span |

### Değişikliği Engelleme (`HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop`)
| Kayıt Defteri Değeri | Tür | Değer | Anlamı |
| :--- | :--- | :--- | :--- |
| `NoChangingWallPaper` | `REG_DWORD` | `1` | Kullanıcıların masaüstü arka planını değiştirmesini engeller |

---

## 4. Doğrulama

### Seçenek A: Otomatik Denetim Betiği (Audit Script)
Depoda yer alan doğrulama betiğini hedef kullanıcı oturumunda çalıştırın:

```powershell
.\scripts\Verify-DesktopWallpaperPolicy.ps1
```

### Seçenek B: Manuel PowerShell Kontrolü
```powershell
Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System" -ErrorAction SilentlyContinue |
    Select-Object Wallpaper, WallpaperStyle

Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop" -ErrorAction SilentlyContinue |
    Select-Object NoChangingWallPaper
```

Beklenen çıktı:
```text
Wallpaper                               WallpaperStyle
---------                               --------------
C:\ProgramData\Corporate\wallpaper.jpg  10

NoChangingWallPaper
-------------------
                  1
```

Ayarı hangi GPO'nun uyguladığını doğrulamak için:
```powershell
gpresult /r /scope user
```

---

## 5. Referanslar

- Microsoft Learn — [Desktop Wallpaper Group Policy Setting](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-personalization)
- Microsoft Learn — [Group Policy Loopback Processing Mode](https://learn.microsoft.com/en-us/troubleshoot/windows-server/group-policy/loopback-processing-of-group-policy)
- Microsoft Learn — [Configure a File Item (Group Policy Preferences)](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/dn789186(v=ws.11))
