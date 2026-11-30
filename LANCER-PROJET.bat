@echo off
REM Double-cliquer pour lancer tout le projet (outils, AWS, GitHub, pipeline, tests, captures, destruction)
cd /d "%~dp0"
powershell -NoExit -ExecutionPolicy Bypass -File "%~dp0scripts\run-all.ps1" %*
