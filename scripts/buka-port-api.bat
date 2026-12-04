@echo off
rem Membuka port 8000 (server Laravel) agar APK di HP bisa login lewat Wi-Fi.
rem Klik dua kali file ini lalu pilih "Yes" pada dialog Administrator.
setlocal

net session >nul 2>&1
if %errorLevel% neq 0 (
  echo Meminta izin Administrator...
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)

netsh advfirewall firewall delete rule name="ToyStore API 8000" >nul 2>&1
netsh advfirewall firewall add rule name="ToyStore API 8000" dir=in action=allow protocol=TCP localport=8000 >nul
if %errorLevel% neq 0 (
  echo GAGAL membuka port 8000.
) else (
  echo Port 8000 sudah dibuka untuk jaringan lokal.
  echo HP dan komputer harus berada di Wi-Fi yang sama.
)

echo.
echo Menutup port ini lagi (jika perlu):
echo   netsh advfirewall firewall delete rule name="ToyStore API 8000"
echo.
pause
