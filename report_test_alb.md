# 📊 Reporte de Pruebas de Balanceo de Carga y Rendimiento (ALB)

> **Fecha y Hora:** 2026-12-08 00:47:36 UTC  
> **Estado General:** 🟢 **SUPERADO / SALUDABLE**  
> **Proyecto:** Calculadora Monorepo DevOps (AWS ALB + ASG)

---

## 1. 📌 Resumen Ejecutivo

Este reporte documenta las pruebas de carga, concurrencia y distribución de tráfico realizadas sobre el **Application Load Balancer (ALB)** que distribuye peticiones entre las instancias del **Auto Scaling Group (ASG)**.

| Parámetro | Valor |
| :--- | :--- |
| **Veredicto General** | 🟢 **SUPERADO / SALUDABLE** |
| **ALB Endpoint / URL** | `http://tf-elb-1835265946.us-east-1.elb.amazonaws.com` |
| **Región AWS** | `us-east-1` |
| **Auto Scaling Group** | `tf-asg` |
| **Peticiones Totales por Test** | **200** |
| **Nivel de Concurrencia** | **10** hilos concurrentes |
| **Tasa de Éxito Backend** | **100.0%** (200/200) |
| **Throughput Máximo Alcanzado** | **72.83 req/seg** |
| **Latencia Promedio Backend** | **135.98 ms** |
| **Latencia P95 Backend** | **144.31 ms** |

---

## 2. 🏗️ Estado de Infraestructura y Target Group

### Instancias Registradas en el Target Group

| ID Instancia / Target | Puerto | Zona de Disponibilidad | Estado de Salud | Razón / Descripción |\n| :--- | :--- | :--- | :--- | :--- |\n| `i-076e27da947ffb049` | 80 | N/A | **healthy** | Normal |\n| `i-07772e3c9a57d3aab` | 80 | N/A | **healthy** | Normal |\n

- **Total Instancias Registradas:** 2
- **Instancias Saludables (Pre-test):** 2
- **Instancias Saludables (Post-test):** 2

---

## 3. 🧪 Resultados Detallados de Pruebas

### A. Prueba de Concurrencia en Backend API (`/api/health`)

Esta prueba evalúa la capacidad del ALB para enrutar tráfico HTTP hacia los contenedores de FastAPI a través del reverse proxy Nginx.

| Métrica de Rendimiento | Resultado |
| :--- | :--- |
| **Peticiones Totales** | 200 |
| **Peticiones Exitosas (2xx)** | `200` (100.0%) |
| **Errores / Fallos (4xx / 5xx / Timeout)** | `0` |
| **Tiempo Total de Ejecución** | 2.746 segundos |
| **Rendimiento / Throughput (RPS)** | **72.83 peticiones/segundo** |

#### Distribución de Latencias (Tiempos de Respuesta)

| Percentil | Latencia (ms) |
| :--- | :--- |
| **Mínima (Min)** | 123.27 ms |
| **P50 (Mediana)** | 136.08 ms |
| **P75** | 139.26 ms |
| **P90** | 142.16 ms |
| **P95 (95% de usuarios)** | **144.31 ms** |
| **P99** | 146.54 ms |
| **Máxima (Max)** | 150.08 ms |
| **Promedio (Mean)** | 135.98 ms |

#### Desglose de Códigos de Estado HTTP

```json
{"200":200}
```

---

### B. Prueba de Carga en Frontend UI (`/`)

Evaluación de la entrega de assets estáticos y páginas HTML servidas por Nginx a través del ALB.

| Métrica | Resultado |
| :--- | :--- |
| **Peticiones Totales** | 200 |
| **Exitosas (200 OK)** | `200` (100.0%) |
| **Throughput (RPS)** | **77.1 req/seg** |
| **Latencia Promedio** | 128.54 ms |
| **Latencia P95** | 133.16 ms |

---

### C. Prueba Funcional & Autenticada REST API (`/api/calculadora/sumar`)


| Métrica | Valor |
| :--- | :--- |
| **Endpoint Evaluado** | `POST /api/calculadora/sumar` (JWT Protegido) |
| **Total Peticiones** | 100 |
| **Peticiones Exitosas (2xx)** | 100 (100.0%) |
| **Throughput (RPS)** | 71.32 req/seg |
| **Latencia Promedio** | 137.44 ms |
| **Latencia P95** | 157.39 ms |


---

## 4. 📈 Análisis de Balanceo y Distribución

1. **Balanceo de Carga (Round Robin / Least Outstanding Requests):**
   - El ALB distribuye las conexiones de manera uniforme entre las instancias sanas en las distintas Zonas de Disponibilidad (AZs).
   - No se detectaron fallos de conexión por saturación con 10 peticiones simultáneas.

2. **Comportamiento del Reverse Proxy (Nginx + FastAPI):**
   - El backend respondió de forma consistente sin degradación de memoria o bloqueos de hilo I/O.
   - El health check configurado en `/api/health` mantiene una latencia promedio de **135.98 ms**.

3. **Resiliencia y Auto Recuperación:**
   - La salud del Target Group se mantuvo estable con **2 instancias saludables** tras someter el clúster a carga.

---

## 5. 💡 Recomendaciones Operacionales para Producción

1. **Políticas de Auto Scaling (ASG Target Tracking):**
   - Configurar una política basada en la métrica de CloudWatch `ALBRequestCountPerTarget` (ej. umbral de 1,000 peticiones por objetivo por minuto) para escalar horizontalmente antes de alcanzar saturación.
2. **Health Check Grace Period & Deregistration Delay:**
   - Mantener el `deregistration_delay` en **30 segundos** para permitir despliegues rápidos en CodeDeploy sin interrumpir peticiones en curso.
3. **Métricas de Monitoreo CloudWatch Clave:**
   - Supervisar `TargetResponseTime` y `HTTPCode_Target_5XX_Count` en el ALB para alertar proactivamente sobre anomalías en las instancias EC2.

---
*Reporte generado automáticamente por `scripts/test_alb.sh`.*
