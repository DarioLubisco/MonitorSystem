# Script de Monitoreo para Servicios Webdam v2.0
# Monitorea puertos locales y conectividad VPN (ZeroTier/Tailscale)

$logFile = "C:\source\MonitorSystem\out.log"
$DEBIAN_ZT = "10.147.18.204"
$DEBIAN_TS = "100.123.98.5"

Add-Content -Path $logFile -Value "$(Get-Date) - [INFO] Iniciando monitoreo de servicios y red..."

# 1. Verificación de Internet (Canary Check)
function Test-Internet {
    return Test-Connection -ComputerName 8.8.8.8 -Count 1 -Quiet
}

# 2. Lógica de Failover para el Servidor Debian
function Get-DebianRoute {
    # Siempre intentar ZeroTier primero (Preferencia)
    if (Test-Connection -ComputerName $DEBIAN_ZT -Count 1 -Quiet) {
        return @{ IP = $DEBIAN_ZT; Mode = "ZeroTier" }
    }
    
    # Si falla ZT, intentar Tailscale
    if (Test-Connection -ComputerName $DEBIAN_TS -Count 1 -Quiet) {
        return @{ IP = $DEBIAN_TS; Mode = "Tailscale (BACKUP)" }
    }
    
    return $null
}

# 3. Rutina de mantenimiento ZeroTier (Intento de reconexión forzada)
# Si ZeroTier está caído, intentamos reiniciar el servicio local
if (-not (Test-Connection -ComputerName $DEBIAN_ZT -Count 1 -Quiet)) {
    $msg = "$(Get-Date) - [RED] ZeroTier caído. Intentando reiniciar servicio local..."
    Add-Content -Path $logFile -Value $msg
    Restart-Service -Name "ZeroTierOneService" -Force -ErrorAction SilentlyContinue
}

# --- Monitoreo de Servicios Locales ---
$services = @(
    @{ Port = 8000; Path = "C:\source\PedidoMoleculas"; Name = "PedidoMoleculas (Prod)" },
    @{ Port = 8080; Path = "C:\source\CuentasPorPagar"; Name = "CuentasPorPagar (Prod)" },
    @{ Port = 8001; Path = "C:\source\PedidoMoleculasDev"; Name = "PedidoMoleculas (Dev)" },
    @{ Port = 8081; Path = "C:\source\cuentasporpagarDev"; Name = "CuentasPorPagar (Dev)" }
)

# Verificar Internet antes de seguir
if (-not (Test-Internet)) {
    Add-Content -Path $logFile -Value "$(Get-Date) - [CRITICO] Sin acceso a Internet. Verificando solo servicios locales."
}

# Verificar Ruta a Debian
$route = Get-DebianRoute
if ($route) {
    $msg = "$(Get-Date) - [RED] Conexión estable con Debian vía $($route.Mode) [$($route.IP)]"
    Add-Content -Path $logFile -Value $msg
} else {
    $msg = "$(Get-Date) - [ALERTA] Servidor Debian INACCESIBLE por ambas vías (ZT/TS)."
    Add-Content -Path $logFile -Value $msg
}

# Revisar Puertos Locales
foreach ($svc in $services) {
    try {
        $portActive = Get-NetTCPConnection -LocalPort $svc.Port -State Listen -ErrorAction SilentlyContinue
        
        if (-not $portActive) {
            $msg = "$(Get-Date) - [APP] Re-iniciando $($svc.Name) en puerto $($svc.Port)..."
            Add-Content -Path $logFile -Value $msg
            # Usamos WScript.Shell para desacoplamiento total de la consola padre
            $argString = "cmd.exe /c ""cd /d $($svc.Path) && call .venv\Scripts\activate && uvicorn main:app --host 0.0.0.0 --port $($svc.Port) > nul 2>&1"""
            $wsh = New-Object -ComObject WScript.Shell
            $wsh.Run($argString, 0, $false)
        }
    } catch {
        Add-Content -Path $logFile -Value "$(Get-Date) - [ERROR] en $($svc.Name): $($_.Exception.Message)"
    }
}

Add-Content -Path $logFile -Value "$(Get-Date) - [INFO] Monitoreo completado."
