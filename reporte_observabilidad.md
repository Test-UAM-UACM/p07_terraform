# 🔭 Reporte de Validación de Observabilidad y Monitoreo (CloudWatch & CodeDeploy)

> **Fecha y Hora:** 2026-12-08 21:42:11 UTC  
> **Estado General:** 🟢 **SUPERADO / SALUDABLE**  
> **Proyecto:** Calculadora Monorepo DevOps (AWS CloudWatch + CodeDeploy + ALB)  
> **Región AWS:** `us-east-1`  

---

## 1. 📌 Resumen Ejecutivo

Este informe consolida los resultados de las comprobaciones de **observabilidad, métricas, logs, alarmas y rollback automático** en AWS para garantizar la estabilidad operativa del entorno.

| Parámetro Evaluado | Valor / Estado |
| :--- | :--- |
| **Veredicto General** | 🟢 **SUPERADO / SALUDABLE** |
| **Endpoint del ALB** | `http://tf-elb-805346760.us-east-1.elb.amazonaws.com` |
| **Aplicación CodeDeploy** | `mi-app-tf` / Grupo: `produccion` |
| **Alarma Principal Rollback (5xx)** | `gh-alb-5xx` |
| **Log Group de Contenedores** | `/calculadora-tf/calculadora` |
| **Dashboard de CloudWatch** | `gh-miAppEstado` |
| **Instancias Saludables (Target Group)** | **2 / 2** |
| **Éxito de Peticiones HTTP al ALB** | **30 / 30** (137.02 ms latencia prom.) |
| **Fallos Críticos Detectados** | **0** |
| **Advertencias** | **0** |

---

## 2. 🚨 Diagnóstico de Errores y Razones de Fallo

> [!NOTE]
> ### ✅ Todos los Componentes de Observabilidad se encuentran Saludables
> Las alarmas de CloudWatch, el rollback en CodeDeploy, los logs de contenedores y los health checks del ALB pasaron las pruebas sin anomalías.

### Verificaciones Exitosas Registradas
- ✅ CodeDeploy tiene el rollback automático habilitado para eventos: `["DEPLOYMENT_FAILURE","DEPLOYMENT_STOP_ON_ALARM"]`.
- ✅ CodeDeploy tiene la alarma de CloudWatch `gh-alb-5xx` correctamente configurada para disparar rollback ante errores 5xx.
- ✅ Alarma CloudWatch `gh-alb-5xx` en estado saludable (`OK`).
- ✅ Alarma CloudWatch `gh-tg-healthy` en estado saludable (`OK`).
- ✅ Alarma CloudWatch `gh-alb-p99` en estado saludable (`OK`).
- ✅ Alarma CloudWatch `gh-asg-cpu-high` en estado saludable (`OK`).
- ✅ Alarma CloudWatch `gh-asg-mem-high` en estado saludable (`OK`).
- ✅ CloudWatch Log Group `/calculadora-tf/calculadora` existe con retención de 7 días.
- ✅ Se detectaron 2 streams de log activos en `/calculadora-tf/calculadora`, confirmando que el agente de CloudWatch está recolectando logs de los contenedores.
- ✅ CloudWatch Dashboard `gh-miAppEstado` validado exitosamente con 6 widgets de monitoreo.
- ✅ Todas las instancias del Target Group (2/2) reportan estado saludable (`healthy`).
- ✅ Tráfico al ALB 100% exitoso: 30/30 peticiones respondieron HTTP 200 en `/api/health` con latencia promedio de 137.02 ms.
- ✅ Simulación de disparo de alarma `gh-alb-5xx` ejecutada con éxito (transición forzada a `ALARM` y restaurada a `OK`).
- ✅ Último despliegue de CodeDeploy (`d-JM43KKE9N`) finalizado con estado exitoso (`Succeeded`).

---

## 3. ⏰ Estado de Alarmas de CloudWatch

A continuación se detalla el estado actual de cada una de las alarmas aprovisionadas para el sistema:

| Alarma | Métrica | Condición / Umbral | Estado Actual | Razón del Estado |
| :--- | :--- | :--- | :--- | :--- |
| `gh-alb-5xx` | `HTTPCode_Target_5XX_Count` | GreaterThanThreshold 0.0 | 🟢 OK | Threshold Crossed: no datapoints were received for 1 period and 1 missing datapoint was treated as [NonBreaching].  |
| `gh-tg-healthy` | `HealthyHostCount` | LessThanThreshold 2.0 | 🟢 OK | Threshold Crossed: 1 out of the last 2 datapoints [2.0 (08/12/26 21:16:00)] was not less than the threshold (2.0) (minimum 1 datapoint for ALARM -> OK transition).  |
| `gh-alb-p99` | `TargetResponseTime` | GreaterThanThreshold 0.5 | 🟢 OK | Threshold Crossed: 2 out of the last 2 datapoints [7.26E-4 (01/12/26 01:37:00), 4.22E-4 (01/12/26 01:36:00)] were not greater than the threshold (0.5) (minimum 1 datapoint for ALARM -> OK transition).  |
| `gh-asg-cpu-high` | `CPUUtilization` | GreaterThanThreshold 80.0 | 🟢 OK | Threshold Crossed: 2 out of the last 2 datapoints [6.2152737223232615 (01/12/26 01:40:00), 5.997598024572094 (01/12/26 01:35:00)] were not greater than the threshold (80.0) (minimum 1 datapoint for ALARM -> OK transition).  |
| `gh-asg-mem-high` | `mem_used_percent` | GreaterThanThreshold 80.0 | 🟢 OK | Threshold Crossed: 2 out of the last 2 datapoints [19.196148596303537 (01/12/26 01:40:00), 20.249996925763334 (01/12/26 01:39:00)] were not greater than the threshold (80.0) (minimum 1 datapoint for ALARM -> OK transition).  |

- **Total de Alarmas Auditadas:** 5
- **Alarmas Encontradas en AWS:** 5

---

## 4. 🔄 Integración con AWS CodeDeploy & Rollback Automático

Configuración de resiliencia y auto-remediación ante despliegues defectuosos:

| Parámetro | Configuración Detectada | Evaluación |
| :--- | :--- | :--- |
| **Rollback Automático** | `true` | 🟢 Habilitado |
| **Eventos de Disparo de Rollback** | `["DEPLOYMENT_FAILURE","DEPLOYMENT_STOP_ON_ALARM"]` | 🟢 Incluye Alarmas |
| **Monitoreo de Alarmas en Deploy** | `true` | 🟢 Activo |
| **Alarmas Asociadas al Grupo** | `[{"name":"gh-alb-5xx"}]` | 🟢 `gh-alb-5xx` Vinculada |
| **Último Despliegue Evaluado** | `d-JM43KKE9N` | **`Succeeded`** |



---

## 5. 🏥 Salud del Target Group e Instancias EC2

Distribución de salud de las instancias en el balanceador de carga:

| ID Instancia / Target | Puerto | Zona | Estado de Salud | Razón / Descripción |
| :--- | :--- | :--- | :--- | :--- |
| `i-0cecba18e4433f8de` | 80 | N/A | 🟢 **healthy** | Normal |
| `i-085d2899944312485` | 80 | N/A | 🟢 **healthy** | Normal |

- **Instancias Totales:** 2
- **Instancias Saludables (`healthy`):** 2
- **Instancias Degradadas (`unhealthy`):** 0

---

## 6. 🌐 Verificación de Tráfico HTTP y Resiliencia del ALB

Prueba sintética de conectividad al endpoint de salud (`/api/health`):

| Métrica | Resultado |
| :--- | :--- |
| **Total Peticiones Enviadas** | 30 |
| **Respuestas Exitosas (HTTP 200)** | `30` |
| **Errores de Servidor (HTTP 5xx)** | `0` |
| **Otros Códigos / Timeouts** | `0` |
| **Desglose de Códigos Recibidos** | `200: 30,` |
| **Latencia Promedio** | **137.02 ms** |

---

## 7. 📜 Logs de la Aplicación en CloudWatch Logs

El CloudWatch Agent recolecta los logs consolidados de FastAPI y Nginx:

- **Log Group:** `/calculadora-tf/calculadora`
- **Estado del Log Group:** 🟢 Registrado en AWS
- **Streams Activos Detectados:** **2**

#### Muestra de Eventos Recientes de Log:
```text
{"timestamp": "2026-12-08T21:40:47.552410+00:00", "level": "INFO", "message": "← GET /api/health - 200 en 0.002s", "module": "middleware", "function": "dispatch", "line": 56}
INFO:     172.18.0.3:38816 - "GET /api/health HTTP/1.0" 200 OK
10.0.1.128 - - [08/Dec/2026:21:40:47 +0000] "GET /api/health HTTP/1.1" 200 33 "-" "ELB-HealthChecker/2.0" "-"
{"timestamp": "2026-12-08T21:40:47.735030+00:00", "level": "INFO", "message": "→ GET /api/health", "module": "middleware", "function": "dispatch", "line": 30}
10.0.2.85 - - [08/Dec/2026:21:40:47 +0000] "GET /api/health HTTP/1.1" 200 33 "-" "ELB-HealthChecker/2.0" "-"
{"timestamp": "2026-12-08T21:40:47.736787+00:00", "level": "INFO", "message": "← GET /api/health - 200 en 0.002s", "module": "middleware", "function": "dispatch", "line": 56}
INFO:     172.18.0.3:38818 - "GET /api/health HTTP/1.0" 200 OK
{"timestamp": "2026-12-08T21:40:47.976858+00:00", "level": "INFO", "message": "→ GET /api/health", "module": "middleware", "function": "dispatch", "line": 30}
{"timestamp": "2026-12-08T21:40:47.978196+00:00", "level": "INFO", "message": "← GET /api/health - 200 en 0.001s", "module": "middleware", "function": "dispatch", "line": 56}
INFO:     127.0.0.1:41030 - "GET /api/health HTTP/1.1" 200 OK
```

---

## 8. 📊 Dashboard de Monitoreo CloudWatch

- **Dashboard:** `gh-miAppEstado`
- **Estado:** 🟢 Disponible en consola AWS
- **Número de Widgets:** **6** widgets de métricas y logs

---

## 9. 🧪 Simulación de Disparo de Alarma

- **Resultado de la Simulación:** 🟢 Exitoso
- **Detalle:** La alarma `gh-alb-5xx` respondió adecuadamente a las llamadas de cambio de estado de CloudWatch (`set-alarm-state`), verificando que los eventos de alarma son procesables por los sistemas suscriptores (CodeDeploy / SNS).

---
*Reporte generado automáticamente por `scripts/Prueba_observabilidad.sh`.*
