@echo off
rem Double-click to create or update the "+1 Wings Roadmap" project board from planning\project.json.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0project-board.ps1" %*
echo.
pause
