@echo off
chcp 65001 >nul
title Do An TTDH - Khoi dong he thong

echo ========================================
echo   DO AN TTDH - KHOI DONG HE THONG
echo ========================================
echo.

REM Kiem tra .env ton tai
if not exist ".env" (
    echo [LOI] Khong tim thay file .env
    echo Hay sao chep .env.example thanh .env va dien mat khau MySQL.
    echo.
    pause
    exit /b 1
)

REM Kiem tra Node.js
node --version >nul 2>&1
if errorlevel 1 (
    echo [LOI] Khong tim thay Node.js. Hay cai dat tai https://nodejs.org
    pause
    exit /b 1
)

REM Kiem tra node_modules
if not exist "node_modules" (
    echo [INFO] Cai dat dependencies lan dau...
    npm install
    echo.
)

echo [1/3] Khoi dong Media Server (port 8888)...
start "Media Server :8888" cmd /k "node image_server.js"

timeout /t 2 /nobreak >nul

echo [2/3] Khoi dong API Server (port 3000)...
start "API Server :3000" cmd /k "node api_server.js"

timeout /t 2 /nobreak >nul

echo [3/3] Chay Flutter tren Chrome...
echo.
echo ========================================
echo  Nhan Ctrl+C trong cua so Flutter de thoat
echo  Media Server va API Server chay rieng biet
echo ========================================
echo.
flutter run -d chrome

pause
