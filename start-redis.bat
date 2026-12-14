@echo off
title Redis Server

cd /d C:\redis

redis-server.exe --bind 127.0.0.1 --port 6379 --dir C:/redis

echo.
echo Redis stopped with exit code: %ERRORLEVEL%
pause