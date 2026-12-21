@echo off
rem ALI MD SL - TPV (version web)
rem Abre el TPV en su propia ventana de Chrome que imprime las facturas
rem directamente en la impresora predeterminada, sin la vista previa de Chrome.
rem La primera vez crea tambien un acceso directo en el Escritorio.
setlocal
set "URL=https://ali-md-sl-distribution.vercel.app"
set "PROFILE=%LOCALAPPDATA%\ALI-MD-SL-TPV"

set "BROWSER="
for %%B in (
  "%ProgramFiles%\Google\Chrome\Application\chrome.exe"
  "%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe"
  "%LOCALAPPDATA%\Google\Chrome\Application\chrome.exe"
  "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe"
  "%ProgramFiles%\Microsoft\Edge\Application\msedge.exe"
) do if not defined BROWSER if exist "%%~B" set "BROWSER=%%~B"

if not defined BROWSER (
  echo No se ha encontrado Google Chrome ni Microsoft Edge en este equipo.
  pause
  exit /b 1
)

rem --kiosk-printing: imprime sin dialogo. Perfil propio para que funcione
rem aunque Chrome ya este abierto.
set "ARGS=--kiosk-printing --user-data-dir="%PROFILE%" --app=%URL%"

powershell -NoProfile -ExecutionPolicy Bypass -Command "$l = Join-Path ([Environment]::GetFolderPath('Desktop')) 'ALI MD SL - TPV.lnk'; if (-not (Test-Path $l)) { $s = (New-Object -ComObject WScript.Shell).CreateShortcut($l); $s.TargetPath = $env:BROWSER; $s.Arguments = $env:ARGS; $s.IconLocation = $env:BROWSER + ',0'; $s.Description = 'ALI MD SL - TPV'; $s.Save() }"

start "" "%BROWSER%" %ARGS%
endlocal
