@echo off
chcp 65001 > nul
title Khoi dong Backend - Trendify Clothing Store
echo ===================================================
echo   DANG KHOI DONG BACKEND SERVER (SPRING BOOT)
echo ===================================================
echo.

:: Ep kieu ma hoa UTF-8 cho Java & Console đe khong bi loi font Tieng Viet
set MAVEN_OPTS=-Dfile.encoding=UTF-8 -Dsun.jnu.encoding=UTF-8
set JAVA_TOOL_OPTIONS=-Dfile.encoding=UTF-8

:: Cau hinh cac khoa bao mat
set AI_API_KEY=YOUR_AI_API_KEY
set AI_API_URL=https://openrouter.ai/api/v1/chat/completions
set AI_MODEL=stealth/ox-alpha
set PAYOS_CLIENT_ID=f0520f5f-fd24-4096-8f8c-d537548a4de5
set PAYOS_API_KEY=9f3bcb4b-4ba9-4b38-8b57-2332180ac965
set PAYOS_CHECKSUM_KEY=ef4372d049665f42ef778f24404b804a311e92ab9bffe3da761c68e3781fde20

:: Thiet lap duong dan Java 21 (Neu co)
if exist "C:\Program Files\RedHat\java-21-openjdk-21.0.10.0.7-1" (
    set "JAVA_HOME=C:\Program Files\RedHat\java-21-openjdk-21.0.10.0.7-1"
    set "Path=%JAVA_HOME%\bin;%Path%"
)

:: Chay server
call mvnw.cmd spring-boot:run
pause
