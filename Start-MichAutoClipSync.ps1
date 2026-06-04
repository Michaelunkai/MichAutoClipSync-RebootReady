param([int]$Port=18765,[int]$PhonePort=8765,[int]$IntervalMs=400,[string]$LogPath)
$ErrorActionPreference='Continue'
$Root=Split-Path -Parent $MyInvocation.MyCommand.Path
if(-not $LogPath){ $LogPath=Join-Path $Root 'artifacts\proof\sync-runner.log' }
New-Item -ItemType Directory -Force -Path (Split-Path -Path $LogPath) | Out-Null
function Log([string]$s){ $line=('{0:o} {1}' -f (Get-Date),$s); Add-Content -Path $LogPath -Value $line; Write-Host $line }
Add-Type -AssemblyName System.Windows.Forms | Out-Null
function Get-WinClip(){ try { $t=[System.Windows.Forms.Clipboard]::GetText(); if($null -eq $t){return ''}; return $t } catch { return '' } }
function Set-WinClip([string]$Text){ if([string]::IsNullOrEmpty($Text)){return}; [System.Windows.Forms.Clipboard]::SetText($Text) }
function Phone([string]$Method,[string]$Path,[string]$Body){
  $uri="http://127.0.0.1:$Port$Path"
  if($Method -eq 'POST'){
    return Invoke-WebRequest -UseBasicParsing -TimeoutSec 2 -Method Post -Uri $uri -Body ([Text.Encoding]::UTF8.GetBytes($Body)) -ContentType 'text/plain; charset=utf-8'
  }
  return Invoke-WebRequest -UseBasicParsing -TimeoutSec 2 -Method Get -Uri $uri
}
try { Load-FullPowerShellProfile } catch {}
$Adb='C:\Users\micha\AppData\Local\Android\platform-tools\adb.exe'
$script:Serial=''
$script:LastEnsure=[DateTime]::MinValue
function Get-Serial(){
  $devs=& $Adb devices | Out-String
  return (($devs -split "`r?`n" | Where-Object { $_ -match '\tdevice$' -or $_ -match '\sdevice\s' } | Select-Object -First 1) -replace '\s+device.*$','')
}
function Ensure-Bridge([string]$Reason){
  $now=Get-Date
  if(($now - $script:LastEnsure).TotalSeconds -lt 5){ return $false }
  $script:LastEnsure=$now
  Log "ENSURE_BRIDGE reason=$Reason"
  try { aadb connect | Out-String | ForEach-Object { if($_.Trim()){ Log $_ } } } catch { Log ('AADB_CONNECT_ERR '+$_.Exception.Message) }
  $script:Serial=Get-Serial
  if(-not $script:Serial){ Log 'NO_ADB_DEVICE_DURING_ENSURE'; return $false }
  Log "SERIAL=$script:Serial"
  try { & $Adb -s $script:Serial forward --remove tcp:$Port 2>$null | Out-Null } catch {}
  & $Adb -s $script:Serial forward tcp:$Port tcp:$PhonePort | Out-String | ForEach-Object { if($_.Trim()){ Log $_ } }
  & $Adb -s $script:Serial shell settings put secure enabled_accessibility_services 'com.mich.autoclipsync/com.mich.autoclipsync.ClipAccessibilityService' 2>$null | Out-Null
  & $Adb -s $script:Serial shell settings put secure accessibility_enabled 1 2>$null | Out-Null
  & $Adb -s $script:Serial shell am start-foreground-service -n com.mich.autoclipsync/.ClipBridgeService | Out-String | ForEach-Object { if($_.Trim()){ Log $_ } }
  Start-Sleep -Milliseconds 700
  try { $st=(Phone GET '/status' '').Content; Log ('STATUS '+$st); return $true } catch { Log ('STATUS_ERR '+$_.Exception.Message); return $false }
}
Log 'START'
[void](Ensure-Bridge 'startup')
$lastPc=Get-WinClip
try { $lastPhone=(Phone GET '/clip' '').Content; if($null -eq $lastPhone){$lastPhone=''} } catch { $lastPhone='' }
Log ('INIT pcLen='+$lastPc.Length+' phoneLen='+$lastPhone.Length)
$failCount=0
while($true){
  try{
    $ph=(Phone GET '/clip' '').Content; if($null -eq $ph){$ph=''}
    $pc=Get-WinClip
    $failCount=0
    if(-not [string]::IsNullOrEmpty($ph) -and $ph -ne $lastPhone -and $ph -ne $pc){
      Set-WinClip $ph; $lastPhone=$ph; $lastPc=$ph; Log ('PHONE_TO_PC len='+$ph.Length); Start-Sleep -Milliseconds $IntervalMs; continue
    }
    if(-not [string]::IsNullOrEmpty($pc) -and $pc -ne $lastPc -and $pc -ne $lastPhone){
      Phone POST '/clip' $pc | Out-Null; $lastPc=$pc; $lastPhone=$pc; Log ('PC_TO_PHONE len='+$pc.Length)
    }
    if($pc -eq $lastPhone){ $lastPc=$pc }
  } catch {
    $failCount++
    Log ('ERR count='+$failCount+' '+$_.Exception.Message)
    if($failCount -eq 1 -or $failCount % 5 -eq 0){ [void](Ensure-Bridge "loop_error_$failCount") }
  }
  Start-Sleep -Milliseconds $IntervalMs
}
