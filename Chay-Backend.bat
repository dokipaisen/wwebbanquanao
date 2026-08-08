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
set DEEPSEEK_API_KEY=YOUR_DEEPSEEK_API_KEY
set PAYOS_CLIENT_ID=YOUR_PAYOS_CLIENT_ID
set PAYOS_API_KEY=YOUR_PAYOS_API_KEY
set PAYOS_CHECKSUM_KEY=YOUR_PAYOS_CHECKSUM_KEY

:: Thiet lap duong dan Java 21 (Neu co)
if exist "C:\Program Files\RedHat\java-21-openjdk-21.0.10.0.7-1" (
    set JAVA_HOME=C:\Program Files\RedHat\java-21-openjdk-21.0.10.0.7-1
    set Path=%JAVA_HOME%\bin;%Path%
)

:: Chay server
call mvnw.cmd spring-boot:run
pause
