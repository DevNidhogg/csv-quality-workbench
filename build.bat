@echo off
cd /d "%~dp0"
if not exist build mkdir build
javac --release 17 -encoding UTF-8 -d build src\main\java\*.java
if errorlevel 1 exit /b 1
jar cfe dist\app.jar Main -C build .
