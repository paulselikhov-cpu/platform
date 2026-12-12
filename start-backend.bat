@echo off
setlocal

if /i not "%BABICH_BACKEND_TERMINAL%"=="1" (
    set "BABICH_START_SCRIPT=%~f0"
    set "BABICH_BACKEND_TERMINAL=1"
    where wt.exe >nul 2>&1
    if not errorlevel 1 (
        echo Opening backend in Windows Terminal...
        start "" wt.exe -w new new-tab --title "BabichChat Backend" powershell.exe -NoExit -ExecutionPolicy Bypass -Command "& $env:BABICH_START_SCRIPT"
    ) else (
        echo Windows Terminal was not found. Opening backend in PowerShell...
        start "" powershell.exe -NoExit -ExecutionPolicy Bypass -Command "$host.UI.RawUI.WindowTitle='BabichChat Backend'; & $env:BABICH_START_SCRIPT"
    )
    exit /b 0
)

set "PROJECT_ROOT=%~dp0"
set "BABICH_APP_DIR=%PROJECT_ROOT%babich-app"

echo BabichChat backend launcher
echo Checking project files and Java...

if not exist "%BABICH_APP_DIR%\mvnw.cmd" (
    echo ERROR: Maven Wrapper was not found in "%BABICH_APP_DIR%".
    pause
    exit /b 1
)

where java.exe >nul 2>&1
if errorlevel 1 (
    echo ERROR: Java was not found in PATH.
    pause
    exit /b 1
)

where docker.exe >nul 2>&1
if errorlevel 1 (
    echo ERROR: Docker was not found in PATH.
    pause
    exit /b 1
)

echo Checking Docker Engine (timeout: 60 seconds)...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$p = Start-Process -FilePath $env:ComSpec -ArgumentList '/c docker info >nul 2>&1' -WindowStyle Hidden -PassThru; if (-not $p.WaitForExit(60000)) { & taskkill.exe /PID $p.Id /T /F >$null 2>&1; exit 2 }; exit $p.ExitCode"
if errorlevel 1 (
    echo ERROR: Docker Engine is not responding. Check Docker Desktop and try again.
    pause
    exit /b 1
)

set "COMPOSE_CMD=docker compose"
docker compose version >nul 2>&1
if errorlevel 1 (
    where docker-compose.exe >nul 2>&1
    if errorlevel 1 (
        echo ERROR: Docker Compose was not found.
        pause
        exit /b 1
    )
    set "COMPOSE_CMD=docker-compose"
)

cd /d "%PROJECT_ROOT%"
if errorlevel 1 (
    echo ERROR: Could not enter "%PROJECT_ROOT%".
    pause
    exit /b 1
)

echo Starting Docker Compose services...
%COMPOSE_CMD% up -d
if errorlevel 1 (
    echo ERROR: Could not start Docker containers.
    pause
    exit /b 1
)

echo Waiting for PostgreSQL...
set "WAIT_COUNT=0"
:wait_for_postgres
docker exec babich-postgres pg_isready -U chatuser -d chatdb >nul 2>&1
if not errorlevel 1 goto postgres_ready
set /a WAIT_COUNT+=1
if %WAIT_COUNT% GEQ 30 (
    echo ERROR: PostgreSQL did not become ready in time.
    pause
    exit /b 1
)
timeout /t 2 /nobreak >nul
goto wait_for_postgres

:postgres_ready
echo Docker containers are running and PostgreSQL is ready.

cd /d "%BABICH_APP_DIR%"
if errorlevel 1 (
    echo ERROR: Could not enter "%BABICH_APP_DIR%".
    pause
    exit /b 1
)

set "SPRING_JPA_HIBERNATE_DDL_AUTO=create"
set "JOKS_DEFAULT_PASSWORD=123456"
set "KISSKA_DEFAULT_PASSWORD=123456"
echo Starting backend with ddl-auto=create. Keep this window open while using the app.
echo Close this window or press Ctrl+C to stop the backend.
echo.
call mvnw.cmd spring-boot:run

echo.
echo Backend has stopped.
pause
