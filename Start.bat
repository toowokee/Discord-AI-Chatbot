@echo off
setlocal EnableDelayedExpansion
cd /d "%~dp0"

title Made By @TooWoke
color 0A

set "OLLAMA_URL=http://localhost:11434"
set "OLLAMA_PID="
set "EXIT_CODE=0"

echo Starting Discord AI Bot...
echo.

set "OLLAMA="
where ollama.exe >nul 2>&1
if not errorlevel 1 (
    set "OLLAMA=ollama.exe"
) else (
    set "OLLAMA_EXE=%LOCALAPPDATA%\Programs\Ollama\ollama.exe"
    if exist "!OLLAMA_EXE!" set "OLLAMA=!OLLAMA_EXE!"
)
if not defined OLLAMA (
    echo [ERROR] Ollama not found.
    goto ERROR
)

set "PYTHON_CMD="
set "PYTHON_ARGS="
where python.exe >nul 2>&1
if not errorlevel 1 (
    python.exe -c "import sys; sys.exit(0)" >nul 2>&1
    if not errorlevel 1 set "PYTHON_CMD=python.exe"
)
if not defined PYTHON_CMD (
    where py.exe >nul 2>&1
    if not errorlevel 1 (
        py.exe -3 -c "import sys; sys.exit(0)" >nul 2>&1
        if not errorlevel 1 (
            set "PYTHON_CMD=py.exe"
            set "PYTHON_ARGS=-3"
        )
    )
)
if not defined PYTHON_CMD (
    echo [ERROR] Python not found.
    goto ERROR
)

if not exist "main.py" (
    echo [ERROR] main.py not found.
    goto ERROR
)

echo Checking Ollama...

curl.exe -fsS "%OLLAMA_URL%/api/tags" >nul 2>&1

if errorlevel 1 (
    echo Starting Ollama...

    for /f %%P in ('powershell -NoProfile -Command "(Start-Process -FilePath $env:OLLAMA -ArgumentList 'serve' -PassThru -WindowStyle Hidden).Id"') do (
        set "OLLAMA_PID=%%P"
    )

    if not defined OLLAMA_PID (
        echo [ERROR] Failed to start Ollama.
        goto ERROR
    )
)

echo Waiting for Ollama API...

set /a attempts=0

:WAIT
curl.exe -fsS "%OLLAMA_URL%/api/tags" >nul 2>&1

if not errorlevel 1 goto START_BOT

set /a attempts+=1

if !attempts! GEQ 45 (
    echo [ERROR] Ollama failed to respond.
    goto ERROR
)

timeout /t 2 /nobreak >nul
goto WAIT

:START_BOT
echo Ollama is ready.
echo.
echo Starting bot...
echo.

!PYTHON_CMD! !PYTHON_ARGS! -u main.py
set "EXIT_CODE=!errorlevel!"

goto CLEANUP

:ERROR
set "EXIT_CODE=1"

:CLEANUP
if defined OLLAMA_PID (
    echo.
    echo Stopping Ollama...
    taskkill /PID !OLLAMA_PID! /T /F >nul 2>&1
)

echo.
echo Bot stopped with exit code !EXIT_CODE!.
pause

exit /b !EXIT_CODE!
