@echo off
rem Atalho do projeto Misticos para o cmd do Windows.  Exemplo:  misticos testes
chcp 65001 >nul
set PYTHONIOENCODING=utf-8
where py >nul 2>nul
if %errorlevel%==0 (
  py -3 "%~dp0ferramentas\misticos.py" %*
) else (
  python "%~dp0ferramentas\misticos.py" %*
)
exit /b %errorlevel%
