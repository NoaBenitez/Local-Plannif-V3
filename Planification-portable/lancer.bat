@echo off
chcp 65001 >nul 2>&1
title VRP Optimizer Pro v4
color 0A

echo.
echo  ======================================================
echo        VRP Optimizer Pro v4 - Lancement automatique
echo  ======================================================
echo.

REM ============================================================
REM  1. VERIFIER / INSTALLER PYTHON
REM ============================================================
python --version >nul 2>&1
if errorlevel 1 goto INSTALL_PYTHON
goto PYTHON_OK

:INSTALL_PYTHON
echo  [!] Python non detecte. Installation automatique...
echo.
winget install Python.Python.3.13 --accept-package-agreements --accept-source-agreements >nul 2>&1
if not errorlevel 1 (
    echo  [OK] Python installe via winget. REDEMARREZ CE SCRIPT.
    pause
    exit /b 0
)
echo  [!] winget indisponible. Telechargement direct de Python...
powershell -Command "Invoke-WebRequest -Uri 'https://www.python.org/ftp/python/3.13.2/python-3.13.2-amd64.exe' -OutFile '%TEMP%\python_install.exe'" 2>nul
if not exist "%TEMP%\python_install.exe" goto PYTHON_FAIL
echo  [!] Installation de Python en cours...
"%TEMP%\python_install.exe" /quiet InstallAllUsers=0 PrependPath=1 Include_pip=1
del "%TEMP%\python_install.exe" >nul 2>&1
echo  [OK] Python installe. REDEMARREZ CE SCRIPT.
pause
exit /b 0

:PYTHON_FAIL
echo.
echo  =============================================
echo   ERREUR : Impossible d'installer Python.
echo   Installez-le manuellement depuis :
echo   https://www.python.org/downloads/
echo   IMPORTANT : Cochez "Add to PATH"
echo  =============================================
pause
exit /b 1

:PYTHON_OK
for /f "tokens=2" %%V in ('python --version 2^>^&1') do echo  [OK] Python %%V detecte

REM ============================================================
REM  2. VERIFIER / INSTALLER LE VENV + DEPENDANCES
REM ============================================================
if exist "venv\Scripts\python.exe" goto VENV_OK

echo.
echo  [..] Premiere execution - Installation des dependances...
echo       Cela peut prendre 2-3 minutes.
echo.
python -m venv venv
if errorlevel 1 (
    echo  [!] Erreur creation venv
    pause
    exit /b 1
)
call venv\Scripts\activate.bat
echo  [..] Installation des packages Python...
venv\Scripts\python.exe -m pip install --upgrade pip >nul 2>&1
venv\Scripts\pip.exe install -r requirements.txt
if errorlevel 1 (
    echo  [!] Erreur installation dependances
    pause
    exit /b 1
)
echo.
echo  [OK] Dependances installees avec succes
goto VENV_DONE

:VENV_OK
echo  [OK] Environnement Python pret

:VENV_DONE
if not exist "uploads" mkdir uploads

REM ============================================================
REM  3. VERIFIER / LANCER OLLAMA (optionnel - pour l'IA)
REM ============================================================
echo.
tasklist /FI "IMAGENAME eq ollama.exe" 2>NUL | find /I "ollama.exe" >nul 2>&1
if not errorlevel 1 (
    echo  [OK] Ollama deja en cours d'execution
    goto OLLAMA_DONE
)

where ollama >nul 2>&1
if errorlevel 1 (
    echo  [i] Ollama non installe - l'analyse IA sera desactivee.
    echo      Pour l'activer : https://ollama.com/download
    goto OLLAMA_DONE
)

echo  [..] Demarrage d'Ollama en arriere-plan...
start /B "" ollama serve >nul 2>&1
timeout /t 3 /nobreak >nul
echo  [OK] Ollama demarre

ollama list 2>nul | find /I "gemma3:4b" >nul 2>&1
if not errorlevel 1 (
    echo  [OK] Modele gemma3:4b disponible
    goto OLLAMA_DONE
)

echo  [..] Telechargement du modele gemma3:4b (premiere fois, ~2.5 Go)...
ollama pull gemma3:4b
echo  [OK] Modele gemma3:4b pret

:OLLAMA_DONE

REM ============================================================
REM  4. LANCER L'APPLICATION + OUVRIR LE NAVIGATEUR
REM ============================================================
echo.
echo  ======================================================
echo     Demarrage du serveur...
echo     L'application va s'ouvrir dans votre navigateur.
echo.
echo     NE FERMEZ PAS CETTE FENETRE pendant l'utilisation.
echo     Pour arreter : fermez cette fenetre ou Ctrl+C.
echo  ======================================================
echo.

REM Ouvrir le navigateur apres 2 secondes
start "" cmd /c "timeout /t 2 /nobreak >nul && start http://localhost:5000"

REM Lancer Flask
venv\Scripts\python.exe app.py

pause
