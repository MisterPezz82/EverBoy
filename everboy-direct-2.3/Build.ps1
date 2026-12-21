$ErrorActionPreference='Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    if (!(Test-Path -LiteralPath 'app')) {New-Item -ItemType Directory -Path 'app' | Out-Null}
    & "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /optimize+ /target:winexe /platform:anycpu /codepage:65001 /win32icon:res/app.ico /out:"app\EverBoy Direct.exe" /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll /resource:res/gb.rtc,gb.rtc /resource:res/gbc.rtc,gbc.rtc /resource:res/gb.host,gb.host /resource:res/gbc.host,gbc.host /resource:res/gb.rbf,gb.rbf /resource:res/gbc.rbf,gbc.rbf /resource:res/banner.png,banner.png /resource:res/mk1.png,mk1.png /resource:res/dmg.png,dmg.png /resource:res/color.png,color.png /resource:res/tick.wav,tick.wav /resource:res/charge.wav,charge.wav /resource:res/fit.wav,fit.wav /resource:res/jam.wav,jam.wav /resource:res/hold.wav,hold.wav Press.cs Machine.cs Smash.cs Art.cs Converter.cs App.cs
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
} finally { Pop-Location }
