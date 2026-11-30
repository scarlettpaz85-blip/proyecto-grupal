@echo off
REM Peluditos Pet Chile - enciende los 4 componentes al arrancar el servidor.
REM SQL Server y PostgreSQL ya arrancan solos como servicios de Windows.
REM Uso: copiar a C:\peluditos\iniciar-todo.bat y registrar la tarea programada
REM (ver Docs/Manual-Tecnico.md, seccion 5.1). No contiene contrasenas:
REM cada componente lee las suyas desde su propio .env.

REM 1. Flowable (Tomcat)
cd /d C:\apache-tomcat-10.1.62\bin
call startup.bat
timeout /t 90 /nobreak >nul

REM 2. Web service
start "WS" /min cmd /c "cd /d C:\proyecto-grupal\Proyecto-WS && powershell -ExecutionPolicy Bypass -File iniciar-ws.ps1 > C:\peluditos\ws.log 2>&1"
timeout /t 120 /nobreak >nul

REM 3. Worker
start "Worker" /min cmd /c "cd /d C:\proyecto-grupal\Proyecto-Worker && powershell -ExecutionPolicy Bypass -File start-worker.ps1 > C:\peluditos\worker.log 2>&1"

REM 4. Interfaz
start "UI" /min cmd /c "cd /d C:\proyecto-grupal\Proyecto-UI && npm run preview -- --host > C:\peluditos\ui.log 2>&1"
