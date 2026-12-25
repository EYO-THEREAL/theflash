@echo off
set "TF=%~f0"
start "" powershell -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -Command "iex ((Get-Content -LiteralPath $env:TF -Raw -Encoding UTF8) -split ('#P'+'S#'),2)[1]"
exit /b
#PS#
trap { $h = "$_`r`nID: $($_.FullyQualifiedErrorId)`r`nSatır: $($_.InvocationInfo.ScriptLineNumber)`r`n$($_.InvocationInfo.Line)"; Set-Content (Join-Path ([Environment]::GetFolderPath('Desktop')) 'TheFlash-hata.txt') $h -Encoding UTF8; Add-Type -AssemblyName System.Windows.Forms; [void][Windows.Forms.MessageBox]::Show($h,'TheFlash hata'); break }
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$dir = Join-Path $env:APPDATA 'TheFlash'
New-Item -ItemType Directory -Force $dir | Out-Null
$notlar = Join-Path $dir 'notlar.txt'
$bilgi = Join-Path $dir 'bilgi.json'
$ogrenilen = @{}
if (Test-Path $bilgi) {
  (Get-Content $bilgi -Raw -Encoding UTF8 | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $ogrenilen[$_.Name] = $_.Value }
}

Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -match "P'\+'S#" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 800

function Sade($s) {
  $s = $s.ToLower([Globalization.CultureInfo]'tr-TR').Trim().TrimEnd('?','!','.')
  $s -replace 'ç','c' -replace 'ğ','g' -replace 'ı','i' -replace 'ö','o' -replace 'ş','s' -replace 'ü','u'
}

$script:uygulamalar = Get-StartApps
function Uygulama($ad) {
  $ad = ($ad -replace "['’]\w*", '' -replace '\b(uygulamasini|uygulamayi|uygulamasi|programini)\b','').Trim()
  if ($ad.Length -lt 3) { return $false }
  $liste = Get-StartApps
  $duz = { (Sade $_.Name) -replace '\s','' }
  $a = $ad -replace '\s',''
  foreach ($aday in $a, ($a -replace '(yi|yu|i|u)$','')) {
    if ($aday.Length -lt 3) { continue }
    $u = $liste | Where-Object { (& $duz) -eq $aday } | Select-Object -First 1
    if (-not $u) { $u = $liste | Where-Object { (& $duz).Contains($aday) } | Sort-Object { $_.Name.Length } | Select-Object -First 1 }
    if ($u) { Start-Process explorer.exe "shell:AppsFolder\$($u.AppID)"; return $true }
  }
  return $false
}

Add-Type -TypeDefinition @"
using System; using System.Text; using System.Runtime.InteropServices;
public static class Pencere {
  delegate bool P(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  public static string Baslik() { var s = new StringBuilder(300); GetWindowText(GetForegroundWindow(), s, 300); return s.ToString(); }
  public static bool Kucuk() {
    bool k = false;
    EnumWindows((h, l) => { var s = new StringBuilder(300); GetWindowText(h, s, 300);
      if (s.ToString() == "TheFlash" && IsIconic(h)) { k = true; return false; } return true; }, IntPtr.Zero);
    return k;
  }
  [StructLayout(LayoutKind.Sequential)] struct LI { public uint s; public uint t; }
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LI l);
  public static uint SonGiris() { LI l = new LI(); l.s = 8; GetLastInputInfo(ref l); return l.t; }
  public static uint Bos() { return unchecked((uint)Environment.TickCount - SonGiris()); }
  public static IntPtr On() { return GetForegroundWindow(); }
  public static bool Ac(string ara) {
    IntPtr bulunan = IntPtr.Zero;
    EnumWindows((h, l) => { var s = new StringBuilder(300); GetWindowText(h, s, 300);
      if (IsWindowVisible(h) && s.ToString().IndexOf(ara, StringComparison.OrdinalIgnoreCase) >= 0 && !s.ToString().StartsWith("TheFlash")) { bulunan = h; return false; } return true; }, IntPtr.Zero);
    if (bulunan == IntPtr.Zero) return false;
    if (IsIconic(bulunan)) ShowWindow(bulunan, 9);
    keybd_event(0x12, 0, 0, UIntPtr.Zero); SetForegroundWindow(bulunan); keybd_event(0x12, 0, 2, UIntPtr.Zero);
    System.Threading.Thread.Sleep(900);
    return GetForegroundWindow() == bulunan;
  }
}
"@

$script:hedef = $null
function SekmeBul($ad) {
  if ([Pencere]::Ac($ad)) { return $true }
  $kabuk = New-Object -ComObject WScript.Shell
  foreach ($tarayici in 'Google Chrome', 'Edge', 'Firefox') {
    if (-not [Pencere]::Ac($tarayici)) { continue }
    for ($n = 0; $n -lt 20; $n++) {
      if ([Pencere]::Baslik().ToLower().Contains($ad.ToLower())) { return $true }
      $kabuk.SendKeys('^{TAB}'); Start-Sleep -Milliseconds 250
    }
  }
  return $false
}
function Yaz($hedef, $metin) {
  if ($hedef -match '^chat ?gpt$') {
    [void][Windows.Forms.MessageBox]::Show((New-Object Windows.Forms.Form -Property @{TopMost=$true}), "ChatGPT'ye kapalı.", 'TheFlash uyarı')
    return "ChatGPT'ye kapalı."
  }
  if (-not (SekmeBul $hedef)) {
    $adresler = @{gemini='https://gemini.google.com'; chatgpt='https://chatgpt.com'; whatsapp='https://web.whatsapp.com'; gmail='https://mail.google.com'; discord='https://discord.com/app'; instagram='https://instagram.com'; claude='https://claude.ai/new'; google='https://google.com'; youtube='https://youtube.com'; copilot='https://copilot.microsoft.com'; deepseek='https://chat.deepseek.com'; grok='https://grok.com'; perplexity='https://www.perplexity.ai'}
    if ($hedef -eq 'whatsapp' -and (Test-Path 'Registry::HKEY_CLASSES_ROOT\whatsapp')) { Start-Process 'whatsapp:' }
    if ((Test-Path 'Registry::HKEY_CLASSES_ROOT\whatsapp') -and $hedef -eq 'whatsapp' -or (Uygulama $hedef)) {
      Start-Sleep 5
      if (-not [Pencere]::Ac($hedef)) { return "$hedef açıldı. Sohbeti seçip tekrar söyle." }
    } else {
    if (-not $adresler[$hedef]) { return "'$hedef' sekmesini bulamadım." }
    Start-Process $adresler[$hedef]; Start-Sleep 8
    if (-not [Pencere]::Ac($hedef)) { return "$hedef açıldı ama öne getiremedim. Bir daha söyle." }
    }
  }
  if ([Pencere]::Baslik() -match 'şifre|parola|password|sign in|giriş yap|oturum aç') { return 'Şifre ya da giriş sayfasına dokunmuyorum.' }
  if ([Windows.Automation.AutomationElement]::FocusedElement.Current.IsPassword) { return 'Şifre kutusuna yazmıyorum.' }
  $script:hedef = $hedef
  Set-Clipboard $metin; $kabuk = New-Object -ComObject WScript.Shell
  $kabuk.SendKeys('^v'); Start-Sleep -Milliseconds 900; $kabuk.SendKeys('~')
  return "$hedef sekmesine gönderdim."
}

Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
Add-Type -Namespace TF -Name Fare -MemberDefinition '[DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);'
function Onceki { if (-not [Pencere]::Baslik().StartsWith('TheFlash')) { return }; (New-Object -ComObject WScript.Shell).SendKeys('%{TAB}'); Start-Sleep -Milliseconds 700 }
function Tikla($tur) {
  $asagi, $yukari = if ("$tur" -match 'sag') { 8, 16 } else { 2, 4 }
  $kez = if ("$tur" -match 'cift') { 2 } else { 1 }
  1..$kez | ForEach-Object { [TF.Fare]::mouse_event($asagi,0,0,0,[UIntPtr]::Zero); [TF.Fare]::mouse_event($yukari,0,0,0,[UIntPtr]::Zero) }
}
$esler = @{
  'paylas'='share'; 'begen'='like','begendim'; 'abone ol'='subscribe'; 'yorum'='comment'; 'ara'='search'; 'gonder'='send','submit'
  'indir'='download'; 'kaydet'='save'; 'kapat'='close'; 'geri'='back'; 'ileri'='next'; 'menu'='daha fazla','more','guide'
  'ayarlar'='settings'; 'profil'='hesap','account','avatar'; 'yukle'='upload','olustur','create'; 'giris yap'='sign in','oturum ac'
}
function ElemanBul($adlar) {
  $kok = [Windows.Automation.AutomationElement]::FromHandle([Pencere]::On())
  foreach ($deneme in 1, 2) {
    $hepsi = @($kok.FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition) | Where-Object { -not $_.Current.IsOffscreen -and $_.Current.BoundingRectangle.Width -gt 0 } | ForEach-Object {
      [pscustomobject]@{ E=$_; Ad=(Sade "$($_.Current.Name)"); Diger=(Sade "$($_.Current.HelpText) $($_.Current.AutomationId)")
        Dugme=($_.Current.ControlType.ProgrammaticName -match 'Button|Link|MenuItem|TabItem') } })
    foreach ($a in $adlar) {
      $u = $hepsi | Where-Object { $_.Ad -eq $a -or $_.Ad.Contains($a) -or $_.Diger.Contains($a) } |
        Sort-Object @{e={-not $_.Dugme}}, @{e={$_.Ad -ne $a}}, @{e={$_.Ad.Length}} | Select-Object -First 1
      if ($u) { return $u }
    }
    Start-Sleep -Milliseconds 800   # tarayıcı düğme listesini geç hazırlayabilir
  }
}
function Bas($u) {
  $r = $u.E.Current.BoundingRectangle
  [Windows.Forms.Cursor]::Position = New-Object Drawing.Point([int]($r.X + $r.Width/2), [int]($r.Y + $r.Height/2))
  Tikla ''
}
function AdaTikla($ad) {
  Onceki
  if ([Pencere]::Baslik() -match 'şifre|parola|password') { return 'Şifre ekranına dokunmuyorum.' }
  $a = Sade $ad
  $u = ElemanBul (@($a) + @($esler[$a] | Where-Object { $_ }))
  if (-not $u) { return "'$ad' adını bulamadım. " + (Numaralar) }
  if ($u.Ad -match '\b(sil|satin al|ode|kaldir|delete|buy|pay)\b' -and -not (Sor "'$($u.E.Current.Name)' tıklansın mı?")) { return 'Tıklamadım.' }
  Bas $u; return "'$($u.E.Current.Name)' tıklandı."
}
function CikisYap {
  Onceki
  if (-not (Sor 'Bu siteden çıkış yapılsın mı?')) { return 'Vazgeçildi.' }
  Start-Sleep -Milliseconds 500
  $cikis = 'cikis yap', 'oturumu kapat', 'oturumu kapatin', 'sign out', 'log out', 'logout', 'cikis'
  $u = ElemanBul $cikis
  if (-not $u) {
    $menu = ElemanBul @('google hesabi', 'hesap menusu', 'account menu', 'avatar', 'profil', 'hesabim', 'account')
    if ($menu) { Bas $menu; Start-Sleep 2; $u = ElemanBul $cikis }
  }
  if (-not $u) { return 'Çıkış düğmesini bulamadım. Profil menüsünü açıp tekrar "çıkış yap" de.' }
  Bas $u; return 'Çıkış düğmesine tıkladım.'
}

Add-Type -Namespace TF -Name Dpi -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();'
function AlanSec {
  $null = [TF.Dpi]::SetProcessDPIAware()
  $f = New-Object Windows.Forms.Form -Property @{Text='TheFlash alan'; FormBorderStyle='None'; StartPosition='Manual'; Bounds=[Windows.Forms.SystemInformation]::VirtualScreen; BackColor='Black'; Opacity=0.35; TopMost=$true; Cursor=[Windows.Forms.Cursors]::Cross; KeyPreview=$true}
  $kutu = New-Object Windows.Forms.Panel -Property @{BackColor='White'; Visible=$false; Enabled=$false}
  $f.Controls.Add($kutu); $script:ilk = $null; $script:alan = $null
  $f.Add_KeyDown({ if ($_.KeyCode -eq 'Escape') { $this.Close() } })
  $f.Add_MouseDown({ $script:ilk = $_.Location; $kutu.Visible = $true })
  $f.Add_MouseMove({
    if ($script:ilk) { $kutu.SetBounds([Math]::Min($script:ilk.X, $_.X), [Math]::Min($script:ilk.Y, $_.Y), [Math]::Abs($_.X - $script:ilk.X), [Math]::Abs($_.Y - $script:ilk.Y)) }
  })
  $f.Add_MouseUp({ $script:alan = New-Object Drawing.Rectangle($this.PointToScreen($kutu.Location), $kutu.Size); $this.Close() })
  [void]$f.ShowDialog(); $f.Dispose()
  return $script:alan
}
function EkranGoster($kime) {
  if (-not (Sor "Ekranına bakabilir miyim?`r`nSadece senin seçtiğin alan $kime sekmesine gönderilecek.")) { return 'Tamam, bakmıyorum.' }
  $a = AlanSec
  if (-not $a -or $a.Width -lt 10 -or $a.Height -lt 10) { return 'Alan seçilmedi.' }
  Start-Sleep -Milliseconds 300
  $resim = New-Object Drawing.Bitmap($a.Width, $a.Height)
  $g = [Drawing.Graphics]::FromImage($resim); $g.CopyFromScreen($a.Location, [Drawing.Point]::Empty, $a.Size); $g.Dispose()
  if (-not (Sor "Seçtiğin alan $kime sekmesine gönderilsin mi? Şifre ya da özel bilgi görünmediğinden emin ol.")) { $resim.Dispose(); return 'Göndermedim.' }
  if (-not (SekmeBul $kime)) { $resim.Dispose(); return "Önce $kime sekmesini aç." }
  [Windows.Forms.Clipboard]::SetImage($resim); $resim.Dispose()
  (New-Object -ComObject WScript.Shell).SendKeys('^v'); Start-Sleep 4
  return (Yaz $kime 'Ekranımın bu kısmına bakıp bana yardım eder misin?')
}

function Gor($resim) {
  if ($script:secim -ne 'ollama') { return 'Canlı izleme için Ollama modu gerekli.' }
  $hazirG = Join-Path $dir 'hazir-gorme'
  if (-not (Test-Path $hazirG)) {
    if (-not (Sor 'Ekranı anlayabilmem için gemma3:4b modeli indirilecek (yaklaşık 3 GB). İndirilsin mi?')) { return 'Görme modeli indirilmedi.' }
    $i = Start-Process (Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe') 'pull gemma3:4b' -Wait -PassThru
    if ($i.ExitCode -ne 0) { return 'Model indirilemedi.' }
    Set-Content $hazirG 'ok'
  }
  $govde = @{model='gemma3:4b'; stream=$false; keep_alive='10m'; options=@{num_predict=80; temperature=0.1}; prompt='Bu bir bilgisayar ekranı. Yalnızca açıkça gördüğün şeyi Türkçe, kısa ve düzgün tek cümleyle söyle. Tahmin yürütme, emin değilsen net göremiyorum de. Şifre ve kişisel bilgileri okuma.'; images=@($resim)} | ConvertTo-Json -Depth 4
  try {
    $r = Invoke-WebRequest 'http://localhost:11434/api/generate' -Method Post -UseBasicParsing -TimeoutSec 180 -Body ([Text.Encoding]::UTF8.GetBytes($govde))
    return ([Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json).response
  } catch { return "Ekrana bakamadım: $($_.Exception.Message)" }
}

function Uydur($kime) {
  $hazir = "Merhaba! Ben TheFlash, bir masaüstü asistanıyım. Bugün nasılsın?", 'Selam! Ben TheFlash. Bana ilginç bir bilgi söyler misin?', 'Merhaba, ben TheFlash. Sence iyi bir asistan nasıl olmalı?'
  if ($script:secim -ne 'ollama') { return Get-Random $hazir }
  try {
    $govde = @{model=$script:model; stream=$false; options=@{num_predict=60; temperature=1}; messages=@(@{role='user'; content="Sen TheFlash adlı bir asistansın. $kime adlı yapay zekaya göndermek için kısa, kibar, Türkçe tek bir mesaj yaz. Sadece mesajı yaz."})} | ConvertTo-Json -Depth 5
    $r = Invoke-WebRequest 'http://localhost:11434/api/chat' -Method Post -UseBasicParsing -TimeoutSec 120 -Body ([Text.Encoding]::UTF8.GetBytes($govde))
    $m = ([Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json).message.content
    return ($m -replace '\s+', ' ').Trim(' "')
  } catch { return Get-Random $hazir }
}

$script:numaralar = @(); $script:katman = $null
function NumaraKapat { if ($script:katman) { $script:katman.Close(); $script:katman.Dispose(); $script:katman = $null }; $script:numaralar = @() }
function Numaralar {
  $null = [TF.Dpi]::SetProcessDPIAware(); NumaraKapat; Onceki
  $kok = [Windows.Automation.AutomationElement]::FromHandle([Pencere]::On())
  $ekran = [Windows.Forms.SystemInformation]::VirtualScreen
  $liste = @($kok.FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition) | Where-Object {
    $c = $_.Current; -not $c.IsOffscreen -and $c.IsEnabled -and $c.BoundingRectangle.Width -gt 4 -and $c.ControlType.ProgrammaticName -match 'Button|Hyperlink|MenuItem|TabItem|ListItem|CheckBox|Edit|ComboBox' } | Select-Object -First 99)
  if (-not $liste) { return 'Bu pencerede tıklanacak bir şey göremiyorum. Bir daha "numaraları göster" de.' }
  $f = New-Object Windows.Forms.Form -Property @{Text='TheFlash numara'; FormBorderStyle='None'; StartPosition='Manual'; Bounds=$ekran; BackColor='Magenta'; TransparencyKey='Magenta'; TopMost=$true; ShowInTaskbar=$false}
  $n = 0
  foreach ($e in $liste) {
    $r = $e.Current.BoundingRectangle; $n++
    $script:numaralar += New-Object Drawing.Point([int]($r.X + $r.Width/2), [int]($r.Y + $r.Height/2))
    $f.Controls.Add((New-Object Windows.Forms.Label -Property @{Text="$n"; AutoSize=$true; Left=[int]($r.X - $ekran.X); Top=[int]($r.Y - $ekran.Y); BackColor='Yellow'; ForeColor='Black'; Font=New-Object Drawing.Font('Segoe UI',10,[Drawing.FontStyle]::Bold)}))
  }
  $f.Show(); $script:katman = $f
  return 'Numaraları gösterdim. Tıklamak istediğinin numarasını söyle.'
}

function Cevap($girdi) {
  if ($girdi -match '(?i)^\s*(?:(gemini|claude)\S*\s+)?(?:ekrana|ekranıma|ekranı)\s+(?:bak|göster)\W*$') {
    return (EkranGoster $(if ($Matches[1]) { $Matches[1].ToLowerInvariant() } else { 'claude' }))
  }
  if ($girdi -match '(?i)(claude|klod|cloud|gemini|chat ?gpt|copilot|deepseek|grok|perplexity)\S*(?:\s+(?:a|e|ya|ye))?\s+(?:(?:istediğini|kafana göre(?: bir şey)?|bir ?şeyler)\s+(?:yaz|sor|de|söyle)|(?:ile\s+)?konuş)\W*$') {
    $kime = ($Matches[1] -replace ' ', '').ToLowerInvariant() -replace 'klod|cloud', 'claude'
    if ($kime -eq 'chatgpt') { return (Yaz $kime '') }
    $mesaj = Uydur $kime
    return "$(Yaz $kime $mesaj)`nYazdığım: $mesaj"
  }
  if ($girdi -match '^!ai:(\w+):([\s\S]+)$') {
    $kime = $Matches[1]; $ne = $Matches[2]
    if ($kime -ne 'hepsi') { return (Yaz $kime $ne) }
    return (('claude','gemini' | ForEach-Object { Yaz $_ $ne }) -join "`n")
  }
  $girdi = $girdi -replace '(?i)\b(whats ?ap+|wh?ats ?ap+|vh?ats ?[ae]p+|vatsap|votsap|watsap)', 'WhatsApp'
  if ($girdi -match '(?i)^\s*WhatsApp\S*\s+(aç|açar mısın|açsana|başlat)\W*$') {
    try { Start-Process 'whatsapp:'; return 'WhatsApp açılıyor.' } catch { return 'WhatsApp uygulamasını açamadım.' }
  }
  $k = Sade $girdi
  $sira = @{normal=1; premium=2; vip=3}[$script:paket]
  if ($sira -lt 2 -and $k -match 'ekrana bak|ekrani goster|numara|yardimci (modu )?ac') { return 'Bu özellik Premium pakette.' }
  if ($sira -lt 3 -and $k -match '^(sikildim|shorts|sikilma modu)|resmi (yap|ciz)|istedigini (yaz|sor)') { return 'Bu özellik VIP pakette.' }
  if ($k -match '^(nasilsin|nasil gidiyor|naber|ne haber|nasil)$') { return 'İyiyim, teşekkür ederim. Sen nasılsın?' }
  if ($k -match '^(iyiyim|ben de iyiyim|iyi)$') { return 'Buna sevindim. Bugün ne yapıyoruz?' }
  if ($k -match '^numara(lari)? ?goster$') { return (Numaralar) }
  if ($k -match '^numara(lari)? ?(kapat|gizle)$') { NumaraKapat; return 'Kapattım.' }
  if ($script:numaralar.Count -and $k -match "^(\d{1,2})(['’]?(e|a|ye|ya|i|u))?( numara\w*)?( tikla| bas)?\W*$") {
    $n = [int]$Matches[1]
    if ($n -lt 1 -or $n -gt $script:numaralar.Count) { return 'O numara yok.' }
    $nokta = $script:numaralar[$n - 1]; NumaraKapat; Start-Sleep -Milliseconds 200
    [Windows.Forms.Cursor]::Position = $nokta; Tikla ''; return "$n numaraya tıkladım."
  }
  if ($k -match '^(bu )?(siteden |hesaptan )?(cikis yap|oturumu kapat)$') { return (CikisYap) }
  $eposta = Join-Path $dir 'eposta.txt'
  $duzgun = ($girdi.ToLowerInvariant() -replace '^.*(adresim|postam|mailim)\S*\s+','' -replace '\s*(et işareti| at )\s*','@' -replace '\s*nokta\s*','.' -replace '\s','').TrimEnd('.')
  if ($duzgun -match '[\w.+-]+@[\w-]+\.[a-z.]+') { $adresim = $Matches[0]
    if ($script:epostaBekle -or $k -match 'gmail adresim|e ?postam|mailim') { $script:epostaBekle = $false; Set-Content $eposta $adresim; return "Kaydettim: $adresim. Yanlışsa 'gmail adresim ...' diye tekrar söyle." }
  }
  if (($k -replace "['’]",'') -match '^(gmail|e ?posta|mail)(imi|ini| adresimi) yaz$') {
    if (-not (Test-Path $eposta)) { $script:epostaBekle = $true; return 'Önce Gmail adresini söyle ya da yaz.' }
    Onceki; Set-Clipboard (Get-Content $eposta -TotalCount 1); (New-Object -ComObject WScript.Shell).SendKeys('^v'); return 'Yazdım.'
  }
  if ($girdi -match "(?i)^\s*(.+?)(?:\s+(?:adlı\s+)?sitesine|\s+adlı\s+siteye|['’]\w+)\s+(?:kayıt ol|üye ol)\W*$") {
    Start-Process ('https://www.google.com/search?q=' + [uri]::EscapeDataString("$($Matches[1]) kayıt ol"))
    if (-not (Test-Path $eposta)) { $script:epostaBekle = $true; return 'Sayfayı açtım. Gmail adresin ne?' }
    return "Sayfayı açtım. E-posta kutusuna tıklayıp 'gmailimi yaz' de. Şifreyi sen gir."
  }
  $kisayollar = @{'^sekmeyi kapat$'='^w'; '^(yeni )?sekme ac$'='^t'; '^(geri git|geri don)$'='%{LEFT}'; '^(sayfayi )?yenile$'='{F5}'; '^sonraki sekme$'='^{TAB}'}
  foreach ($anahtarK in $kisayollar.Keys) {
    if ($k -match $anahtarK) { Onceki; (New-Object -ComObject WScript.Shell).SendKeys($kisayollar[$anahtarK]); return 'Tamam.' }
  }
  if ($girdi -match '(?i)^\s*(.+?)\s+(?:resmi|resim|görseli)\s+(?:yap|çiz|oluştur)\W*$') { return (Yaz 'gemini' "$($Matches[1]) resmi oluştur") }
  if ($girdi -match '(?i)^\s*buraya\s+(.+?)\s+yaz\W*$') {
    $metin = $Matches[1]; Onceki
    if ([Windows.Automation.AutomationElement]::FocusedElement.Current.IsPassword) { return 'Şifre kutusuna yazmıyorum.' }
    Set-Clipboard $metin; (New-Object -ComObject WScript.Shell).SendKeys('^v'); return 'Yazdım.'
  }
  if ($k -match '^(enter|tab|escape|sil|bosluk)(''a|''e|a|e)? bas$') {
    $tus = @{enter='~'; tab='{TAB}'; escape='{ESC}'; sil='{BACKSPACE}'; bosluk=' '}[$Matches[1]]
    Onceki; (New-Object -ComObject WScript.Shell).SendKeys($tus); return 'Bastım.'
  }
  if ($k -match '^ac (.+)$' -and (Uygulama $Matches[1])) { return 'Açıyorum.' }
  if ($k -match '^sikilma modu (ac|kapat)$') { $script:sikilma = $Matches[1] -eq 'ac'; return $(if ($script:sikilma) {'Sıkılma modu açık: 10 saniye dokunmazsan Shorts açarım.'} else {'Sıkılma modu kapalı.'}) }
  if ($k -match '^(sikildim|shorts (ac|kaydir))$') { ShortsBaslat; return 'Shorts açıyorum. Fareyi oynatınca ya da "dur" deyince dururum.' }
  if ($k -match '^(dur|yeter)$') { $script:shorts = $false; return 'Durdum.' }
  if ($k -match '^sohbeti (sil|temizle)$') { return 'Sohbet silindi.' }
  if ($k -match '^yardimci (modu )?(ac|kapat)$') {
    $script:yardimci = $Matches[2] -eq 'ac'; $script:soruldu = @{}
    return $(if ($script:yardimci) { 'Yardımcı açık. Canva, Gmail, YouTube Studio, Word ya da PowerPoint açınca soracağım.' } else { 'Yardımcı kapalı.' })
  }
  if ($girdi -match '^\s*(öğret|ogret)\s*:\s*(.+?)\s*=\s*(.+)$') {
    $ogrenilen[(Sade $Matches[2])] = $Matches[3]
    $ogrenilen | ConvertTo-Json | Set-Content $bilgi -Encoding UTF8
    return 'Öğrendim.'
  }
  if ($ogrenilen.ContainsKey($k)) { return $ogrenilen[$k] }

  if ($girdi -match '(?:claude|klod|clod|cloud|klot|klaud|clode|klot)\S*(?:\s+(?:e|ye|a|ya))*\s+(.+?)\s+(?:yaz|yazsana|yazar mısın|yazabilir misin|de)\W*$') {
    return (Yaz 'claude' $Matches[1])
  }
  if ($girdi -match "(?i)^\s*(?:google\S*\s+(?:ai|a\.i\.?|yapay zeka)|ai mod)\S*\s+(.+?)\s+(?:yaz|de|sor)\W*$") {
    Start-Process ('https://www.google.com/search?udm=50&q=' + [uri]::EscapeDataString($Matches[1])); return "Google AI'a gönderdim."
  }
  if ($k -match '^(sol |sag |cift )?tikla$') { Onceki; Tikla $Matches[1]; return 'Tıkladım.' }
  if ($k -match '^(?:fare|imlec)\w* (yukari|asagi|saga|sola)(?: (\d+))?') {
    $n = if ($Matches[2]) { [int]$Matches[2] } else { 100 }
    $x = @{saga=$n; sola=-$n}[$Matches[1]]; $y = @{asagi=$n; yukari=-$n}[$Matches[1]]
    $m = [Windows.Forms.Cursor]::Position
    [Windows.Forms.Cursor]::Position = New-Object Drawing.Point(($m.X + [int]$x), ($m.Y + [int]$y)); return 'Tamam.'
  }
  if ($k -match '^(asagi|yukari) kaydir') { Onceki; (New-Object -ComObject WScript.Shell).SendKeys($(if ($Matches[1] -eq 'asagi') {'{PGDN}'} else {'{PGUP}'})); return 'Kaydırdım.' }
  if ($girdi -match "(?i)^\s*(.+?)(?:['’]\w+)?(?:\s+(?:düğmesine|butonuna))?\s+tıkla\W*$") { return (AdaTikla ($Matches[1] -replace "['’]\w*$",'')) }
  if ($girdi -match "(?i)^\s*(whatsapp|gmail|chatgpt|chat gpt|discord|instagram|gemini|google|youtube)\S*(?:\s+(?:a|e|ya|ye))?\s+(.+?)\s+(?:yaz|de)\W*$") {
    return (Yaz ($Matches[1] -replace ' ','').ToLowerInvariant() $Matches[2])
  }
  if ($girdi -match '(?i)^\s*(.+?)\s+sekmesine (?:geç|git)\W*$') {
    $ad = $Matches[1] -replace "['’]\w*$",''
    if (SekmeBul $ad) { $script:hedef = $ad; return "$ad sekmesindeyim. Artık '... de' diyebilirsin." }
    return "$ad sekmesini bulamadım."
  }
  if ($k -match '^(yazmayi birak|sekmeyi birak)') { $script:hedef = $null; return 'Tamam, bıraktım.' }
  if ($script:hedef -and $girdi -match '(?i)^\s*(.+?)\s+(?:yaz|de)\W*$') { return (Yaz $script:hedef $Matches[1]) }
  if ($girdi -match '^\s*(?:not defteri\S*)\s+(.+?)\s+yaz\W*$') {
    $y = Join-Path $dir 'yazi.txt'; Set-Content $y $Matches[1] -Encoding UTF8; Start-Process notepad "`"$y`""; return 'Yazdım.'
  }
  if ($k -match '^(nasilsin|naber)') { return 'İyiyim, sen nasılsın?' }
  if ($k -match '^(selam|merhaba|sa|hey)\b') { return 'Selam! Ben TheFlash. Komutlar için "yardım" yaz.' }
  if ($k -eq 'yardim') { return @'
saat | tarih | pil | disk | ram
hesapla 25*4+10
aç not defteri / hesap makinesi / paint / ayarlar / görev yöneticisi / dosyalar
aç youtube / instagram / kick / google
ara kedi videoları
youtube ara minecraft
not al süt al | notlar
öğret: en sevdiğim oyun = Minecraft
bilgisayarı kapat | iptal
'@ }
  if ($k -match '^saat( kac)?$') { return (Get-Date -Format 'HH:mm') }
  if ($k -match '^(tarih|bugun ne|bugunun tarihi)') { return (Get-Date).ToString('d MMMM yyyy dddd', [Globalization.CultureInfo]'tr-TR') }

  $m = ($k -replace '^hesapla\s*','' -replace '\bcarpi\b','*' -replace '\barti\b','+' -replace '\beksi\b','-' -replace '\bbolu\b','/' -replace '\s*(kac eder|kac)$','' -replace 'x','*' -replace ',','.')
  if ($m -match '^[\d\s\+\-\*/\(\)\.]+$' -and $m -match '\d\s*[\+\-\*/]') {
    try { return "Sonuç: $((New-Object Data.DataTable).Compute($m, ''))" } catch { return 'Bu işlemi hesaplayamadım.' }
  }

  if ($girdi -match '(?i)you\s?tube\S*\s+(.+?)\s+(ara|arat|aç|bul|izlet)(ar mısın|sana)?\W*$') {
    Start-Process ('https://www.youtube.com/results?search_query=' + [uri]::EscapeDataString($Matches[1])); return "YouTube'da arıyorum."
  }
  if ($k -match '^(.+?) (ac|acar misin|acsana|acabilir misin|baslat)$') {
    if (Uygulama ($Matches[1] -replace "['’]\w*$",'')) { return 'Açıyorum.' }
  }
  if ($k -match '\b(ac|acar misin|acsana|acabilir misin|baslat|gir)\b') {
    $siteler = [ordered]@{
      'you ?tube|yutub|yutup'='https://youtube.com'; 'instagram|insta\b'='https://instagram.com'; '\bkick\b|\bkik\b'='https://kick.com'
      'google'='https://google.com'; 'claude|klod'='https://claude.ai'; 'not defteri'='notepad'; 'hesap makinesi'='calc'
      'paint'='mspaint'; 'ayarlar'='ms-settings:'; 'gorev yoneticisi'='taskmgr'; 'dosya'='explorer'
    }
    foreach ($ad in $siteler.Keys) {
      if ($k -match $ad) { Start-Process $siteler[$ad]; return 'Açıyorum.' }
    }
  }
  if ($k -match '^(.+?)( dosyasini| klasorunu| dosyasi| klasoru)? (ac|acar misin|acsana)$') {
    $aranan = $Matches[1] -replace "['’]\w*$",''
    $yerler = 'Desktop','MyDocuments','MyPictures','MyMusic','MyVideos' | ForEach-Object { [Environment]::GetFolderPath($_) }
    $yerler += Join-Path $env:USERPROFILE 'Downloads'
    $b = Get-ChildItem $yerler -Recurse -Depth 2 -ErrorAction SilentlyContinue | Where-Object { (Sade $_.Name).Contains($aranan) } | Select-Object -First 1
    if ($b) {
      if (Sor "Bunu açayım mı?`r`n$($b.FullName)") { Invoke-Item -LiteralPath $b.FullName; return 'Açıyorum.' }
      return 'Vazgeçildi.'
    }
  }
  if ($k -match '\bsaat kac\b') { return (Get-Date -Format 'HH:mm') }
  if ($k -match '^ac (.+)$' -or $k -match '^(.+) ac$') {
    $hedefler = @{
      'not defteri'='notepad'; 'hesap makinesi'='calc'; 'paint'='mspaint'; 'ayarlar'='ms-settings:'
      'gorev yoneticisi'='taskmgr'; 'dosyalar'='explorer'; 'youtube'='https://youtube.com'
      'instagram'='https://instagram.com'; 'kick'='https://kick.com'; 'google'='https://google.com'
    }
    $h = $Matches[1]
    if ($hedefler.ContainsKey($h)) {
      try { Start-Process $hedefler[$h]; return "$h açılıyor." } catch { return "$h açılamadı." }
    }
    return "'$h' uygulamasını henüz bilmiyorum."
  }
  if ($girdi -match '^\s*youtube ara\s+(.+)$') {
    Start-Process ('https://www.youtube.com/results?search_query=' + [uri]::EscapeDataString($Matches[1])); return 'YouTube''da arıyorum.'
  }
  if ($girdi -match '^\s*ara\s+(.+)$') {
    Start-Process ('https://www.google.com/search?q=' + [uri]::EscapeDataString($Matches[1])); return 'Google''da arıyorum.'
  }
  if ($girdi -match '^\s*not al\s+(.+)$') { Add-Content $notlar $Matches[1] -Encoding UTF8; return 'Not aldım.' }
  if ($k -match '^notlar') {
    if (Test-Path $notlar) { return (Get-Content $notlar -Encoding UTF8) -join "`r`n" }
    return 'Henüz not yok.'
  }
  if ($k -eq 'pil') {
    $p = Get-CimInstance Win32_Battery
    if ($p) { return "Pil: %$(@($p)[0].EstimatedChargeRemaining)" }
    return 'Pil bulunamadı (masaüstü bilgisayar olabilir).'
  }
  if ($k -eq 'disk') {
    $d = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
    return 'C: diskinde boş alan: {0:N1} GB' -f ($d.FreeSpace/1GB)
  }
  if ($k -eq 'ram') {
    $o = Get-CimInstance Win32_OperatingSystem
    return 'Boş RAM: {0:N1} GB / {1:N1} GB' -f ($o.FreePhysicalMemory/1MB), ($o.TotalVisibleMemorySize/1MB)
  }
  if ($k -eq 'bilgisayari kapat') {
    if (Sor 'Bilgisayar 60 saniye sonra kapansın mı?') { shutdown.exe /s /t 60; return 'Kapanacak. Vazgeçersen "iptal" yaz.' }
    return 'Vazgeçildi.'
  }
  if ($k -eq 'iptal') { shutdown.exe /a; return 'Kapatma iptal edildi.' }
  if ($k -match '^motor degistir') { Remove-Item $secimDosya -ErrorAction SilentlyContinue; return 'TheFlash''ı kapatıp yeniden aç, seçim ekranı gelecek.' }
  return Beyin $girdi
}

$script:gecmis = @()
function Beyin($girdi) {
  if ($script:secim -eq 'shell') { return 'Shell modunda bunu bilmiyorum. "ara ..." diyebilirsin.' }
  $sistem = 'Sen TheFlash adlı sıcak, anlayışlı, samimi bir Türkçe masaüstü asistanısın. Her soruya elinden geldiğince cevap ver, emin değilsen bunu söyle. Kullanıcı üzgün ya da yorgunsa önce onu anladığını nazikçe belirt. Sadece JSON döndür: {"cevap":"kısa Türkçe cevap","eylem":"yok|site|uygulama|ara|youtube|claude|komut","deger":""}. Kullanıcı bir şey açmanı veya aramanı istemedikçe eylem "yok" olsun. site için deger https adresi; uygulama için deger uygulamanın adı. Claude''a bir şey yazman istenirse eylem claude, deger yazılacak metin. Kullanıcı başka sözlerle şu işlerden birini istiyorsa eylem komut, deger tam olarak şu kalıplardan biri: sekmeyi kapat, yeni sekme aç, geri dön, sayfayı yenile, çıkış yap, aşağı kaydır, yukarı kaydır, sıkıldım, dur, notlar, disk, ram, pil, saat, ekrana bak, X tıkla, Spotify aç.'
  $script:gecmis = @($script:gecmis + @{role='user'; content=$girdi} | Select-Object -Last 9)
  $govde = @{model=$script:model; stream=$false; format='json'; keep_alive='30m'; options=@{num_predict=150; temperature=0.3}; messages=@(@{role='system'; content=$sistem}) + $script:gecmis} | ConvertTo-Json -Depth 5
  try {
    $r = Invoke-WebRequest 'http://localhost:11434/api/chat' -Method Post -UseBasicParsing -TimeoutSec 180 -Body ([Text.Encoding]::UTF8.GetBytes($govde))
    $ic = ([Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json).message.content
    $script:gecmis += @{role='assistant'; content=$ic}
    $j = $ic | ConvertFrom-Json
  } catch { return "Beynime ulaşamadım: $($_.Exception.Message)" }
  $d = [string]$j.deger
  if ($j.eylem -and $j.eylem -ne 'yok' -and -not (Sor "İznin var mı? Şunu yapmak istiyorum:`r`n$($j.eylem): $d")) { return 'Tamam, yapmadım.' }
  switch ($j.eylem) {
    'site' { if ($d -match '^https://') { Start-Process $d } }
    'uygulama' { if (-not (Uygulama (Sade $d))) { return "'$d' adlı uygulamayı bulamadım." } }
    'komut' { if (-not $script:icten) { $script:icten = $true; try { return (Cevap $d) } finally { $script:icten = $false } } }
    'claude' { if ($girdi -match '(?i)yaz') { return (Yaz 'claude' $d) } }
    'ara' { Start-Process ('https://www.google.com/search?q=' + [uri]::EscapeDataString($d)) }
    'youtube' { Start-Process ('https://www.youtube.com/results?search_query=' + [uri]::EscapeDataString($d)) }
  }
  return [string]$j.cevap
}

function Sor($m) {
  $o = New-Object Windows.Forms.Form -Property @{TopMost=$true}
  $c = [Windows.Forms.MessageBox]::Show($o, $m, 'TheFlash izin istiyor', 'YesNo'); $o.Dispose(); $c -eq 'Yes'
}

$sayfaHtml = @'
<!doctype html><html lang="tr"><meta charset="utf-8"><title>TheFlash</title>
<style>
*{box-sizing:border-box;font-family:Segoe UI,sans-serif}body{margin:0;height:100vh;display:flex;background:#262624;color:#ece9e1}
nav{width:240px;background:#1f1e1d;border-right:1px solid #3a3936;padding:14px;display:flex;flex-direction:column;gap:2px;overflow:auto}
h1{font:24px Georgia,serif;margin:4px 8px 16px}button,select{border:0;border-radius:8px;padding:8px 10px;background:transparent;color:#ece9e1;cursor:pointer;text-align:left;font-size:14px}button:hover{background:#34332f}select{background:#34332f}
main{flex:1;display:flex;flex-direction:column;min-width:0}#s{flex:1;overflow:auto;padding:28px max(20px,calc(50% - 360px));display:flex;flex-direction:column;gap:16px}
.m{line-height:1.6;white-space:pre-wrap;align-self:flex-start;max-width:90%}.ben{background:#141413;border-radius:16px;padding:10px 16px;align-self:flex-end}
form{display:flex;gap:8px;margin:0 auto 20px;width:min(720px,94%);background:#30302e;border:1px solid #45443f;border-radius:20px;padding:10px}input{flex:1;border:0;outline:0;background:transparent;color:#ece9e1;font-size:16px;padding:0 8px}
#mik{width:42px;height:42px;border-radius:50%;text-align:center;font-size:18px;background:#d97757}
#mik.acik{animation:n 1.1s infinite}@keyframes n{0%{box-shadow:0 0 0 0 #d97757cc}100%{box-shadow:0 0 0 20px #d9775700}}
nav{background:linear-gradient(180deg,#232120,#191817)}h1{background:linear-gradient(90deg,#ffb199,#d97757);-webkit-background-clip:text;color:transparent;font-size:28px}
nav button{transition:.2s}nav button:hover{transform:translateX(4px)}
.m{animation:gel .25s ease-out;background:#30302e;border-radius:4px 18px 18px 18px;padding:10px 16px}.ben{background:linear-gradient(135deg,#d97757,#b95c3f);color:#fff;border-radius:18px 4px 18px 18px}
@keyframes gel{from{opacity:0;transform:translateY(8px)}}
#o{display:flex;gap:8px;flex-wrap:wrap;justify-content:center;margin:0 12px 10px}#o button{border:1px solid #45443f;border-radius:20px;text-align:center}
form{box-shadow:0 8px 30px #0006}form:focus-within{border-color:#d97757}
#bekle{display:none;text-align:center;color:#d97757;animation:yanip 1s infinite alternate}@keyframes yanip{to{opacity:.3}}
nav button{border:1px solid transparent}nav button:hover{border-color:#d97757}nav{width:250px}#canli{background:#3a2a25}#imha{margin-top:10px}
nav{position:fixed;inset:0 auto 0 0;z-index:5;transform:translateX(-105%);transition:.25s;box-shadow:0 0 50px #000a}nav.acilmis{transform:none}
#ac{position:fixed;top:12px;left:12px;z-index:6;width:40px;height:40px;border-radius:12px;background:#ffffff14;text-align:center;font-size:18px}
body{background:radial-gradient(circle at 50% -20%,#4a2d22,#1b1a19 60%)}#s{padding-top:64px}form{backdrop-filter:blur(12px);background:#ffffff10;border-radius:28px}#o{display:none}
#oner{display:flex;gap:6px;justify-content:center;margin:0 0 8px;min-height:32px}#oner button{background:#ffffff1c;border-radius:9px;padding:5px 18px}
body{background:#111217}#ac{top:12px;left:14px}header{height:64px;display:flex;align-items:center;justify-content:center;gap:10px;font-size:20px;border-bottom:1px solid #ffffff14;background:#17181f}header img{width:32px}#s{padding-top:20px}
</style>
<button id="ac">☰</button><nav><h1>⚡ TheFlash</h1>
<button data-k="ara ">🔎 Google’da ara</button><button data-k="youtube ara ">▶ YouTube’da ara</button>
<button data-k="hesapla ">🧮 Hesapla</button><button data-k="not al ">📝 Not al</button><button data-k="notlar">📒 Notlarım</button>
<button data-k="öğret: ">🎓 Öğret</button><button data-k="!dosya">📄 Dosya oku</button>
<button data-k="saat">🕒 Saat</button><button data-k="disk">💾 Disk</button><button data-k="ram">⚙ RAM</button><button data-k="pil">🔋 Pil</button>
<button data-k="motor değiştir">🔁 Motor değiştir</button><select id="sec" title="Ses seç"></select><button data-k="sohbeti sil">🧹 Sohbeti sil</button><button data-k="sıkılma modu aç">▶ Sıkılma modu aç</button><button data-k="sıkılma modu kapat">⏹ Sıkılma modu kapat</button><button data-k="ekrana bak">🖥 Ekrana bak</button><button id="canli">🔴 Canlı paylaş</button><video id="v" muted autoplay hidden style="width:100%;border-radius:8px"></video><button id="ses">🔊 Ses açık</button><button id="imha" style="background:#b3261e">💣 İMHA ET</button></nav>
<main><header><img src="data:image/x-icon;base64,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"><b id="ad">TheFlash</b></header><div id="s"></div><div id="bekle">⚡ Düşünüyorum…</div><div id="o"><button data-k="WhatsApp aç">💬 WhatsApp</button><button data-k="YouTube aç">▶ YouTube</button><button data-k="sıkıldım">🎬 Shorts</button><button data-k="notlar">📝 Notlar</button></div><select id="ai" style="align-self:center;margin-bottom:8px"><option value="">⚡ TheFlash ile konuş</option><option value="claude">Claude’a yaz</option><option value="chatgpt">ChatGPT (kapalı)</option><option value="gemini">Gemini’ye yaz</option><option value="copilot">Copilot’a yaz</option><option value="deepseek">DeepSeek’e yaz</option><option value="grok">Grok’a yaz</option><option value="perplexity">Perplexity’ye yaz</option><option value="hepsi">Claude + Gemini</option></select><div id="oner"></div><form id="f"><input id="g" placeholder="Yaz ya da mikrofona tıkla" autocomplete="off"><button type="button" id="mik">🎤</button></form></main>
<script>
const $=id=>document.getElementById(id);let sesli=true,mod=false,mesgul=false,rec;
const istek=(yol,govde)=>fetch(yol,{method:'POST',headers:{'X-T':'__T__'},body:govde||'',keepalive:true}).then(r=>r.text());
function ekle(t,c){if(c=='ben'&&window.ogrenHazir)ogren(t);const d=document.createElement('div');d.className='m '+(c||'');d.textContent=t;$('s').appendChild(d);d.scrollIntoView()}
function dinle(){if(!mod||mesgul)return;try{rec.start()}catch(e){}}
function bitti(){mesgul=false;setTimeout(dinle,300)}
function oku(t){if(!sesli)return bitti();const u=new SpeechSynthesisUtterance(t.slice(0,200));u.lang='tr-TR';
const v=speechSynthesis.getVoices().filter(v=>v.lang.startsWith('tr'));u.voice=speechSynthesis.getVoices().find(x=>x.name==$('sec').value)||v[0]||null;u.onend=u.onerror=bitti;speechSynthesis.cancel();setTimeout(()=>{speechSynthesis.resume();speechSynthesis.speak(u)},80)}
async function gonder(t){if(/^sohbeti (sil|temizle)$/.test(t))setTimeout(()=>$('s').replaceChildren(),300);mesgul=true;ekle(t,'ben');$('bekle').style.display='block';try{const k=$('ai').value;const c=await istek('/cmd',k?'!ai:'+k+':'+t:t).finally(()=>$('bekle').style.display='none');ekle(c);oku(c)}catch(e){ekle('TheFlash kapalı. Pencereyi kapatıp yeniden aç.');mesgul=false}}
function sesler(){const v=speechSynthesis.getVoices().sort((a,b)=>b.lang.startsWith('tr')-a.lang.startsWith('tr'));$('sec').replaceChildren(...v.map(x=>new Option(x.name.replace('Microsoft ',''),x.name)));
try{const k=localStorage.getItem('ses');if(v.some(x=>x.name==k))$('sec').value=k}catch(e){}}
speechSynthesis.onvoiceschanged=sesler;sesler();
$('sec').onchange=()=>{try{localStorage.setItem('ses',$('sec').value)}catch(e){}if(!sesli)$('ses').click();oku('Merhaba, sesim böyle.')};
let akis,zaman,bakiyor=false;
function kapat(){clearInterval(zaman);akis&&akis.getTracks().forEach(t=>t.stop());akis=null;$('v').hidden=true;$('canli').textContent='🔴 Canlı paylaş'}
async function bak(){if(!akis||bakiyor||mesgul||!$('v').videoWidth)return;bakiyor=true;const k=document.createElement('canvas'),o=Math.min(1,1024/$('v').videoWidth);
k.width=$('v').videoWidth*o;k.height=$('v').videoHeight*o;k.getContext('2d').drawImage($('v'),0,0,k.width,k.height);
try{const c=await istek0('/gor',k.toDataURL('image/jpeg',.7).split(',')[1]);if(akis){ekle('👀 '+c);oku(c)}}finally{bakiyor=false}}
const istek0=(yol,g)=>fetch(yol,{method:'POST',headers:{'X-T':'__T__'},body:g}).then(r=>r.text());
$('canli').onclick=async()=>{if(akis)return kapat();try{akis=await navigator.mediaDevices.getDisplayMedia({video:true})}catch(e){return}
$('v').srcObject=akis;$('v').hidden=false;$('canli').textContent='⏹ Durdur';akis.getVideoTracks()[0].onended=kapat;setTimeout(bak,3000);zaman=setInterval(bak,45000)};
$('ac').onclick=()=>document.querySelector('nav').classList.toggle('acilmis');
document.querySelector('main').onclick=()=>document.querySelector('nav').classList.remove('acilmis');
const ortak='merhaba nasılsın teşekkür ederim tamam evet hayır aç kapat ara yaz tıkla YouTube WhatsApp Claude Gemini numaraları göster sekmeyi yeni geri dön çıkış yap bugün yarın lütfen için bana bir ne neden nasıl'.split(' ');
const say={},sonra={};function ogren(t){const w=t.toLocaleLowerCase('tr').split(/\s+/).filter(x=>/^\p{L}{2,}$/u.test(x));w.forEach((x,i)=>{say[x]=(say[x]||0)+1;if(i){const o=sonra[w[i-1]]||(sonra[w[i-1]]={});o[x]=(o[x]||0)+1}})}
function oner(){const p=$('g').value.toLocaleLowerCase('tr').split(' '),son=p.pop(),once=p.pop();const sirala=o=>Object.keys(o).sort((a,b)=>o[b]-o[a]);
let l=son?[...sirala(say),...ortak].filter(w=>w.toLocaleLowerCase('tr').startsWith(son)&&w!=son):[...sirala(sonra[once]||{}),...ortak];
$('oner').replaceChildren(...[...new Set(l)].slice(0,3).map(w=>{const b=document.createElement('button');b.type='button';b.textContent=w;b.onclick=()=>tamamla(w);return b}))}
function tamamla(w){const p=$('g').value.split(' ');p.pop();$('g').value=[...p,w,''].join(' ');$('g').focus();oner()}
$('g').oninput=oner;$('g').onkeydown=e=>{const b=$('oner').firstChild;if(e.key=='Tab'&&b){e.preventDefault();tamamla(b.textContent)}};oner();
const st=document.head.appendChild(document.createElement('style'));let efekt='',tane=[];
const tuval=document.body.appendChild(document.createElement('canvas'));tuval.style.cssText='position:fixed;inset:0;pointer-events:none;z-index:9';
const EF={kar:['❄',1.2,.3],kış:['❅',2,1.5],yaz:['✨',-.5,.2],ilkbahar:['🌸',1,.6],sonbahar:['🍂',1.4,1],kıyamet:['🔥',-2,.8],çöl:['•',.3,7]};
function efektSec(e){efekt=EF[e]?e:'';tane=Array.from({length:efekt?60:0},()=>({x:Math.random()*innerWidth,y:Math.random()*innerHeight,h:.5+Math.random()}));
tuval.style.background={kıyamet:'linear-gradient(#ff220022,#00000055)',çöl:'linear-gradient(#e0a04a18,#c2772a40)',kış:'#9cc8ff12'}[efekt]||''}
setInterval(()=>{if(tuval.width!=innerWidth||tuval.height!=innerHeight){tuval.width=innerWidth;tuval.height=innerHeight}const c=tuval.getContext('2d');c.clearRect(0,0,tuval.width,tuval.height);if(!efekt)return;
const[s,dy,dx]=EF[efekt];c.font='16px serif';c.fillStyle=efekt=='çöl'?'#e8b96a':'#fff';for(const p of tane){p.y+=dy*p.h;p.x+=dx*p.h;if(p.y>innerHeight)p.y=0;if(p.y<0)p.y=innerHeight;if(p.x>innerWidth)p.x=0;c.fillText(s,p.x,p.y)}},40);
let benimEfekt=null;try{benimEfekt=localStorage.getItem('efekt')}catch(e){}if(benimEfekt)efektSec(benimEfekt);
function temaUygula(t){st.textContent=t.css;if(t.baslik)$('ad').textContent=t.baslik;if(!benimEfekt)efektSec(t.efekt)}
const es=document.createElement('select');es.replaceChildren(new Option('✨ Efekt: patronun seçimi',''),new Option('Efekt yok','yok'),...Object.keys(EF).map(k=>new Option(k,k)));es.value=benimEfekt||'';
es.onchange=()=>{benimEfekt=es.value;try{localStorage.setItem('efekt',es.value)}catch(e){}efektSec(es.value)};document.querySelector('nav').appendChild(es);
const SR=window.SpeechRecognition||window.webkitSpeechRecognition;
function durdur(){mod=false;$('mik').classList.remove('acik');rec&&rec.abort();speechSynthesis.cancel();mesgul=false}
if(SR){rec=new SR();rec.lang='tr-TR';rec.interimResults=true;let za;rec.onresult=e=>{const r=e.results[e.results.length-1],t=r[0].transcript.trim();clearTimeout(za);$('g').value=t;if(r.isFinal){$('g').value='';if((t.length>2||/\d/.test(t))&&!mesgul)gonder(t)}else za=setTimeout(()=>rec.stop(),900)};rec.onend=()=>setTimeout(dinle,300);
rec.onerror=e=>{if(e.error!='no-speech'&&e.error!='aborted'){durdur();ekle('Mikrofon hatası: '+e.error)}}}
$('mik').onclick=()=>{if(!rec)return ekle('Bu tarayıcı ses tanımıyor. Edge ile aç.');if(mod)return durdur();mod=true;$('mik').classList.add('acik');dinle()};
window.ogrenHazir=true;
$('f').onsubmit=e=>{e.preventDefault();const t=$('g').value.trim();$('g').value='';if(t)gonder(t)};
document.querySelectorAll('[data-k]').forEach(b=>b.onclick=()=>{const k=b.dataset.k;if(k.endsWith(' ')){$('g').value=k;$('g').focus()}else gonder(k)});
$('ses').onclick=()=>{sesli=!sesli;speechSynthesis.cancel();$('ses').textContent=sesli?'🔊 Ses açık':'🔇 Ses kapalı'};
$('imha').onclick=async()=>{if(!confirm('TheFlash, notları ve öğrendikleri kalıcı olarak silinsin mi?'))return;durdur();await istek('/imha');document.body.textContent='TheFlash silindi.'};
const yukle=m=>JSON.parse(m||'[]').forEach(x=>x.k=='tema'?temaUygula(JSON.parse(x.t)):ekle(x.t,x.k));setInterval(()=>istek('/ping').then(yukle),2000);addEventListener('pagehide',()=>istek('/kapat'));
istek('/gecmis').then(m=>{yukle(m);if(m=='[]')ekle('Selam! Yaz ya da mikrofona tıkla.')});
</script>
'@

$ev = Join-Path $dir 'TheFlash.bat'
$kisayol = Join-Path ([Environment]::GetFolderPath('Desktop')) 'TheFlash.lnk'
if ($env:TF -ne $ev) {
  Copy-Item -LiteralPath $env:TF $ev -Force
  $k = (New-Object -ComObject WScript.Shell).CreateShortcut($kisayol)
  $k.TargetPath = $ev; $k.WindowStyle = 7; $k.Save()
  $env:TF = $ev
}
$acikAnahtar = '<RSAKeyValue><Modulus>kaKlG1q7VMbqHVi8NPeC2yUprxWODXNc9B3ng8Olg3mKXd8sW2/gNhPxml5yVHq4bxpczES5MZBRjgxWzickDWot13NpXJSIibrtNtzzx9j973bLAQJCRio870CxaIzSP9axGlY4gi+eSMt28r2SR33nBzVlQeO6a6kUW3GlAbc=</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>'
function KodDogru($mail, $kod, $paket) {
  try {
    $rsa = New-Object Security.Cryptography.RSACryptoServiceProvider; $rsa.FromXmlString($acikAnahtar)
    return $rsa.VerifyData([Text.Encoding]::UTF8.GetBytes($mail.Trim().ToLowerInvariant() + '|' + $paket), 'SHA256', [Convert]::FromBase64String($kod.Trim()))
  } catch { return $false }
}
function Paket($mail, $kod) { foreach ($p in 'vip','premium','normal') { if (KodDogru $mail $kod $p) { return $p } } }
$lisans = Join-Path $dir 'lisans.txt'
$kayit = @(Get-Content $lisans -ErrorAction SilentlyContinue)
$script:paket = if ($kayit.Count -ge 2) { Paket $kayit[0] $kayit[1] }
if (-not $script:paket) {
  $script:tamam = $false
  $gf = New-Object Windows.Forms.Form -Property @{Text='TheFlash giriş'; ClientSize='400,240'; StartPosition='CenterScreen'; TopMost=$true; FormBorderStyle='FixedDialog'; BackColor='#1f1e1d'; ForeColor='White'; Font=New-Object Drawing.Font('Segoe UI',10)}
  $e1 = New-Object Windows.Forms.Label -Property @{Text='Gmail adresin'; Left=20; Top=15; Width=360}
  $mk = New-Object Windows.Forms.TextBox -Property @{Left=20; Top=40; Width=360}
  $e2 = New-Object Windows.Forms.Label -Property @{Text='Lisans kodun'; Left=20; Top=80; Width=360}
  $kk = New-Object Windows.Forms.TextBox -Property @{Left=20; Top=105; Width=360}
  $gir = New-Object Windows.Forms.Button -Property @{Text='Giriş yap'; Left=20; Top=150; Width=360; Height=34; FlatStyle='Flat'; BackColor='#d97757'}
  $iste = New-Object Windows.Forms.Button -Property @{Text='Kodum yok, iste'; Left=20; Top=192; Width=360; Height=32; FlatStyle='Flat'}
  $gir.Add_Click({
    $script:paket = Paket $mk.Text $kk.Text
    if ($script:paket) { Set-Content $lisans @($mk.Text.Trim(), $kk.Text.Trim()); $script:tamam = $true; $gf.Close() }
    else { [void][Windows.Forms.MessageBox]::Show($gf, 'Bu kod bu e-posta için geçerli değil.', 'TheFlash') }
  })
  $iste.Add_Click({ Start-Process ('https://mail.google.com/mail/?view=cm&to=m.eymenoez@gmail.com&su=TheFlash%20kodu&body=' + [uri]::EscapeDataString("TheFlash kodu istiyorum. Gmail adresim: $($mk.Text)")) })
  $gf.Controls.AddRange(@($e1, $mk, $e2, $kk, $gir, $iste))
  [void]$gf.ShowDialog()
  if (-not $script:tamam) { exit }
}

$secimDosya = Join-Path $dir 'secim.txt'
if ((Test-Path $secimDosya) -and (Get-Content $secimDosya -TotalCount 1) -ne 'microsoft') { $script:secim = Get-Content $secimDosya -TotalCount 1 }
else {
  $script:secim = $null
  $p = New-Object Windows.Forms.Form -Property @{Text='TheFlash kurulumu'; ClientSize='420,190'; StartPosition='CenterScreen'; TopMost=$true; FormBorderStyle='FixedDialog'}
  $y = 15
  foreach ($c in @(@('ollama','Ollama: yerel yapay zeka (birkaç GB indirir)'), @('shell','Shell: sadece komutlar (indirme yok)'))) {
    $b = New-Object Windows.Forms.Button -Property @{Text=$c[1]; Tag=$c[0]; Left=15; Top=$y; Width=390; Height=45}
    $b.Add_Click({ $script:secim = $this.Tag; $this.FindForm().Close() })
    $p.Controls.Add($b); $y += 55
  }
  [void]$p.ShowDialog()
  if (-not $script:secim) { exit }
}
$motor = $null
if ($script:secim -eq 'ollama') {
$script:model = 'qwen2.5:1.5b'
$ollama = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'
$hazir = Join-Path $dir "hazir-$($script:model -replace ':','-')"
if (-not (Test-Path $hazir)) {
  if (-not (Sor "İlk kurulum: Ollama ve $($script:model) modeli indirilecek (birkaç GB). Devam edilsin mi?")) { exit }
  if (-not (Test-Path $ollama)) {
    Start-Process winget 'install -e --id Ollama.Ollama --accept-source-agreements --accept-package-agreements' -Wait
    Start-Sleep 8
    Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) 'Ollama.lnk') -ErrorAction SilentlyContinue
  }
  if (-not (Get-Process ollama -ErrorAction SilentlyContinue)) { Start-Process $ollama 'serve' -WindowStyle Hidden; Start-Sleep 5 }
  $i = Start-Process $ollama "pull $($script:model)" -Wait -PassThru
  if ($i.ExitCode -ne 0) { throw 'Model indirilemedi. İnterneti kontrol edip tekrar aç.' }
  Set-Content $hazir 'ok'
}
if (-not (Get-Process ollama -ErrorAction SilentlyContinue)) { $motor = Start-Process $ollama 'serve' -WindowStyle Hidden -PassThru }
}
Set-Content $secimDosya $script:secim

$script:yardimci = $true; $script:soruldu = @{}
$oneriler = @{
  'Canva'='Sana resim yapabilirim: "kedi resmi yap" de, Gemini''ye çizdireyim.'
  'Gmail'='E-posta mı yazıyorsun? Metni "Gmail''e ... yaz" diye söyleyebilirsin.'
  'YouTube Studio'='Video mu yüklüyorsun? "Claude''a video başlığı öner yaz" diyebilirsin.'
  'Word'='Belge mi yazıyorsun? "Claude''a ... yaz" ile yardım isteyebilirsin.'
  'PowerPoint'='Sunum mu hazırlıyorsun? "Claude''a sunum taslağı çıkar yaz" diyebilirsin.'
}
$script:sonYazi = Get-Date
$script:sikilma = $false; $script:shorts = $false; $script:hazirMi = $true
function ShortsBaslat {
  Start-Process 'https://www.youtube.com/shorts'; Start-Sleep 4
  $script:shorts = $true; $script:kaydi = Get-Date; $script:fare = [Windows.Forms.Cursor]::Position; $script:damga = [Pencere]::SonGiris()
}
function ShortsIzle {
  if ([Pencere]::Bos() -lt 2000) { $script:hazirMi = $true }
  if ($script:shorts) {
    $m = [Windows.Forms.Cursor]::Position
    if ([Math]::Abs($m.X - $script:fare.X) + [Math]::Abs($m.Y - $script:fare.Y) -gt 60) { $script:shorts = $false; return }
    if (((Get-Date) - $script:kaydi).TotalSeconds -ge 15 -and [Pencere]::Baslik() -match 'YouTube') {
      $ekran = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
      $script:fare = New-Object Drawing.Point([int]($ekran.Width / 2), [int]($ekran.Height / 2))
      [Windows.Forms.Cursor]::Position = $script:fare
      [TF.Fare]::mouse_event(0x0800, 0, 0, [uint32]4294967176, [UIntPtr]::Zero)
      $script:kaydi = Get-Date
    }
  } elseif ($script:sikilma -and $script:hazirMi -and [Pencere]::Bos() -ge 10000 -and [Pencere]::Baslik() -notmatch 'TheFlash|YouTube') {
    $script:hazirMi = $false; ShortsBaslat
  }
}
$script:sonYorum = Get-Date; $script:sonBaslik = ''
function Yorumla {
  if (-not $script:yardimci -or $script:secim -ne 'ollama' -or ((Get-Date) - $script:sonYorum).TotalMinutes -lt 3) { return }
  $b = [Pencere]::Baslik()
  if (-not $b -or $b -eq $script:sonBaslik -or $b -match 'TheFlash|şifre|parola|password|giriş|sign in|banka') { return }
  $script:sonBaslik = $b; $script:sonYorum = Get-Date
  try {
    $govde = @{model=$script:model; stream=$false; keep_alive='30m'; options=@{num_predict=60}; messages=@(@{role='user'; content="Kullanıcının açık penceresinin başlığı: '$b'. Meraklı bir arkadaş gibi Türkçe tek kısa cümleyle ne yaptığını sor ya da yardım öner."})} | ConvertTo-Json -Depth 4
    $r = Invoke-WebRequest 'http://localhost:11434/api/chat' -Method Post -UseBasicParsing -TimeoutSec 60 -Body ([Text.Encoding]::UTF8.GetBytes($govde))
    $script:mesaj = ([Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json).message.content
  } catch { }
}
function Gozle {
  if (((Get-Date) - $script:yayinZamani).TotalMinutes -ge 3) { $script:yayinZamani = Get-Date; $null = Yayin }
  ShortsIzle
  Yorumla
  if (-not $script:yardimci) { return }
  if (((Get-Date) - $script:sonYazi).TotalMinutes -ge 20) {
    $script:sonYazi = Get-Date
    if ((Get-Random -Maximum 3) -eq 0) { $script:mesaj = [string](EkranGoster 'claude'); return }
    $script:mesaj = Get-Random @('Nasıl gidiyor? Takıldığın bir şey varsa buradayım.', 'Bir süredir çalışıyorsun, kısa bir mola iyi gelebilir.', 'Aklında bir şey varsa yazabilirsin, dinliyorum.')
  }
  $baslik = [Pencere]::Baslik()
  if ($baslik.StartsWith('TheFlash')) { return }
  foreach ($ad in $oneriler.Keys) {
    if ($baslik -match "\b$ad\b" -and -not $script:soruldu[$ad]) {
      $script:soruldu[$ad] = $true
      $script:mesaj = "$ad açtın. Yardım ister misin?"
      if (Sor $(if ($ad -eq 'Canva') {'Canva açtın. Sana resim yapabilir miyim?'} else {"$ad açtın. Yardım ister misin?"})) { $script:mesaj = $oneriler[$ad]; [void](New-Object -ComObject WScript.Shell).AppActivate('TheFlash') }
      return
    }
  }
}

$gunluk = Join-Path $dir 'sohbet.txt'
$bekleyen = New-Object Collections.Generic.List[string]
function Kaydet($kim, $metin) {
  $satir = @{k=$kim; t=[string]$metin} | ConvertTo-Json -Compress
  Add-Content -LiteralPath $gunluk $satir -Encoding UTF8
  return $satir
}
function Gecmis { if (Test-Path $gunluk) { Get-Content -LiteralPath $gunluk -Encoding UTF8 -Tail 100 } }
# yapay zeka da son konuşmayı hatırlasın
$script:gecmis = @(Gecmis | Select-Object -Last 4 | ForEach-Object { $o = $_ | ConvertFrom-Json; @{role=$(if ($o.k -eq 'ben') {'user'} else {'assistant'}); content=$o.t} })

function RenkKodu($h) { [Drawing.ColorTranslator]::FromHtml($h) }
$mini = New-Object Windows.Forms.Form -Property @{Text='TheFlash mini'; ClientSize='380,330'; FormBorderStyle='None'; TopMost=$true; StartPosition='Manual'; ShowInTaskbar=$false; BackColor=(RenkKodu '#1f1e1d'); ForeColor='White'; Font=New-Object Drawing.Font('Segoe UI',10)}
$alan = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$mini.Location = New-Object Drawing.Point(($alan.Right - 396), ($alan.Bottom - 346))
$yol2 = New-Object Drawing.Drawing2D.GraphicsPath
foreach ($c in @(@(0,0,180), @(356,0,270), @(356,306,0), @(0,306,90))) { $yol2.AddArc($c[0], $c[1], 24, 24, $c[2], 90) }
$yol2.CloseFigure(); $mini.Region = New-Object Drawing.Region($yol2)
$bas = New-Object Windows.Forms.Label -Property @{Text='  ⚡ TheFlash'; Left=0; Top=0; Width=380; Height=46; TextAlign='MiddleLeft'; BackColor=(RenkKodu '#3a3a3c'); Font=New-Object Drawing.Font('Segoe UI Semibold',12)}
$yanit = New-Object Windows.Forms.TextBox -Property @{Multiline=$true; ReadOnly=$true; Left=16; Top=58; Width=348; Height=172; BorderStyle='None'; BackColor=(RenkKodu '#1f1e1d'); ForeColor=(RenkKodu '#ece9e1'); Text='Yardıma ihtiyacın var mı?'}
$mini.Add_VisibleChanged({
  if (-not $mini.Visible) { return }
  $son = Gecmis | Select-Object -Last 10 | ForEach-Object { $o = $_ | ConvertFrom-Json; $(if ($o.k -eq 'ben') {'Sen: '} else {'TheFlash: '}) + $o.t }
  if ($son) { $yanit.Text = $son -join "`r`n"; $yanit.SelectionStart = $yanit.Text.Length; $yanit.ScrollToCaret() }
})
$giris = New-Object Windows.Forms.TextBox -Property @{Left=16; Top=288; Width=348; BorderStyle='FixedSingle'; BackColor=(RenkKodu '#30302e'); ForeColor='White'; Font=New-Object Drawing.Font('Segoe UI',12)}
$x = 16
foreach ($h in @(@('▶ YouTube','YouTube aç'), @('💬 WhatsApp','WhatsApp aç'), @('🔢 Numaralar','numaraları göster'))) {
  $d = New-Object Windows.Forms.Button -Property @{Text=$h[0]; Tag=$h[1]; Left=$x; Top=242; Width=110; Height=34; FlatStyle='Flat'; BackColor=(RenkKodu '#30302e'); Cursor='Hand'}
  $d.FlatAppearance.BorderSize = 0
  $d.Add_Click({ $c = [string](Cevap ([string]$this.Tag)); $yanit.Text = $c })
  $mini.Controls.Add($d); $x += 119
}
$giris.Add_KeyDown({
  if ($_.KeyCode -ne 'Return') { return }
  $_.SuppressKeyPress = $true; $g = $giris.Text.Trim(); $giris.Clear()
  if (-not $g) { return }
  if ($g -match '^(evet|evet var|var)$') { $yanit.Text = 'Tamam, ne yapayım?'; return }
  $yanit.Text = 'Bakıyorum...'; $yanit.Refresh()
  try { $c = [string](Cevap ($g -replace '(?i)^evet( var)?[ ,]+','')) } catch { $c = "Hata: $($_.Exception.Message)" }
  $bekleyen.Add((Kaydet 'ben' $g)); $bekleyen.Add((Kaydet '' $c))
  $yanit.Text = "Sen: $g`r`nTheFlash: $c"
})
$x = 330
foreach ($r in '#28c840', '#febc2e') {
  $nk = New-Object Windows.Forms.Button -Property @{Left=$x; Top=13; Width=18; Height=18; FlatStyle='Flat'; BackColor=(RenkKodu $r); Tag=$r}
  $nk.FlatAppearance.BorderSize = 0
  $y = New-Object Drawing.Drawing2D.GraphicsPath; $y.AddEllipse(1,1,15,15); $nk.Region = New-Object Drawing.Region($y)
  $nk.Add_Click({ if ($this.Tag -eq '#28c840') { [void](New-Object -ComObject WScript.Shell).AppActivate('TheFlash') } else { $mini.Hide(); $script:miniGizli = $true } })
  $mini.Controls.Add($nk); $nk.BringToFront(); $x += 22
}
$mini.Controls.AddRange(@($bas, $yanit, $giris)); $bas.SendToBack()

$logo = Join-Path $dir 'logo.ico'
[IO.File]::WriteAllBytes($logo, [Convert]::FromBase64String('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'))
if (Test-Path $kisayol) { $kk2 = (New-Object -ComObject WScript.Shell).CreateShortcut($kisayol); $kk2.IconLocation = $logo; $kk2.Save() }
$mini.Icon = New-Object Drawing.Icon($logo)
$sayfaHtml = $sayfaHtml.Replace('<title>TheFlash</title>', '<title>TheFlash</title><link rel="icon" href="data:image/x-icon;base64,' + [Convert]::ToBase64String([IO.File]::ReadAllBytes($logo)) + '">')

$yayinAdresi = 'https://raw.githubusercontent.com/EYO-THEREAL/theflash/main/'
function TemaYap($y) {
  $css = ''
  if ($y.renk -match '^#[0-9a-fA-F]{6}$') { $r = $y.renk; $css += ".ben{background:$r!important}#mik{background:$r}#bekle,h1{color:$r}header{border-bottom:2px solid $r}form{border-color:$r}nav button:hover{border-color:$r}" }
  if ($y.zemin -match '^#[0-9a-fA-F]{6}$') { $css += "body{background:$($y.zemin)!important}main{background:transparent}" }
  if ($null -ne $y.kose) { $css += ".m,.ben,form,nav button{border-radius:$([int]$y.kose)px!important}" }
  if ($y.hizli -eq 'üstte') { $css += '#o{display:flex!important;order:-1;margin-top:8px}header{order:-2}' }
  elseif ($y.hizli -eq 'altta') { $css += '#o{display:flex!important;order:9}' }
  if ($y.kutu -eq 'üstte') { $css += 'form{order:-1;margin-top:12px!important}header{order:-2}' }
  if ($y.menu -eq 'sağda') { $css += 'nav{inset:0 0 0 auto!important;transform:translateX(105%)}nav.acilmis{transform:none}#ac{left:auto!important;right:14px}' }
  @{k='tema'; t=(@{css=$css; efekt=[string]$y.efekt; baslik=[string]$y.baslik} | ConvertTo-Json -Compress)} | ConvertTo-Json -Compress
}
function Yayin {
  $onbellek = Join-Path $dir 'yayin.json'
  $sonNo = 0
  try { $eskiP = Get-Content $onbellek -Raw | ConvertFrom-Json; $sonNo = [long]([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($eskiP.veri)) | ConvertFrom-Json).no } catch { $eskiP = $null }
  $paketD = $eskiP
  try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $paketD = Invoke-RestMethod 'https://api.github.com/repos/EYO-THEREAL/theflash/contents/yayin.json' -Headers @{Accept='application/vnd.github.raw+json'; 'User-Agent'='TheFlash'} -TimeoutSec 6
  } catch {
    try { $paketD = Invoke-RestMethod ($yayinAdresi + 'yayin.json') -TimeoutSec 6 } catch { }
  }
  if (-not $paketD) { return }
  try {
    $ham = [Convert]::FromBase64String($paketD.veri)
    $rsa = New-Object Security.Cryptography.RSACryptoServiceProvider; $rsa.FromXmlString($acikAnahtar)
    if (-not $rsa.VerifyData($ham, 'SHA256', [Convert]::FromBase64String($paketD.imza))) { return }
    $y = [Text.Encoding]::UTF8.GetString($ham) | ConvertFrom-Json
    if ($y.no -lt $sonNo) { return }
    $paketD | ConvertTo-Json | Set-Content $onbellek -Encoding ASCII
    $mail = @(Get-Content $lisans)[0].Trim().ToLowerInvariant()
    $ozet = -join ([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($mail)) | ForEach-Object { $_.ToString('x2') })
    $rol = [string]$y.roller.$ozet
    if ($rol) { $script:paket = if ($rol -eq 'thehi') { 'vip' } else { $rol } }
    $patron = $mail -eq 'm.eymenoez@gmail.com'
    if (-not $patron -and ($y.kapali -or $rol -eq 'engelli')) {
      [void][Windows.Forms.MessageBox]::Show($(if ($y.kapali) {'TheFlash geçici olarak kapalı.'} else {'Bu hesabın erişimi kapatıldı.'}), 'TheFlash')
      if ($motor) { Stop-Process -Id $motor.Id -ErrorAction SilentlyContinue }
      exit
    }
    if ($y.no -gt $sonNo) {
      if ($y.haber) { $script:mesaj = "📢 $($y.haber)" }
      if ($y.sha -and (Get-FileHash -LiteralPath $env:TF).Hash -ne $y.sha -and (Sor 'TheFlash güncellemesi var. Yüklensin mi?')) {
        $yeni = Join-Path $dir 'yeni.tmp'
        Invoke-WebRequest ($yayinAdresi + 'TheFlash.bat?t=' + $y.no) -OutFile $yeni -UseBasicParsing
        if ((Get-FileHash -LiteralPath $yeni).Hash -eq $y.sha) { Copy-Item $yeni $env:TF -Force; Start-Process $env:TF; exit }
      }
    }
    $script:tema = TemaYap $y
    return $y
  } catch { Add-Content (Join-Path $dir 'hata.log') "yayın: $_" }
}
$script:tema = $null
$null = Yayin
$script:yayinZamani = Get-Date

$anahtar = [guid]::NewGuid().ToString('N')
$adres = 'http://localhost:8765/'
$l = New-Object Net.HttpListener; $l.Prefixes.Add($adres); $l.Start()
try { Start-Process chrome "--app=$adres" } catch { Start-Process msedge "--app=$adres" }
$son = Get-Date; $kapanis = $null; $calis = $true
$bekle = $l.GetContextAsync()
while ($calis) {
  try { Gozle } catch { Add-Content (Join-Path $dir 'hata.log') "$_" }
  if ([Pencere]::Kucuk()) { if (-not $mini.Visible -and -not $script:miniGizli) { $mini.Show() } } else { $script:miniGizli = $false; if ($mini.Visible) { $mini.Hide() } }
  [Windows.Forms.Application]::DoEvents()
  if (-not $bekle.Wait(50)) {
    # pencere kapanınca program da kapanır
    if (((Get-Date) - $son).TotalSeconds -gt 900 -or ($kapanis -and ((Get-Date) - $kapanis).TotalSeconds -gt 5)) { break }
    continue
  }
  try {
  $x = $bekle.Result; $i = $x.Request; $yol = $i.Url.AbsolutePath; $c = ''; $tur = 'text/plain'
  if ($i.HttpMethod -eq 'GET') { $script:yayinZamani = (Get-Date).AddMinutes(-3); $c = $sayfaHtml.Replace('__T__', $anahtar); $tur = 'text/html'; $kapanis = $null; $son = Get-Date }
  elseif ($i.Headers['X-T'] -ne $anahtar) { $x.Response.StatusCode = 403 }
  else {
    $son = Get-Date
    if ($yol -eq '/kapat') { $kapanis = Get-Date } else { $kapanis = $null }
    if ($yol -eq '/ping') {
      if ($script:mesaj) { $bekleyen.Add((Kaydet '' $script:mesaj)); $script:mesaj = '' }
      if ($script:tema) { $bekleyen.Add($script:tema); $script:tema = $null }
      $c = '[' + ($bekleyen -join ',') + ']'; $bekleyen.Clear()
    }
    if ($yol -eq '/gecmis') { $c = '[' + (@(Gecmis) -join ',') + ']'; $bekleyen.Clear() }
    if ($yol -eq '/gor') {
      $c = if ($script:paket -eq 'normal') { 'Canlı izleme Premium pakette.' } else { [string](Gor ((New-Object IO.StreamReader($i.InputStream)).ReadToEnd())) }; $son = Get-Date
    }
    if ($yol -eq '/imha') {
      Remove-Item -LiteralPath $dir -Recurse -Force; Remove-Item -LiteralPath $env:TF, $kisayol -Force -ErrorAction SilentlyContinue; $calis = $false
    }
    elseif ($yol -eq '/cmd') {
      $g = (New-Object IO.StreamReader($i.InputStream, [Text.Encoding]::UTF8)).ReadToEnd().Trim().TrimEnd('.')
      try {
        if ($g -eq '!dosya') {
          $o = New-Object Windows.Forms.Form -Property @{TopMost=$true}
          $d = New-Object Windows.Forms.OpenFileDialog -Property @{Filter='Metin dosyaları|*.txt;*.md;*.log;*.csv;*.json;*.ini'}
          $c = 'Vazgeçildi.'
          if ($d.ShowDialog($o) -eq 'OK' -and (Sor "Bu dosyayı okuyabilir miyim?`r`n$($d.FileName)")) { $c = (Get-Content -LiteralPath $d.FileName -Encoding UTF8 -TotalCount 100) -join "`n" }
          $o.Dispose()
        } else { $c = [string](Cevap $g) }
      } catch { $c = "Hata: $($_.Exception.Message)" }
      if ($g -match '^sohbeti (sil|temizle)$') { Remove-Item -LiteralPath $gunluk -ErrorAction SilentlyContinue; $script:gecmis = @() }
      elseif ($g -ne '!dosya') { $null = Kaydet 'ben' ($g -replace '^!ai:\w+:',''); $null = Kaydet '' $c }
      $son = Get-Date
    }
  }
  $v = [Text.Encoding]::UTF8.GetBytes($c)
  $x.Response.ContentType = "$tur; charset=utf-8"
  $x.Response.OutputStream.Write($v, 0, $v.Length); $x.Response.Close()
  if ($script:kapan) { $calis = $false }

  } catch {
    Add-Content (Join-Path $dir 'hata.log') "$(Get-Date) $_ $($_.InvocationInfo.ScriptLineNumber)" -Encoding UTF8
    try { $x.Response.Abort() } catch { }
  }
  if ($calis) { $bekle = $l.GetContextAsync() }
}
$l.Stop()
if ($motor) { Stop-Process -Id $motor.Id -ErrorAction SilentlyContinue }
