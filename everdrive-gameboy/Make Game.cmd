@echo off
setlocal
python "%~dp0tools\make_game.py" %*
if errorlevel 1 pause
