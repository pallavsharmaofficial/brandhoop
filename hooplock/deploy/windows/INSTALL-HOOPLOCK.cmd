@echo off
rem Double-click to install the HoopLock server on this PC (asks for administrator rights).
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -NoExit -Command irm https://raw.githubusercontent.com/pallavsharmaofficial/brandhoop/claude/keen-ptolemy-7q2r65/hooplock/deploy/windows/install.ps1 | iex'"
