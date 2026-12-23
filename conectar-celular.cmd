@echo off
rem Enciende el backend y enlaza el celular por USB.
rem Hay que ejecutarlo de nuevo cada vez que se reconecta el cable.
setlocal
cd /d "%~dp0"
set "ADB="
for %%P in ("%ANDROID_HOME%" "C:\Android\Sdk" "%LOCALAPPDATA%\Android\Sdk") do (
  if not defined ADB if exist "%%~P\platform-tools\adb.exe" set "ADB=%%~P\platform-tools\adb.exe"
)
if not defined ADB for %%A in (adb.exe) do if not "%%~$PATH:A"=="" set "ADB=%%~$PATH:A"
if not defined ADB goto noadb
docker compose up -d --wait db backend || goto error
echo Esperando el celular: conectalo y desbloquealo...
"%ADB%" wait-for-usb-device || goto error
"%ADB%" reverse tcp:8090 tcp:8090 || goto error
echo.
echo LISTO: ya puedes pulsar Sincronizar en la app.
pause
exit /b 0
:noadb
echo.
echo ERROR: no encontre adb. Instala el SDK de Android (platform-tools).
pause
exit /b 1
:error
echo.
echo ERROR: revisa que Docker Desktop este abierto y el celular autorizado.
pause
exit /b 1
