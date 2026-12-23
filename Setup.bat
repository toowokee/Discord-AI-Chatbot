@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title Discord-AI-Chatbot Setup

set "ENV_KEY=OLLAMA_MODEL"
set "CTX_KEY=OLLAMA_NUM_CTX"

echo ==========================================
echo       Discord-AI-Chatbot Setup
echo ==========================================
echo.

set "PYTHON_CMD="
set "PYTHON_ARGS="
where python >nul 2>&1
if not errorlevel 1 (
    python -c "import sys; sys.exit(0)" >nul 2>&1
    if not errorlevel 1 set "PYTHON_CMD=python"
)
if not defined PYTHON_CMD (
    where py >nul 2>&1
    if not errorlevel 1 (
        py -3 -c "import sys; sys.exit(0)" >nul 2>&1
        if not errorlevel 1 (
            set "PYTHON_CMD=py"
            set "PYTHON_ARGS=-3"
        )
    )
)
if not defined PYTHON_CMD (
    echo Python is not installed.
    echo Install Python 3 from https://www.python.org/
    pause
    exit /b 1
)

set "OLLAMA="
where ollama >nul 2>&1
if not errorlevel 1 (
    set "OLLAMA=ollama"
) else (
    set "OLLAMA_EXE=%LOCALAPPDATA%\Programs\Ollama\ollama.exe"
    if exist "%OLLAMA_EXE%" set "OLLAMA=%OLLAMA_EXE%"
)

if not defined OLLAMA (
    where winget >nul 2>&1
    if errorlevel 1 (
        echo Ollama is not installed and winget is missing.
        echo Install Ollama from https://ollama.com/download or install App Installer from the Microsoft Store.
        pause
        exit /b 1
    )
    echo Installing Ollama...
    winget install --id Ollama.Ollama -e --accept-package-agreements --accept-source-agreements
    if errorlevel 1 (
        echo Ollama installation failed.
        pause
        exit /b 1
    )
    set "OLLAMA_EXE=%LOCALAPPDATA%\Programs\Ollama\ollama.exe"
    if exist "%OLLAMA_EXE%" (
        set "OLLAMA=%OLLAMA_EXE%"
    ) else (
        set "OLLAMA=ollama"
    )
)

echo.
echo Checking Ollama...
"%OLLAMA%" --version >nul 2>&1
if errorlevel 1 (
    echo Ollama isn't available. Restart your terminal and try again.
    pause
    exit /b 1
)

"%OLLAMA%" list >nul 2>&1
if errorlevel 1 (
    echo Starting Ollama server...
    start "" /min "%OLLAMA%" serve
    set /a OLLAMA_TRIES=0
    goto WAIT_OLLAMA
)
goto OLLAMA_READY

:WAIT_OLLAMA
set /a OLLAMA_TRIES+=1
timeout /t 2 /nobreak >nul
"%OLLAMA%" list >nul 2>&1
if not errorlevel 1 goto OLLAMA_READY
if %OLLAMA_TRIES% LSS 15 goto WAIT_OLLAMA
echo Could not connect to the Ollama server. Open Ollama and try again.
pause
exit /b 1

:OLLAMA_READY
echo.
echo ==========================================
echo Detecting the optimal AI model for your PC hardware
echo ==========================================
echo.

rem Run hardware detection as an encoded PowerShell command that writes
rem a single unwrapped ASCII line directly to HW_RESULT.
set "MODEL="
set "NUM_CTX="
set "HW_RESULT=%TEMP%\DiscordAI_Hardware_%RANDOM%.txt"
powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand JABFAHIAcgBvAHIAQQBjAHQAaQBvAG4AUAByAGUAZgBlAHIAZQBuAGMAZQA9ACcAUwBpAGwAZQBuAHQAbAB5AEMAbwBuAHQAaQBuAHUAZQAnADsAaQBmACgALQBuAG8AdAAgACQAZQBuAHYAOgBIAFcAXwBSAEUAUwBVAEwAVAApAHsAZQB4AGkAdAAgADEAfQA7ACQAYwBzAD0ARwBlAHQALQBDAGkAbQBJAG4AcwB0AGEAbgBjAGUAIABXAGkAbgAzADIAXwBDAG8AbQBwAHUAdABlAHIAUwB5AHMAdABlAG0AfABTAGUAbABlAGMAdAAtAE8AYgBqAGUAYwB0ACAALQBGAGkAcgBzAHQAIAAxADsAJABvAHMAPQBHAGUAdAAtAEMAaQBtAEkAbgBzAHQAYQBuAGMAZQAgAFcAaQBuADMAMgBfAE8AcABlAHIAYQB0AGkAbgBnAFMAeQBzAHQAZQBtAHwAUwBlAGwAZQBjAHQALQBPAGIAagBlAGMAdAAgAC0ARgBpAHIAcwB0ACAAMQA7ACQAYwBwAHUAPQBHAGUAdAAtAEMAaQBtAEkAbgBzAHQAYQBuAGMAZQAgAFcAaQBuADMAMgBfAFAAcgBvAGMAZQBzAHMAbwByAHwAUwBlAGwAZQBjAHQALQBPAGIAagBlAGMAdAAgAC0ARgBpAHIAcwB0ACAAMQA7AGkAZgAoAC0AbgBvAHQAIAAkAGMAcwAgAC0AbwByACAALQBuAG8AdAAgACQAbwBzACkAewBlAHgAaQB0ACAAMQB9ADsAJAB0AG8AdABhAGwAPQBbAG0AYQB0AGgAXQA6ADoAUgBvAHUAbgBkACgAJABjAHMALgBUAG8AdABhAGwAUABoAHkAcwBpAGMAYQBsAE0AZQBtAG8AcgB5AC8AMQBHAEIALAAxACkAOwAkAGYAcgBlAGUAPQBbAG0AYQB0AGgAXQA6ADoAUgBvAHUAbgBkACgAJABvAHMALgBGAHIAZQBlAFAAaAB5AHMAaQBjAGEAbABNAGUAbQBvAHIAeQAvADEATQBCACwAMQApADsAJABjAG8AcgBlAHMAPQBpAGYAKAAkAGMAcAB1ACAALQBhAG4AZAAgACQAYwBwAHUALgBOAHUAbQBiAGUAcgBPAGYAQwBvAHIAZQBzACkAewBbAGkAbgB0AF0AJABjAHAAdQAuAE4AdQBtAGIAZQByAE8AZgBDAG8AcgBlAHMAfQBlAGwAcwBlAHsAMAB9ADsAJAB0AGgAcgBlAGEAZABzAD0AaQBmACgAJABjAHAAdQAgAC0AYQBuAGQAIAAkAGMAcAB1AC4ATgB1AG0AYgBlAHIATwBmAEwAbwBnAGkAYwBhAGwAUAByAG8AYwBlAHMAcwBvAHIAcwApAHsAWwBpAG4AdABdACQAYwBwAHUALgBOAHUAbQBiAGUAcgBPAGYATABvAGcAaQBjAGEAbABQAHIAbwBjAGUAcwBzAG8AcgBzAH0AZQBsAHMAZQB7ADAAfQA7ACQAYwBwAHUATgBhAG0AZQA9AGkAZgAoACQAYwBwAHUAIAAtAGEAbgBkACAAJABjAHAAdQAuAE4AYQBtAGUAKQB7ACgAWwBzAHQAcgBpAG4AZwBdACQAYwBwAHUALgBOAGEAbQBlACkALgBUAHIAaQBtACgAKQAgAC0AcgBlAHAAbABhAGMAZQAgACcAWwBcAHIAXABuAHwAXQArACcALAAnACAAJwB9AGUAbABzAGUAewAnACcAfQA7AGkAZgAoAC0AbgBvAHQAIAAkAGMAcAB1AE4AYQBtAGUAKQB7ACQAYwBwAHUATgBhAG0AZQA9ACcAVQBuAGsAbgBvAHcAbgAnAH0AOwAkAGcAcAB1AHMAPQBAACgARwBlAHQALQBDAGkAbQBJAG4AcwB0AGEAbgBjAGUAIABXAGkAbgAzADIAXwBWAGkAZABlAG8AQwBvAG4AdAByAG8AbABsAGUAcgApADsAJABnAHAAdQBOAGEAbQBlAHMAPQBAACgAKQA7ACQAZABlAGQAaQBjAGEAdABlAGQAPQAwADsAZgBvAHIAZQBhAGMAaAAoACQAZwAgAGkAbgAgACQAZwBwAHUAcwApAHsAaQBmACgAJABnAC4ATgBhAG0AZQApAHsAJABnAHAAdQBOAGEAbQBlAHMAKwA9ACgAKABbAHMAdAByAGkAbgBnAF0AJABnAC4ATgBhAG0AZQApAC4AVAByAGkAbQAoACkAIAAtAHIAZQBwAGwAYQBjAGUAIAAnAFsAXAByAFwAbgB8AF0AKwAnACwAJwAgACcAKQB9ADsAaQBmACgAJABnAC4AQQBkAGEAcAB0AGUAcgBSAEEATQAgAC0AYQBuAGQAIABbAGQAbwB1AGIAbABlAF0AJABnAC4AQQBkAGEAcAB0AGUAcgBSAEEATQAgAC0AZwB0ACAAMAApAHsAJABnAGIAPQBbAG0AYQB0AGgAXQA6ADoARgBsAG8AbwByACgAWwBkAG8AdQBiAGwAZQBdACQAZwAuAEEAZABhAHAAdABlAHIAUgBBAE0ALwAxAEcAQgApADsAaQBmACgAJABnAGIAIAAtAGcAdAAgACQAZABlAGQAaQBjAGEAdABlAGQAKQB7ACQAZABlAGQAaQBjAGEAdABlAGQAPQAkAGcAYgB9AH0AfQA7ACQAbgB2AHMAPQBHAGUAdAAtAEMAbwBtAG0AYQBuAGQAIABuAHYAaQBkAGkAYQAtAHMAbQBpAC4AZQB4AGUAIAAtAEUAcgByAG8AcgBBAGMAdABpAG8AbgAgAFMAaQBsAGUAbgB0AGwAeQBDAG8AbgB0AGkAbgB1AGUAOwBpAGYAKAAkAG4AdgBzACkAewB0AHIAeQB7ACQAbgB2AD0AJgAgACQAbgB2AHMALgBTAG8AdQByAGMAZQAgAC0ALQBxAHUAZQByAHkALQBnAHAAdQA9AG0AZQBtAG8AcgB5AC4AdABvAHQAYQBsACAALQAtAGYAbwByAG0AYQB0AD0AYwBzAHYALABuAG8AaABlAGEAZABlAHIALABuAG8AdQBuAGkAdABzACAAMgA+ACQAbgB1AGwAbAB8AFMAZQBsAGUAYwB0AC0ATwBiAGoAZQBjAHQAIAAtAEYAaQByAHMAdAAgADEAOwBpAGYAKAAkAG4AdgAgAC0AbQBhAHQAYwBoACAAJwBeAFwAcwAqACgAXABkACsAKQAnACkAewAkAG4AZwBiAD0AWwBtAGEAdABoAF0AOgA6AEYAbABvAG8AcgAoAFsAaQBuAHQAXQAkAE0AYQB0AGMAaABlAHMAWwAxAF0ALwAxADAAMgA0ACkAOwBpAGYAKAAkAG4AZwBiACAALQBnAHQAIAAkAGQAZQBkAGkAYwBhAHQAZQBkACkAewAkAGQAZQBkAGkAYwBhAHQAZQBkAD0AJABuAGcAYgB9AH0AfQBjAGEAdABjAGgAewB9AH0AOwAkAGcAcAB1AD0AKAAkAGcAcAB1AE4AYQBtAGUAcwAgAC0AagBvAGkAbgAgACcALAAgACcAKQAgAC0AcgBlAHAAbABhAGMAZQAgACcAWwBcAHIAXABuAHwAXQArACcALAAnACAAJwA7AGkAZgAoAC0AbgBvAHQAIAAkAGcAcAB1ACkAewAkAGcAcAB1AD0AJwBVAG4AawBuAG8AdwBuACAALwAgAG4AbwB0ACAAZABlAHQAZQBjAHQAZQBkACcAfQA7ACQAZgBhAG0AaQBsAHkAPQAnAE8AdABoAGUAcgAnADsAaQBmACgAJABnAHAAdQAgAC0AbQBhAHQAYwBoACAAJwBOAFYASQBEAEkAQQAnACkAewAkAGYAYQBtAGkAbAB5AD0AJwBOAFYASQBEAEkAQQAnAH0AZQBsAHMAZQBpAGYAKAAkAGcAcAB1ACAALQBtAGEAdABjAGgAIAAnAEEATQBEAHwAUgBhAGQAZQBvAG4AJwApAHsAJABmAGEAbQBpAGwAeQA9ACcAQQBNAEQAJwB9AGUAbABzAGUAaQBmACgAJABnAHAAdQAgAC0AbQBhAHQAYwBoACAAJwBJAG4AdABlAGwAfABBAHIAYwB8AFUASABEAHwASQByAGkAcwAnACkAewAkAGYAYQBtAGkAbAB5AD0AJwBJAG4AdABlAGwAJwB9ADsAJABtAG8AZABlAGwAPQAnAHEAdwBlAG4AMgAuADUAOgAxAC4ANQBiACcAOwAkAGMAdAB4AD0ANAAwADkANgA7ACQAcgBlAGEAcwBvAG4APQAnAEMAbwBuAHMAZQByAHYAYQB0AGkAdgBlACAAbABvAHcALQByAGUAcwBvAHUAcgBjAGUAIABzAGUAbABlAGMAdABpAG8AbgAnADsAaQBmACgAJABmAHIAZQBlACAALQBnAGUAIAAxADIAIAAtAGEAbgBkACAAJAB0AG8AdABhAGwAIAAtAGcAZQAgADIANAAgAC0AYQBuAGQAIAAkAGMAbwByAGUAcwAgAC0AZwBlACAANgApAHsAJABtAG8AZABlAGwAPQAnAHEAdwBlAG4AMgAuADUAOgA3AGIAJwA7ACQAYwB0AHgAPQA4ADEAOQAyADsAJAByAGUAYQBzAG8AbgA9ACcAQQB0ACAAbABlAGEAcwB0ACAAMQAyACAARwBCACAAYQB2AGEAaQBsAGEAYgBsAGUAIABSAEEATQAsACAAMgA0ACAARwBCACAAaQBuAHMAdABhAGwAbABlAGQAIABSAEEATQAsACAAYQBuAGQAIAA2ACAAQwBQAFUAIABjAG8AcgBlAHMAJwB9AGUAbABzAGUAaQBmACgAJABmAHIAZQBlACAALQBnAGUAIAA3ACAALQBhAG4AZAAgACQAdABvAHQAYQBsACAALQBnAGUAIAAxADYAIAAtAGEAbgBkACAAJABjAG8AcgBlAHMAIAAtAGcAZQAgADQAKQB7ACQAbQBvAGQAZQBsAD0AJwBxAHcAZQBuADIALgA1ADoAMwBiACcAOwAkAGMAdAB4AD0ANAAwADkANgA7ACQAcgBlAGEAcwBvAG4APQAnAEIAYQBsAGEAbgBjAGUAZAAgAHMAZQBsAGUAYwB0AGkAbwBuACAAYgBhAHMAZQBkACAAbwBuACAAYQB2AGEAaQBsAGEAYgBsAGUAIABSAEEATQAgAGEAbgBkACAAQwBQAFUAIABjAG8AcgBlAHMAJwB9ADsAaQBmACgAJABmAHIAZQBlACAALQBsAHQAIAA0ACkAewAkAG0AbwBkAGUAbAA9ACcAcQB3AGUAbgAyAC4ANQA6ADEALgA1AGIAJwA7ACQAYwB0AHgAPQAyADAANAA4ADsAJAByAGUAYQBzAG8AbgA9ACcATABlAHMAcwAgAHQAaABhAG4AIAA0ACAARwBCACAAYwB1AHIAcgBlAG4AdABsAHkAIABhAHYAYQBpAGwAYQBiAGwAZQAgAFIAQQBNACcAfQA7AGkAZgAoACQAYwBvAHIAZQBzACAALQBsAHQAIAA0ACAALQBhAG4AZAAgACQAbQBvAGQAZQBsACAALQBlAHEAIAAnAHEAdwBlAG4AMgAuADUAOgA3AGIAJwApAHsAJABtAG8AZABlAGwAPQAnAHEAdwBlAG4AMgAuADUAOgAzAGIAJwA7ACQAYwB0AHgAPQA0ADAAOQA2ADsAJAByAGUAYQBzAG8AbgA9ACcAUgBlAGQAdQBjAGUAZAAgAG0AbwBkAGUAbAAgAGYAbwByACAAYQAgAEMAUABVACAAdwBpAHQAaAAgAGYAZQB3AGUAcgAgAHQAaABhAG4AIAA0ACAAYwBvAHIAZQBzACcAfQA7ACQAdgByAGEAbQA9AGkAZgAoACQAZABlAGQAaQBjAGEAdABlAGQAIAAtAGcAdAAgADAAKQB7ACIAJABkAGUAZABpAGMAYQB0AGUAZAAgAEcAQgAiAH0AZQBsAHMAZQB7ACcATgBvAHQAIAByAGUAcABvAHIAdABlAGQAJwB9ADsAJAByAGUAYQBzAG8AbgA9ACQAcgBlAGEAcwBvAG4AIAAtAHIAZQBwAGwAYQBjAGUAIAAnAFsAXAByAFwAbgB8AF0AKwAnACwAJwAgACcAOwAkAGwAaQBuAGUAPQAoACQAbQBvAGQAZQBsACwAJABjAHQAeAAsACQAdABvAHQAYQBsACwAJABmAHIAZQBlACwAJABjAG8AcgBlAHMALAAkAHQAaAByAGUAYQBkAHMALAAkAGYAYQBtAGkAbAB5ACwAJABjAHAAdQBOAGEAbQBlACwAJABnAHAAdQAsACQAdgByAGEAbQAsACQAcgBlAGEAcwBvAG4AKQAgAC0AagBvAGkAbgAgACcAfAAnADsAWwBJAE8ALgBGAGkAbABlAF0AOgA6AFcAcgBpAHQAZQBBAGwAbABUAGUAeAB0ACgAJABlAG4AdgA6AEgAVwBfAFIARQBTAFUATABUACwAJABsAGkAbgBlACwAWwBUAGUAeAB0AC4ARQBuAGMAbwBkAGkAbgBnAF0AOgA6AEEAUwBDAEkASQApAA== >nul 2>&1

if exist "%HW_RESULT%" (
    for /f "usebackq tokens=1-11 delims=|" %%A in ("%HW_RESULT%") do (
        set "MODEL=%%A"
        set "NUM_CTX=%%B"
        set "RAM_GB=%%C"
        set "FREE_RAM_GB=%%D"
        set "CPU_CORES=%%E"
        set "CPU_THREADS=%%F"
        set "GPU_TYPE=%%G"
        set "CPU_NAME=%%H"
        set "GPU_NAME=%%I"
        set "GPU_MEMORY=%%J"
        set "SELECTION_REASON=%%K"
    )
    del "%HW_RESULT%" >nul 2>&1
)

if not defined MODEL (
    echo Hardware detection was incomplete. Using lightweight defaults.
    set "MODEL=qwen2.5:1.5b"
    set "NUM_CTX=2048"
    set "RAM_GB=Unknown"
    set "FREE_RAM_GB=Unknown"
    set "CPU_CORES=Unknown"
    set "CPU_THREADS=Unknown"
    set "GPU_TYPE=Unknown"
    set "GPU_NAME=Unknown / not detected"
    set "GPU_MEMORY=Not reported"
    set "CPU_NAME=Unknown"
    set "SELECTION_REASON=Safe fallback because hardware detection failed"
)

echo CPU: %CPU_NAME%
echo CPU cores / threads: %CPU_CORES% / %CPU_THREADS%
echo Installed system RAM: %RAM_GB% GB
echo Currently available system RAM: %FREE_RAM_GB% GB
echo GPU: %GPU_NAME%
echo GPU family: %GPU_TYPE%
echo Reported dedicated GPU memory: %GPU_MEMORY%
echo.
echo Recommended model: %MODEL%
echo Context window: %NUM_CTX% tokens
echo Selection reason: %SELECTION_REASON%
echo.
echo Memory fit is estimated conservatively. Actual usage varies by model,
echo context length, GPU offload, and other apps running on your PC.
echo Ollama manages GPU offload automatically when supported.

echo.
echo Checking model...
set "MODEL_FOUND="
set "OLLAMA_LIST=%TEMP%\DiscordAI_Models_%RANDOM%.txt"
"%OLLAMA%" list > "%OLLAMA_LIST%" 2>nul
if exist "%OLLAMA_LIST%" (
    for /f "usebackq skip=1 tokens=1" %%M in ("%OLLAMA_LIST%") do if /i "%%M"=="%MODEL%" set "MODEL_FOUND=1"
    del "%OLLAMA_LIST%" >nul 2>&1
)
if defined MODEL_FOUND (
    echo Model already installed: %MODEL%
) else (
    echo Downloading recommended model %MODEL%...
    "%OLLAMA%" pull "%MODEL%"
    if errorlevel 1 (
        echo Model download failed.
        pause
        exit /b 1
    )
)

echo.
set "DISCORD_TOKEN="
set /p "DISCORD_TOKEN=Enter your Discord Bot Token: "
if not defined DISCORD_TOKEN (
    echo Discord bot token cannot be empty.
    pause
    exit /b 1
)

echo.
set "MODE_CONTROLLER_ID="
set /p "MODE_CONTROLLER_ID=Enter your Discord User ID: "
if not defined MODE_CONTROLLER_ID (
    echo Discord User ID cannot be empty.
    pause
    exit /b 1
)

echo.
echo Updating .env...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$tok=([string]$env:DISCORD_TOKEN).Trim();$cid=([string]$env:MODE_CONTROLLER_ID).Trim();if(-not $tok){Write-Host 'Discord bot token cannot be empty.';exit 1};if($cid -notmatch '^\d+$'){Write-Host 'Discord User ID must contain only digits.';exit 1};$dir=(Get-Location).ProviderPath;$p=Join-Path $dir '.env';$ex=Join-Path $dir 'example.env';$s=[ordered]@{$env:ENV_KEY=$env:MODEL;$env:CTX_KEY=$env:NUM_CTX;'DISCORD_TOKEN'=$tok;'MODE_CONTROLLER_ID'=$cid};$lines=New-Object System.Collections.Generic.List[string];if(Test-Path -LiteralPath $p){$raw=Get-Content -LiteralPath $p;if($null -ne $raw){foreach($x in @($raw)){$lines.Add([string]$x)}}}elseif(Test-Path -LiteralPath $ex){$raw=Get-Content -LiteralPath $ex;if($null -ne $raw){foreach($x in @($raw)){$lines.Add([string]$x)}}};foreach($k in $s.Keys){$pat='^\s*'+[regex]::Escape($k)+'\s*=';$found=$false;for($i=0;$i -lt $lines.Count;$i++){if($lines[$i] -match $pat){$lines[$i]=$k+'='+$s[$k];$found=$true}};if(-not $found){$lines.Add($k+'='+$s[$k])}};[IO.File]::WriteAllLines($p,$lines,(New-Object System.Text.UTF8Encoding($false)))"
if errorlevel 1 (
    echo Failed to update .env
    pause
    exit /b 1
)

echo.
echo Installing Python requirements...
if not exist requirements.txt (
    echo requirements.txt was not found.
    pause
    exit /b 1
)
%PYTHON_CMD% %PYTHON_ARGS% -m pip install --upgrade pip
%PYTHON_CMD% %PYTHON_ARGS% -m pip install -r requirements.txt
if errorlevel 1 (
    echo Failed to install Python requirements.
    pause
    exit /b 1
)

echo.
echo ==========================================
echo         Setup complete!
echo     Model in use: %MODEL%
echo     Context size: %NUM_CTX%
echo     Run Start.bat to start the bot!
echo         Have A Good Day
echo ==========================================
pause
endlocal
