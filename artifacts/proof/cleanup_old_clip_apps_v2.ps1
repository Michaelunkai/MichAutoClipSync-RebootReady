$ErrorActionPreference='Continue'
$Adb='C:\Users\micha\AppData\Local\Android\platform-tools\adb.exe'
$Keep='com.mich.autoclipsync'
$Old=@('com.hermes.clipboardsync')
function Step([string]$s){Write-Host "`n==== $s ===="}
function A([object[]]$a){Write-Host ('ADB> '+($a -join ' ')); $o=& $Adb @a 2>&1 | Out-String -Width 240; if($o.Trim()){Write-Host $o.TrimEnd()}; Write-Host "EXIT=$LASTEXITCODE"; return $o}
Step 'connect via aadb and select device'
try{Load-FullPowerShellProfile}catch{}
aadb devices -l | Out-String -Width 240 | Write-Host
aadb connect | Out-String -Width 240 | Write-Host
aadb devices -l | Out-String -Width 240 | Write-Host
$devs=& $Adb devices -l | Out-String -Width 240; Write-Host $devs.TrimEnd()
$S=($devs -split "`r?`n" | ? {$_ -match '\sdevice\s|\tdevice(\s|$)'} | select -First 1) -replace '\s+device.*$',''
if(-not $S){Write-Host 'BLOCKER=NO_DEVICE'; exit 2}
Write-Host "SERIAL=$S"
Write-Host ('MODEL='+((& $Adb -s $S shell getprop ro.product.model) -join '').Trim())
Write-Host ('ANDROID='+((& $Adb -s $S shell getprop ro.build.version.release) -join '').Trim())
Step 'before packages'
$before=& $Adb -s $S shell pm list packages | Out-String -Width 240
($before -split "`r?`n" | ? {$_ -match 'mich|hermes|clip|autoclip'}) | % {Write-Host "MATCH_BEFORE=$_"}
foreach($p in @($Keep)+$Old){A @('-s',$S,'shell','pm','path',$p)|Out-Null}
Step 'uninstall previous created apps'
foreach($p in $Old){
  $po=& $Adb -s $S shell pm path $p 2>&1 | Out-String -Width 240
  if($po -match 'package:'){
    Write-Host "UNINSTALLING=$p"
    A @('-s',$S,'uninstall',$p)|Out-Null
    $po2=& $Adb -s $S shell pm path $p 2>&1 | Out-String -Width 240
    if($po2 -match 'package:'){
      Write-Host "STILL_INSTALLED_AFTER_ADB_UNINSTALL=$p; trying pm uninstall --user 0"
      A @('-s',$S,'shell','pm','uninstall','--user','0',$p)|Out-Null
    }
  } else {Write-Host "NOT_INSTALLED=$p"}
}
Step 'accessibility cleanup'
$enabled=((& $Adb -s $S shell settings get secure enabled_accessibility_services 2>$null) | Out-String).Trim()
Write-Host "ACCESSIBILITY_BEFORE=$enabled"
$parts=@(); if($enabled -and $enabled -ne 'null'){$parts=$enabled -split ':' | ? {$_ -and $_ -ne 'com.hermes.clipboardsync/com.hermes.clipboardsync.ClipAccessibilityService'}}
if($parts -notcontains 'com.mich.autoclipsync/com.mich.autoclipsync.ClipAccessibilityService'){$parts+='com.mich.autoclipsync/com.mich.autoclipsync.ClipAccessibilityService'}
$new=($parts|select -Unique) -join ':'
A @('-s',$S,'shell','settings','put','secure','enabled_accessibility_services',$new)|Out-Null
A @('-s',$S,'shell','settings','put','secure','accessibility_enabled','1')|Out-Null
Write-Host ('ACCESSIBILITY_AFTER='+(((& $Adb -s $S shell settings get secure enabled_accessibility_services 2>$null)|Out-String).Trim()))
Step 'delete project installer APK files from Android public storage'
$find='find /sdcard/Download /sdcard/Documents -maxdepth 3 -type f \( -iname "*HermesClipboardSync*.apk" -o -iname "*MichAutoClipSync*.apk" -o -iname "*clipboardsync*.apk" -o -iname "*autoclipsync*.apk" \) 2>/dev/null'
$files=& $Adb -s $S shell $find 2>$null | % {$_.Trim()} | ? {$_}
if($files){foreach($f in $files){Write-Host "DELETE_INSTALLER_APK=$f"; A @('-s',$S,'shell','rm','-f',$f)|Out-Null}} else {Write-Host 'NO_PROJECT_INSTALLER_APKS_FOUND'}
Step 'launch latest and verify'
A @('-s',$S,'shell','am','start','-S','-n','com.mich.autoclipsync/.MainActivity')|Out-Null
Start-Sleep -Seconds 1
$focus=& $Adb -s $S shell dumpsys window | Select-String -Pattern 'mCurrentFocus|mFocusedApp' | Out-String -Width 240
Write-Host $focus.TrimEnd()
$after=& $Adb -s $S shell pm list packages | Out-String -Width 240
($after -split "`r?`n" | ? {$_ -match 'mich|hermes|clip|autoclip'}) | % {Write-Host "MATCH_AFTER=$_"}
$keepPath=& $Adb -s $S shell pm path $Keep 2>&1 | Out-String -Width 240
Write-Host "KEEP_PATH=$($keepPath.Trim())"
$oldRemain=@(); foreach($p in $Old){$x=& $Adb -s $S shell pm path $p 2>&1 | Out-String -Width 240; if($x -match 'package:'){$oldRemain+=$p}; Write-Host "OLD_PATH_$p=$($x.Trim())"}
$left=& $Adb -s $S shell $find 2>$null | % {$_.Trim()} | ? {$_}
Write-Host "KEEP_PACKAGE_INSTALLED=$($keepPath -match 'package:')"
Write-Host "OLD_PACKAGES_REMAINING=$($oldRemain -join ',')"
Write-Host "LATEST_APP_FOREGROUND=$($focus -match 'com\.mich\.autoclipsync')"
Write-Host "PROJECT_INSTALLER_APKS_REMAINING=$($left -join ',')"
if(($keepPath -match 'package:') -and -not $oldRemain -and ($focus -match 'com\.mich\.autoclipsync') -and -not $left){exit 0}else{exit 1}
