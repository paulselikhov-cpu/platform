@echo off
chcp 65001 >nul
setlocal

set "PROJECT_ROOT=%~dp0"
set "APP_DIR=%PROJECT_ROOT%babich-frontend"
set "DIST_DIR=%APP_DIR%\dist"
set "NGINX_CONTAINER=babich-nginx"
set "NGINX_PATH=/usr/share/nginx/babich-chat-next"

echo ==========================================
echo BabichChat Expo Web: build and stage
echo ==========================================
echo.

if not exist "%APP_DIR%\package.json" (
    echo ERROR: babich-frontend was not found at "%APP_DIR%".
    goto failed
)

where node >nul 2>&1
if errorlevel 1 (
    echo ERROR: Node.js was not found in PATH.
    echo Activate Node.js 22 manually, then run this script again.
    goto failed
)

for /f "delims=" %%V in ('node --version 2^>nul') do set "NODE_VERSION=%%V"
if not defined NODE_VERSION (
    echo ERROR: Could not read the Node.js version.
    goto failed
)

echo Using Node.js %NODE_VERSION%.
echo %NODE_VERSION% | findstr /r /c:"^v22\." >nul
if errorlevel 1 (
    echo ERROR: This workspace is configured for Node.js 22.
    echo Activate Node.js 22 manually, then run this script again.
    goto failed
)

where docker >nul 2>&1
if errorlevel 1 (
    echo ERROR: Docker was not found in PATH.
    goto failed
)

docker info >nul 2>&1
if errorlevel 1 (
    echo ERROR: Docker is not running.
    goto failed
)

cd /d "%APP_DIR%"
if errorlevel 1 (
    echo ERROR: Could not enter "%APP_DIR%".
    goto failed
)

if not exist "node_modules" (
    echo Installing Expo dependencies...
    call npm.cmd ci
    if errorlevel 1 (
        echo ERROR: Dependency installation failed.
        goto failed
    )
)

echo Building the Expo web app...
call npm.cmd run web:build
if errorlevel 1 (
    echo ERROR: Expo web build failed.
    goto failed
)

if not exist "%DIST_DIR%\index.html" (
    echo ERROR: Web build output was not found at "%DIST_DIR%".
    goto failed
)

echo Checking the Nginx container...
docker exec "%NGINX_CONTAINER%" mkdir -p "%NGINX_PATH%"
if errorlevel 1 (
    echo ERROR: Could not prepare the Expo staging directory in Nginx.
    echo Make sure the "%NGINX_CONTAINER%" container is running.
    goto failed
)

echo Copying the web build to the Expo staging path...
docker cp "%DIST_DIR%\." "%NGINX_CONTAINER%:%NGINX_PATH%/"
if errorlevel 1 (
    echo ERROR: Failed to copy the Expo web build.
    goto failed
)

docker exec "%NGINX_CONTAINER%" nginx -t
if errorlevel 1 (
    echo ERROR: Nginx configuration check failed; reload was skipped.
    goto failed
)

docker exec "%NGINX_CONTAINER%" nginx -s reload
if errorlevel 1 (
    echo ERROR: Nginx reload failed.
    goto failed
)

echo.
echo ==========================================
echo Expo web staging deployment completed.
echo Open: http://localhost/babich-chat-next/
echo Angular deployment was not replaced.
echo ==========================================
pause
exit /b 0

:failed
echo.
echo Expo web staging deployment did not complete.
pause
exit /b 1
