@echo off
cd /d "%~dp0..\.."
git remote set-url org https://github.com/SecureDatabase-Inc/Roblox-plus-one-wings.git
git add -A
git commit -m "chore(github): add assignment script and follow the repository rename"
git push org main
echo.
git log -1 --oneline
git remote -v
echo.
pause
