@echo off
setlocal
pushd "%~dp0" || exit /b 1
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0tool\bin\setup.ps1" %*
set "result=%errorlevel%"
popd
exit /b %result%
