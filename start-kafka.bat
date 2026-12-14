@echo off
title Kafka Server

cd /d C:\kafka

REM Remove read-only attribute from obsolete metadata snapshots
if exist "data\__cluster_metadata-0\*.checkpoint.deleted" (
    echo Removing read-only attributes from obsolete snapshots...
    attrib -R "data\__cluster_metadata-0\*.checkpoint.deleted"
)

set "KAFKA_HEAP_OPTS=-Xms1G -Xmx1G"

echo Starting Kafka Server...
echo.

call bin\windows\kafka-server-start.bat config\server.properties

echo.
echo Kafka stopped with exit code: %ERRORLEVEL%
pause