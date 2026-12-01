# Arquitectura de observabilidad — EP3 DOY0101

## 1. Objetivo

Desplegar una aplicación de microservicios sobre Kubernetes (EKS) con una malla de servicios Istio y demostrar observabilidad en dos planos complementarios:

- **Plano de la malla (servicio a servicio):** Istio + Prometheus + Kiali.
- **Plano de infraestructura (nodos, contenedores y logs):** AWS CloudWatch.

## 2. Componentes

| Capa | Componente | Función |
|---|---|---|
| Infraestructura | Amazon EKS (`ep3-observabilidad`) | Plano de control administrado de Kubernetes en `us-east-1`. |
| Cómputo | Managed Node Group `ng-observabilidad` (2 × `t3.large`) | Ejecuta las cargas de trabajo y los sidecars. |
| Malla — control | `istiod` | Distribuye configuración, certificados y reglas de tráfico a los sidecars. |
| Malla — datos | Sidecars Envoy (`2/2 Running`) | Interceptan el tráfico y generan métricas, trazas y logs de acceso. |
| Malla — tráfico | `istio-ingressgateway` (Service `LoadBalancer`) | Punto de entrada externo hacia Bookinfo. |
| Malla — métricas | Prometheus (`istio-system`) | Almacena las métricas que emiten los sidecars y el gateway. |
| Malla — visualización | Kiali (`istio-system`, Service `LoadBalancer`) | Grafo de topología, salud, latencias, errores y configuración de Istio. |
| Aplicación | Bookinfo (`bookinfo`) | `productpage`, `details`, `reviews` (v1/v2/v3) y `ratings`. |
| Infraestructura — métricas | CloudWatch Agent (DaemonSet) | Envía métricas de nodos, pods y contenedores a Container Insights. |
| Infraestructura — logs | CloudWatch Logs | Centraliza logs del clúster y de la aplicación. |

## 3. Flujo de tráfico

```
Usuario
  │  HTTP :80
  ▼
istio-ingressgateway (LoadBalancer / ELB)
  │
  ▼
productpage  ──►  details
  │
  ├──────────►  reviews v1 (sin ratings)
  ├──────────►  reviews v2 (ratings, estrellas negras)
  └──────────►  reviews v3 (ratings, estrellas rojas)
                     │
                     ▼
                  ratings
```

Cada pod de Bookinfo corre con su sidecar Envoy (`2/2`). El sidecar registra métricas RED (rate, errors, duration) que Prometheus recolecta y Kiali representa.

## 4. Qué responde cada herramienta

| Pregunta operativa | Herramienta | Evidencia |
|---|---|---|
| ¿Qué servicios se comunican y con qué salud? | Kiali (grafo) | Topología, tráfico por versión, porcentaje de error. |
| ¿Cuántas peticiones por segundo y con qué latencia? | Prometheus / Kiali | `istio_requests_total`, `istio_request_duration_milliseconds`. |
| ¿El problema es de red, de configuración o de la aplicación? | Istio + Kiali | Estado de sidecars, reglas de destino, mTLS. |
| ¿El nodo o el pod están saturados? | CloudWatch Container Insights | CPU, memoria, red, filesystem por nodo y por pod. |
| ¿Qué pasó exactamente en un contenedor? | CloudWatch Logs | Logs centralizados y filtrables. |
| ¿Cuánto cuesta el entorno? | Learner Lab | Consumo de la sesión y limpieza de recursos. |

La separación es deliberada: **Kiali/Prometheus explican el comportamiento de la malla**; **CloudWatch explica el consumo de infraestructura y los logs**. Una latencia alta en Kiali con CPU al 90 % en CloudWatch apunta a saturación de recursos; una latencia alta con CPU normal apunta a la aplicación o a la configuración de la malla.

## 5. Decisiones de diseño

1. **EKS administrado con eksctl** para reproducir el clúster con un solo archivo (`k8s/cluster.yaml`) y sin crear roles IAM: se reutilizan `LabEksClusterRole` y `LabEksNodeRole` del Learner Lab.
2. **Istio perfil `demo`** porque incluye `istiod`, ingress gateway, Prometheus y Kiali, que es exactamente el alcance de la evaluación.
3. **Inyección de sidecars por namespace** (`istio-injection=enabled`) en lugar de anotación por pod: garantiza que todo microservicio nuevo quede dentro de la malla sin cambios en sus manifiestos.
4. **Bookinfo** como aplicación de referencia: tiene dependencias encadenadas y tres versiones de `reviews`, lo que permite observar en Kiali tráfico dividido por versión, errores y latencias.
5. **Kiali y Prometheus con Service `LoadBalancer`** para acceder desde el navegador sin `port-forward`, cumpliendo el requisito de exposición.
6. **CloudWatch Agent como DaemonSet** con credenciales temporales del laboratorio, porque el Learner Lab bloquea `iam:AttachRolePolicy` y no permite crear roles para IRSA. Es una limitación del entorno, no del diseño.
7. **Etiquetas comunes** (`proyecto`, `asignatura`, `ambiente`) para poder filtrar costos y recursos.

## 6. Limitaciones del entorno

- El Learner Lab restringe IAM: no se pueden crear roles ni adjuntar políticas. Por eso CloudWatch usa credenciales temporales en un Secret y no IRSA.
- Las credenciales del laboratorio expiran al terminar la sesión (4 horas); el agente deja de publicar métricas cuando expiran.
- El clúster y los balanceadores deben eliminarse al finalizar para no consumir el presupuesto del laboratorio.

## 7. Limpieza

`scripts/cleanup.sh` elimina Bookinfo, Istio, Prometheus, Kiali, el agente de CloudWatch y finalmente el clúster con `eksctl delete cluster`, que arrastra nodos, VPC y balanceadores. Después borra los grupos de logs de Container Insights y la verificación final consulta `aws eks list-clusters`, `aws elbv2 describe-load-balancers`, los stacks de CloudFormation de `eksctl` y `aws logs describe-log-groups`.

Resultado de la ejecución real: sin clústeres EKS, sin balanceadores, sin stacks de `eksctl`
y sin grupos de logs del proyecto. El consumo del Learner Lab fue de 1.1 de 50 USD.
