# Monitor System Documentation

This folder `C:\source\MonitorSystem` contains the centralized automation scripts for monitoring and running the backend servers.

## Components

1. **`MonitorServicios.ps1`**: The core PowerShell script. It checks if the required ports for the servers (Prod and Dev for `PedidoMoleculas` and `CuentasPorPagar`) are active. If a port is not listening, it starts the corresponding server in a hidden background process using `uvicorn`.
2. **`run_all_servers.bat`**: A batch script that acts as an entry point. It calls `MonitorServicios.ps1` and executes it completely hidden from the user.
3. **`FixTaskScheduler.ps1`**: A PowerShell script to create or update the Windows Task Scheduler task named "Start All Server". It configures the task to run `MonitorServicios.ps1` at user logon and daily at a specific time, ensuring the servers are always monitored and restarted if they crash.
4. **`out.log`**: The log file where `MonitorServicios.ps1` records its activity (checking ports, restarting servers, errors, and network status).

## Process Flowchart

```mermaid
flowchart TD
    A[Task Scheduler: 'Start All Server'] -->|Triggers at Logon / Daily| B(run_all_servers.bat)
    B -->|Executes| C(MonitorServicios.ps1)
    
    C --> D{Check Network}
    D -->|Internet?| D1{Ping 8.8.8.8}
    D1 -->|No| D2[Log: Offline]
    D1 -->|Yes| D3{Check VPNs}
    
    D3 -->|ZeroTier 10.147.18.204| D4{Active?}
    D4 -->|No| D5[Restart ZT Service] --> D6[Switch to Tailscale]
    D4 -->|Yes| D7[Use ZeroTier]
    
    C --> E{Check Ports}
    E -->|Port 8000| E1[PedidoMoleculas Prod]
    E -->|Port 8080| E2[CuentasPorPagar Prod]
    
    E1 --> F1{Is Active?}
    F1 -->|No| H1[Start Server Hidden]
```

## Redundancia de Red (Failover)

El sistema incluye una lógica de conmutación por error para garantizar la conectividad con el servidor central de microservicios (Debian):

1.  **Canary Check**: Verifica el acceso a Internet mediante un ping a `8.8.8.8`.
2.  **Ruta Preferida (ZeroTier)**: Intenta conectar a la IP `10.147.18.204`.
3.  **Ruta de Respaldo (Tailscale)**: Si ZeroTier falla, conmuta automáticamente a la IP `100.123.98.5`.
4.  **Auto-Reconexión**: Si detecta que ZeroTier está caído, intenta reiniciar el servicio `ZeroTierOneService` localmente. Esta comprobación ocurre en cada ejecución del script.

## Maintenance

- To update the scheduled task (e.g., change the time or add new triggers), modify and run `FixTaskScheduler.ps1` as Administrator.
- To add a new server to the monitor, simply add its Port, Path, and Name to the `$services` array in `MonitorServicios.ps1`.

## ⚙️ Orchestration and Tools Priority (n8n)

Para cualquier modificación o mantenimiento de los flujos de n8n integrados con este sistema de monitoreo, se debe seguir estrictamente el **Protocolo de Prioridad de Herramientas**:

1.  **Prioridad 1: `n8n-arquitectura` (MCP)**: Vía mandatoria para actualizaciones de lógica, búsquedas y configuración de nodos. Asegura la integridad del código del SDK.
2.  **Prioridad 2: `n8n-mcp` (MCP)**: Alternativa de respaldo para gestión de infraestructura.
3.  **Prioridad 3: Navegador (Manual/Subagent)**: Utilizado ÚNICAMENTE para tareas exclusivas de la interfaz (Etiquetas, Configuración Global de Errores) o como último recurso técnico.

### 📝 Estándar de Documentación Visual
- Todos los flujos de producción (`[PROD]`) deben incluir una **Sticky Note de Infraestructura** detallando:
    - Origen de la lógica (Nativo n8n vs SSH/Python).
    - Dependencias de Base de Datos.
    - Frecuencia de ejecución y hosts involucrados.
