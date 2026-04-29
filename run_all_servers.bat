@echo off
:: Unified Server Launcher for Automatic Start
:: Calls the monitor script which starts each service in its own hidden window.

powershell.exe -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\source\MonitorSystem\MonitorServicios.ps1"