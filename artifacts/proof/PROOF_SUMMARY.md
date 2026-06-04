# Reboot-ready proof summary

This project folder is the final `/study` packaging of the MichAutoClipSync Android/Windows clipboard tray app with the Windows reboot-ready launcher contract.

## Final Windows one-liner

```powershell
Start-Process -FilePath 'F:\study\Windows\Applications\Mobile\Android\Clipboard\Sync\TrayApps\MichAutoClipSync-RebootReady\MichAutoClipSyncTray.exe'
```

## Latest verification

- Exact one-liner launched the final repo-local executable.
- Running tray EXE path: `F:\study\Windows\Applications\Mobile\Android\Clipboard\Sync\TrayApps\MichAutoClipSync-RebootReady\MichAutoClipSyncTray.exe`
- Tray PID after one-liner test: `23084`
- Tray-owned runner PID after one-liner test: `6800`
- Runner command: `powershell.exe -STA -ExecutionPolicy Bypass -File "F:\study\Windows\Applications\Mobile\Android\Clipboard\Sync\TrayApps\MichAutoClipSync-RebootReady\Start-MichAutoClipSync.ps1"`
- Android model: `SM-S938B`
- Android version: `16`
- Android package: `com.mich.autoclipsync`
- Accessibility service: `com.mich.autoclipsync/com.mich.autoclipsync.ClipAccessibilityService`
- Scheduled task: `MichAutoClipSync Tray`
- Scheduled task target: `F:\study\Windows\Applications\Mobile\Android\Clipboard\Sync\TrayApps\MichAutoClipSync-RebootReady\MichAutoClipSyncTray.exe`
- Scheduled task Start In: `F:\study\Windows\Applications\Mobile\Android\Clipboard\Sync\TrayApps\MichAutoClipSync-RebootReady`
- Scheduled task trigger: `At logon time`

## Bidirectional sentinel proof after exact one-liner launch

- Windows → Android sentinel: `MICH_PC2ANDROID_b52ec6f8e45b405fbf2467b4b17233ec`
- Android bridge readback: exact same sentinel
- Result: `PC_TO_ANDROID_OK=True`

- Android companion UI copy → Windows sentinel: `MICH_ANDROIDCOPY_064ea0e8de1841129381bceca8027943`
- Windows clipboard readback: exact same sentinel
- Result: `ANDROID_COMPANION_COPY_TO_WINDOWS_OK=True`

## Android reboot resilience hardening

`Start-MichAutoClipSync.ps1` now retries ADB connection, refreshes the serial, recreates `adb forward tcp:18765 tcp:8765`, re-enables the accessibility-service setting, and starts `com.mich.autoclipsync/.ClipBridgeService` after bridge errors. This means the desktop tray runner can recover after the phone/ADB bridge disappears and comes back after Android reboot, without requiring a manual script edit.

## Exact proof logs copied into this folder

The raw live logs were copied into `artifacts/proof/` but `*.log` is intentionally ignored by git to avoid publishing transient clipboard/runtime noise. The most relevant logs are:

- `artifacts/proof/rebootready_install2.log`
- `artifacts/proof/rebootready_oneliner_test.log`
- `artifacts/proof/rebootready_verify_after_oneliner.log`
- `artifacts/proof/cleanup_old_clip_apps_v2.log`
