@echo off
setlocal
cd /d "%~dp0.."
title Firebase setup - Smart Communication

echo.
echo === 1/4  Checking Node.js ===
where node >nul 2>nul
if errorlevel 1 (
  echo Node.js is not installed. Install the LTS version from nodejs.org,
  echo then double-click this file again.
  start https://nodejs.org
  pause
  exit /b 1
)
node --version

echo.
echo === 2/4  Firebase CLI ===
set "FB=firebase"
where firebase >nul 2>nul
if errorlevel 1 (
  echo Installing firebase-tools, this takes a minute...
  call npm install -g firebase-tools
  if errorlevel 1 ( echo Install failed. & pause & exit /b 1 )
  set "FB=%APPDATA%\npm\firebase.cmd"
)

echo.
echo === 3/4  Sign in ===
echo A browser opens. Sign in with the Google account that can edit
echo the Firebase project smart-communication-fyp.
call "%FB%" login
if errorlevel 1 ( echo Sign-in failed. & pause & exit /b 1 )

echo.
echo === 4/4  Publish rules and turn on auto-publish ===
call "%FB%" deploy --only firestore:rules --project smart-communication-fyp
if errorlevel 1 ( echo Publishing failed, see the message above. & pause & exit /b 1 )
copy /y "tool\git-hooks\pre-push" ".git\hooks\pre-push" >nul
if errorlevel 1 ( echo Could not install the git hook. & pause & exit /b 1 )

echo.
echo Done. The rules are live, and from now on every push that changes
echo firestore.rules publishes it automatically.
echo Restart GitHub Desktop once so it can find the Firebase CLI.
pause
