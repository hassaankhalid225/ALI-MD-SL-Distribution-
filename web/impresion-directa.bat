@echo off
rem ============================================================
rem  ALI MD SL - impresion directa
rem  Crea en el escritorio el icono "ALI MD SL". Con ese icono el
rem  programa se abre en su propia ventana y, al pulsar Imprimir,
rem  la factura sale directamente por la impresora predeterminada
rem  de Windows, sin la ventana de impresion de Chrome.
rem ============================================================
setlocal
set "APP_URL=https://ali-md-sl-distribution.vercel.app"

set "BROWSER="
if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" set "BROWSER=%ProgramFiles%\Google\Chrome\Application\chrome.exe"
if not defined BROWSER if exist "%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe" set "BROWSER=%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe"
if not defined BROWSER if exist "%LocalAppData%\Google\Chrome\Application\chrome.exe" set "BROWSER=%LocalAppData%\Google\Chrome\Application\chrome.exe"
if not defined BROWSER if exist "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" set "BROWSER=%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe"
if not defined BROWSER if exist "%ProgramFiles%\Microsoft\Edge\Application\msedge.exe" set "BROWSER=%ProgramFiles%\Microsoft\Edge\Application\msedge.exe"
if not defined BROWSER goto nobrowser

rem Own browser profile: the direct printing option then also works while
rem Chrome is already open with other tabs.
set "BROWSER_PROFILE=%LocalAppData%\ALI-MD-SL\Navegador"
set "APP_ARGS=--kiosk-printing --no-first-run --no-default-browser-check --user-data-dir="%BROWSER_PROFILE%" --app=%APP_URL%"

powershell -NoProfile -ExecutionPolicy Bypass -Command "$l=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop')+'\ALI MD SL.lnk'); $l.TargetPath=$env:BROWSER; $l.Arguments=$env:APP_ARGS; $l.WorkingDirectory=(Split-Path $env:BROWSER); $l.IconLocation=$env:BROWSER+',0'; $l.Description='ALI MD SL - impresion directa'; $l.Save()"
if errorlevel 1 goto failed

echo.
echo  Listo. En el escritorio esta el icono "ALI MD SL".
echo  Abra el programa siempre con ese icono: al pulsar Imprimir, la
echo  factura sale directamente por la impresora predeterminada de Windows.
echo.
start "" "%BROWSER%" %APP_ARGS%
pause
exit /b 0

:nobrowser
echo.
echo  No se encontro Google Chrome ni Microsoft Edge en este ordenador.
echo.
pause
exit /b 1

:failed
echo.
echo  No se pudo crear el icono en el escritorio.
echo.
pause
exit /b 1
