@echo off
setlocal

rem Ask Expo to shorten CMake object paths in all native modules for this build.
set "ORG_GRADLE_PROJECT_expo.android.cmakeObjectPathMax=250"

call "%~dp0run-babich-chat-expo-android.bat" release
exit /b %errorlevel%
