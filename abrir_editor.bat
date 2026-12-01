@echo off
rem Abre o projeto no editor do Godot 4.7.2 (F5 roda o jogo, F6 roda a cena aberta).
rem Procura o Godot nesta ordem: variavel GODOT, godot no PATH, pasta ao lado do repositorio.
setlocal
set "EXE=%GODOT%"
if not defined EXE for %%G in (godot.exe Godot_v4.7.2-stable_win64.exe) do if not defined EXE set "EXE=%%~$PATH:G"
if not defined EXE if exist "%~dp0..\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" set "EXE=%~dp0..\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not defined EXE (
  echo Godot 4.7.2 nao encontrado. Defina a variavel GODOT com o caminho do executavel.
  pause & exit /b 1
)
start "" "%EXE%" -e --path "%~dp0Projeto"
