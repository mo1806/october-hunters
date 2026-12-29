@echo off
rem The same game with the ordinary engine. It wants the big file next to itself: a second name for it takes no room.
cd /d "%~dp0"
if exist "plain\OctoberHunters.pck" del "plain\OctoberHunters.pck"
mklink /H "plain\OctoberHunters.pck" "OctoberHunters.pck" >nul 2>nul || copy /y "OctoberHunters.pck" "plain\OctoberHunters.pck" >nul
start "" "plain\OctoberHunters.exe"
