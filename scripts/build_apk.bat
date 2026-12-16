@echo off
CALL stop_gradle
call flutter build apk --target-platform android-arm,android-arm64,android-x64 --split-per-abi
if errorlevel 1 (
  rem 构建失败时残留的 Gradle daemon 会持有输出管道，导致调用方等待不结束
  CALL stop_gradle
  exit /b 1
)
rem 产物目录只在交互式本机运行时打开，CI 无图形环境
if "%CI%"=="" (
  start ..\build\app\outputs\apk\release
)
exit /b 0