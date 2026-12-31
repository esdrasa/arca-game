@echo off
cd /d "%~dp0"
set "ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk"
set "ANDROID_SDK_ROOT=%LOCALAPPDATA%\Android\Sdk"
set "JAVA_HOME=C:\Program Files\Android\Android Studio\jbr"
set "PATH=%JAVA_HOME%\bin;%ANDROID_HOME%\platform-tools;%ANDROID_HOME%\build-tools\36.1.0;%ANDROID_HOME%\cmdline-tools\latest\bin;%PATH%"
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"

if not exist "builds\android" mkdir "builds\android"
echo Exportando A Arca v1.0 Vertical para Android...
"%GODOT%" --headless --path . --export-debug "Android" "builds/android/A_Arca_Vertical_v1.0.apk"
if errorlevel 1 (
    echo Falha ao exportar APK!
    pause
    exit /b 1
)
echo.
echo APK gerado com sucesso em: %~dp0builds\android\A_Arca_Vertical_v1.0.apk
echo Se quiser instalar direto no celular via USB:
echo   adb install -r "builds\android\A_Arca_Vertical_v1.0.apk"
pause
