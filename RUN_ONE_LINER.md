# Run one-liner

Use this one-liner on the Windows desktop to start the final tray executable from this project folder:

```powershell
Start-Process -FilePath 'F:\study\Windows\Applications\Mobile\Android\Clipboard\Sync\TrayApps\MichAutoClipSync-RebootReady\MichAutoClipSyncTray.exe'
```

The installer also registers the same executable as the `MichAutoClipSync Tray` Windows logon scheduled task so it starts again after Windows reboot/logon. The Android companion app is installed as `com.mich.autoclipsync`; the tray runner reconnects ADB and starts the phone bridge service each time it runs.
