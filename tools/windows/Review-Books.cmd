@echo off
setlocal
cd /d "%~dp0"
set "reviewer=%~dp0book_review.py"
if not exist "%reviewer%" set "reviewer=%~dp0..\book_review.py"
where py.exe >nul 2>nul
if errorlevel 1 (
  python "%reviewer%" %*
) else (
  py -3 "%reviewer%" %*
)
if errorlevel 1 echo Check the error above. The reviewer requires Python 3.10 or later.
pause
