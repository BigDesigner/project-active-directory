> 🌐 **Dil / Language:** [English](../gpo/password-expiration-policy.md) | **Türkçe**

# GPO Rehberi: 45 Günde Bir Otomatik Parola Değiştirme Politikası

## 1. Güvenlik Gerekçesi

Active Directory ortamında **45 günlük maksimum parola yaşı (Maximum password age)** zorunlu kılmak, kullanıcı parolalarının öngörülebilir aralıklarla yenilenmesini sağlar ve fark edilmeden ele geçirilmiş parola hash'lerinin veya düz metin kimlik bilgilerinin istismar süresini sınırlar.

Bu kontrol üç temel operasyonel ve uyumluluk gereksinimini karşılar:
1. **Kimlik Bilgisi Maruziyet Süresinin Azaltılması:** Çalınan veya sızdırılan parolaların geçerli kalma süresini kısıtlar (MITRE ATT&CK **T1078 — Valid Accounts** ve **T1110 — Brute Force**).
2. **Yasal ve Denetim Uyumluluğu:** **ISO 27001**, **PCI-DSS** ve **KVKK** teknik tedbir denetimlerinde sıkça aranan periyodik parola yenileme gereksinimlerini karşılar.
3. **Eski Parolaya Dönüşün Engellenmesi:** **Minimum password age** ve **Enforce password history** ayarlarıyla birlikte kullanıldığında, kullanıcıların parolayı art arda değiştirip tekrar eski parolalarına dönmesini önler.

> **Modern Güvenlik Notu (NIST SP 800-63B):** Tüm hesaplarda güçlü **MFA (Çok Faktörlü Doğrulama)** ve sızdırılmış parola kontrolü uygulanan ortamlarda NIST SP 800-63B, tahmin edilebilir parola kalıplarına yol açabileceği için keyfi sık parola değişimini önermez. 45 günlük parola değişim politikasını uyumluluk gereksinimleri, MFA bulunmayan/eski sistemler veya ayrıcalıklı hesap katmanları için uygulayın ve mutlaka güçlü uzunluk/geçmiş kurallarıyla destekleyin.

---

## 2. Adım Adım Yapılandırma

> **Kritik Active Directory Kuralı:** Group Policy içindeki **Account Policies** (Password Policy) ayarları, yalnızca **Etki Alanı Köküne (Domain Root)** bağlı bir GPO'da (varsayılan olarak `Default Domain Policy`) yapılandırıldığında Active Directory domain kullanıcılarına uygulanır. Bir alt OU'ya bağlanan Password Policy GPO'su domain kullanıcılarını **etkilemez**; yalnızca o OU'daki bilgisayarların *yerel (local)* hesaplarını etkiler.
>
> - 45 günlük kuralı **tüm domain kullanıcılarına** uygulamak için **Yöntem A (`Default Domain Policy` / GPMC)** kullanın.
> - 45 günlük kuralı yalnızca **belirli gruplara veya kullanıcılara** (ör. yöneticiler veya pilot grup) uygulamak için **Yöntem B (Fine-Grained Password Policy / FGPP)** kullanın.

---

### Yöntem A: GPMC ile Tüm Domain İçin Yapılandırma (`Default Domain Policy`)

Aşağıdaki adımları bir Domain Controller üzerinde veya **Group Policy Management Console (`gpmc.msc`)** kurulu yönetim iş istasyonunda uygulayın:

#### Adım 1: Default Domain Policy'yi Açma
1. **`gpmc.msc`** konsolunu açın.
2. Forest ve domain yapınızı genişletin (ör. `corp.example`).
3. **`Default Domain Policy`** üzerine sağ tıklayın → **Edit...**

#### Adım 2: Parola Politikasını (Password Policy) Yapılandırma
Aşağıdaki yola gidin:

```text
Computer Configuration
 └── Policies
      └── Windows Settings
           └── Security Settings
                └── Account Policies
                     └── Password Policy
```

Aşağıdaki ilkeleri yapılandırın:

| İlke Adı (Policy Name) | Önerilen Değer | Etki |
| :--- | :--- | :--- |
| **Maximum password age** | **`45 days`** | Kullanıcıları her 45 günde bir parolalarını otomatik olarak değiştirmeye zorlar. |
| **Minimum password age** | **`1 day`** | Kullanıcıların parola geçmişini aşmak için aynı gün içinde art arda parola değiştirmesini engeller. |
| **Enforce password history** | **`24 passwords remembered`** | Son 24 parolanın tekrar kullanılmasını engeller. |
| **Minimum password length** | **`14 characters`** | Güçlü parola/parola cümlesi uzunluğunu zorunlu kılar (CIS Benchmark). |
| **Password must meet complexity requirements** | **`Enabled`** | Büyük harf, küçük harf, rakam ve özel karakterlerden en az 3 kategoriyi zorunlu kılar. |
| **Store passwords using reversible encryption** | **`Disabled`** | Parolaların geri döndürülebilir biçimde saklanmasını engeller. |

#### Adım 3: Süre Dolmadan Önce Hatırlatma Uyarısı *(Önerilen)*
Kullanıcıların 45. gün gelmeden önce önceden uyarılması için şu yola gidin:

```text
Computer Configuration
 └── Policies
      └── Windows Settings
           └── Security Settings
                └── Local Policies
                     └── Security Options
```

| İlke Adı (Policy Name) | Önerilen Değer | Etki |
| :--- | :--- | :--- |
| **Interactive logon: Prompt user to change password before expiration** | **`7 days`** *(veya `14 days`)* | 45 günlük süre dolmadan 7 gün önce oturum açma sırasında kullanıcıya hatırlatma gösterir (varsayılan 5 gündür). |

#### Adım 4: İlke Güncellemesini Uygulama
Domain Controller ve üye makinelerde şu komutu çalıştırın:

```powershell
gpupdate /force
```

---

### Yöntem B: Fine-Grained Password Policy (FGPP) ile Grup Bazlı 45 Günlük Politika

45 günlük parola değişim zorunluluğunu tüm domain'i etkilemeden yalnızca belirli AD güvenlik gruplarına (ör. `GRP-Admins` veya `GRP-45Day-PasswordPolicy`) uygulamak için **FGPP (Password Settings Objects — PSO)** kullanın.

#### Seçenek 1: PowerShell (Önerilen)
Domain Admin yetkisiyle bir Domain Controller (veya RSAT kurulu makine) üzerinde çalıştırın:

```powershell
New-ADFineGrainedPasswordPolicy `
    -Name "PSO-45Day-Password-Policy" `
    -Precedence 10 `
    -MaxPasswordAge "45.00:00:00" `
    -MinPasswordAge "1.00:00:00" `
    -PasswordHistoryCount 24 `
    -MinPasswordLength 14 `
    -ComplexityEnabled $true `
    -ReversibleEncryptionEnabled $false `
    -LockoutThreshold 5 `
    -LockoutDuration "00:30:00" `
    -LockoutObservationWindow "00:30:00"

# PSO'yu hedef güvenlik grubuna ata
Add-ADFineGrainedPasswordPolicySubject `
    -Identity "PSO-45Day-Password-Policy" `
    -Subjects "GRP-45Day-PasswordPolicy"
```

#### Seçenek 2: Active Directory Administrative Center (`dsac.exe`)
1. **`dsac.exe`** aracını açın.
2. **`<Domain>` → `System` → `Password Settings Container`** yoluna gidin.
3. **New → Password Settings** seçeneğine tıklayın.
4. **Name** (`PSO-45Day-Password-Policy`), **Precedence** (`10`) ve **User must change password after (days):** **`45`** değerlerini girin.
5. **Directly Applies To** bölümünden hedef güvenlik gruplarını veya kullanıcıları ekleyip **OK** ile kaydedin.

> **Operasyonel Uyarı (Servis Hesapları):** 45 günlük parola süresini domain genelinde devreye almadan önce tüm servis hesaplarını envanterden geçirin. Uygun servisleri **Group Managed Service Accounts (gMSA)** yapısına taşıyın ki 45. günde kritik servisler kesintiye uğramasın.

---

## 3. Arka Plandaki Active Directory Öznitelikleri (Attributes)

Standart Registry tabanlı GPO'lardan farklı olarak Domain Parola Politikaları doğrudan Active Directory'deki **Domain kök nesnesi** üzerinde (FGPP için ise `CN=Password Settings Container,CN=System` altında) saklanır:

| İlke Ayarı | Domain Özniteliği (Varsayılan Politika) | FGPP Özniteliği (PSO) | 45 Gün İçin Değer |
| :--- | :--- | :--- | :--- |
| **Maximum password age** | `maxPwdAge` | `msDS-MaximumPasswordAge` | `-38880000000000` (100-ns aralığı = 45 gün) |
| **Minimum password age** | `minPwdAge` | `msDS-MinimumPasswordAge` | `-864000000000` (100-ns aralığı = 1 gün) |
| **Password history** | `pwdHistoryLength` | `msDS-PasswordHistoryLength` | `24` |
| **Minimum password length** | `minPwdLength` | `msDS-MinimumPasswordLength` | `14` |
| **Süre dolum uyarısı** | Registry: `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\PasswordExpiryWarning` (`REG_DWORD`) | — | `7` (gün) |

---

## 4. Doğrulama

### Seçenek A: Otomatik Denetim Betiği (Audit Script)
Depoda yer alan doğrulama betiğini bir Domain Controller veya RSAT kurulu iş istasyonunda çalıştırın:

```powershell
.\scripts\Verify-PasswordExpirationPolicy.ps1
```

Önümüzdeki 14 gün içinde süresi dolacak hesapları listelemek için:
```powershell
.\scripts\Verify-PasswordExpirationPolicy.ps1 -ExpiringWithinDays 14
```

### Seçenek B: Varsayılan Domain Parola Politikasını Kontrol Etme (PowerShell)
```powershell
Get-ADDefaultDomainPasswordPolicy |
    Select-Object MaxPasswordAge, MinPasswordAge, PasswordHistoryCount, MinPasswordLength, ComplexityEnabled
```

Beklenen çıktı:
```text
MaxPasswordAge       : 45.00:00:00
MinPasswordAge       : 1.00:00:00
PasswordHistoryCount : 24
MinPasswordLength    : 14
ComplexityEnabled    : True
```

### Seçenek C: Hızlı Yerleşik Komut (RSAT Gerektirmez)
```powershell
net accounts /domain
```
Çıktıda **`Maximum password age (days): 45`** satırının göründüğünü doğrulayın.

### Seçenek D: Belirli Bir Kullanıcı İçin Etkin Politikayı Doğrulama (FGPP Kontrolü)
```powershell
Get-ADUserResultantPasswordPolicy -Identity "kullanici_adi" |
    Select-Object Name, Precedence, MaxPasswordAge, MinPasswordLength
```

### Seçenek E: Kullanıcıların Parola Bitiş Tarihlerini Listeleme
```powershell
Get-ADUser -Filter { Enabled -eq $true -and PasswordNeverExpires -eq $false } `
    -Properties PasswordLastSet, "msDS-UserPasswordExpiryTimeComputed" |
    Select-Object SamAccountName, PasswordLastSet, @{
        Name       = "ExpiryDate"
        Expression = { [datetime]::FromFileTime($_."msDS-UserPasswordExpiryTimeComputed") }
    } | Sort-Object ExpiryDate | Format-Table -AutoSize
```

---

## 5. Referanslar

- Microsoft Learn — [Maximum password age (Windows Security Policy)](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/security-policy-settings/maximum-password-age)
- Microsoft Learn — [AD DS Fine-Grained Password and Account Lockout Policy](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/get-started/adac/introduction-to-active-directory-administrative-center-enhancements--level-100-#fine_grained_pswd_policy_mgmt)
- CIS Benchmark for Microsoft Windows Server — *Account Policies / Password Policy*
- MITRE ATT&CK — [T1078: Valid Accounts](https://attack.mitre.org/techniques/T1078/)
