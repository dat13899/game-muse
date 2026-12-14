@echo off
setlocal
set "PROJ=%~dp0"
if "%PROJ:~-1%"=="\" set "PROJ=%PROJ:~0,-1%"

echo ============================================================
echo   GAME MUSE - TU DONG TAI VA DUNG MAP 3D TU OPENSTREETMAP
echo ============================================================
echo.
echo Dan 1 trong cac dinh dang sau:
echo   - Link F4Map:      https://demo.f4map.com/#lat=21.0288&lon=105.8525^&zoom=17
echo   - Link Google Maps: https://www.google.com/maps/@21.0288,105.8525,17z
echo   - Toa do lat, lon: 21.0288, 105.8525
echo.
set "LOC_INPUT="
set /p "LOC_INPUT=Nhap link hoac toa do (bo trong = Van Mieu 21.0322, 105.8350): "
if "%LOC_INPUT%"=="" set "LOC_INPUT=21.0322, 105.8350"

set "AREA_KM2="
set /p "AREA_KM2=Nhap dien tich km2 (vi du 1.0 hoac 2.0, mac dinh 1.5): "
if "%AREA_KM2%"=="" set "AREA_KM2=1.5"

set "MAP_NAME="
set /p "MAP_NAME=Ten hien thi tren HUD (Enter de tu dat theo toa do): "

echo.
echo Dang tai du lieu OSM va tu dong dung map 3D...
if "%MAP_NAME%"=="" (
    python "%PROJ%\tools\fetch_osm_map.py" --url "%LOC_INPUT%" --area-km2 %AREA_KM2%
) else (
    python "%PROJ%\tools\fetch_osm_map.py" --url "%LOC_INPUT%" --area-km2 %AREA_KM2% --name "%MAP_NAME%"
)

if errorlevel 1 (
    echo.
    echo [LOI] Khong tai duoc du lieu OSM. Kiem tra lai link/toa do hoac ket noi mang.
    pause
    exit /b 1
)

echo.
echo Xong! Dang mo game voi map moi...
call "%PROJ%\run_game.bat"
