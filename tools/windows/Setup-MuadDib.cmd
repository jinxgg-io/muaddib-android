@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "REPO=https://github.com/jinxgg-io/muaddib-android.git"
set "PROJECT=%USERPROFILE%\Projects\muaddib-android"
set "STUDIO=%ProgramFiles%\Android\Android Studio\bin\studio64.exe"
if defined MUADDIB_PROJECT set "PROJECT=%MUADDIB_PROJECT%"
if defined MUADDIB_STUDIO set "STUDIO=%MUADDIB_STUDIO%"
if /I "%~1"=="--prepare" goto project
echo Muad'Dib - Windows Android development setup
echo This installs or updates stable Android Studio through WinGet.
echo Your project will open from "%PROJECT%".
echo Existing project files will never be overwritten.
choice /C YN /M "Proceed"
if errorlevel 2 exit /b 0
where winget.exe >nul 2>nul || goto manual
winget install --id Google.AndroidStudio --exact --source winget --interactive
if not exist "%STUDIO%" goto manual
where git.exe >nul 2>nul && goto project
winget install --id Git.Git --exact --source winget --interactive
set "PATH=%ProgramFiles%\Git\cmd;%PATH%"

:project
where git.exe >nul 2>nul || goto nogit
if exist "%PROJECT%\" goto check
git clone --branch main --single-branch "%REPO%" "%PROJECT%" || goto failed

:check
if not exist "%PROJECT%\.git" goto conflict
git -C "%PROJECT%" config --local --get remote.origin.url "^https://github[.]com/jinxgg-io/muaddib-android[.]git$" >nul
if errorlevel 1 goto conflict
if not exist "%PROJECT%\settings.gradle" goto conflict
if not exist "%PROJECT%\gradlew.bat" goto conflict
echo Project ready in "%PROJECT%"
if /I "%~1"=="--prepare" exit /b 0
echo Finish Studio's Standard setup wizard. Use SDK Manager to install
echo Android SDK Platform 35 and Android SDK Build-Tools 34.0.0.
echo Select JDK 17 for Gradle, then sync and run app on your phone.
echo Check Help ^> Check for Updates for the newest Google stable patch.
start "" "%STUDIO%" "%PROJECT%"
pause
exit /b 0

:manual
echo Download the current stable Windows installer from Google and rerun this file.
echo If Studio is in another location set MUADDIB_STUDIO to its studio64.exe path.
start "" "https://developer.android.com/studio"
goto failed
:nogit
echo Git was not found. Install Git for Windows and reopen this launcher.
goto failed
:conflict
echo Existing directory does not match the project. Nothing has been overwritten.
echo Set MUADDIB_PROJECT to a new folder or to the correct clone.
:failed
if /I not "%~1"=="--prepare" pause
exit /b 1
