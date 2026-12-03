# Checklist de la pauta — EP3 DOY0101

Correspondencia entre cada indicador de evaluación (IE), lo que pide la pauta y
dónde está la evidencia en este repositorio.

| IE | Ponderación | Requisito de la pauta | Implementación | Evidencia |
|---|---|---|---|---|
| **IE1** | 20 % | Crear y configurar un clúster EKS con `eksctl` de forma reproducible, usando el rol existente del Learner Lab y **sin crear roles IAM nuevos**. | `k8s/cluster.yaml` define el clúster `ep3-observabilidad` (Kubernetes 1.37) con el managed node group `ng-observabilidad` (2 × `t3.large`) y los roles `LabEksClusterRole` / `LabEksNodeRole`. | `docs/evidencias/01_eks_cluster.png`, `01_eks_cluster.txt`, `01_eks_nodos.txt`, `01_eks_nodegroups.txt` |
| **IE2** | 20 % | Instalar Istio, habilitar la inyección de sidecars en el namespace y desplegar microservicios que se comuniquen entre sí. | Istio 1.32 perfil `demo`; namespace `bookinfo` con `istio-injection=enabled`; Bookinfo (`productpage`, `details`, `reviews` v1/v2/v3, `ratings`). | `docs/evidencias/02_istio_pods.txt`, `02_bookinfo_pods.txt`, `02_sidecars.txt` |
| **IE3** | 20 % | Instalar y exponer Kiali + Prometheus con `Service` tipo `LoadBalancer` y visualizar el grafo con tráfico real (rutas, latencias, errores). | `k8s/istio/kiali.yaml` y `prometheus.yaml` + parche a `LoadBalancer`; `scripts/traffic.sh` genera 350 peticiones a `productpage`. | `docs/evidencias/03_kiali_graph.png`, `03_kiali_overview.png`, `03_kiali_workloads.png`, `03_prometheus.png`, `03_servicios.txt`, `03_gateway.txt` |
| **IE4** | 15 % | Incorporar CloudWatch (Container Insights con CPU/memoria y logs) y diferenciar su rol del de Kiali + Prometheus. | CloudWatch Agent como DaemonSet (`k8s/cloudwatch/`) con métricas a `ContainerInsights` y logs a `/aws/containerinsights/ep3-observabilidad/application`; comparación malla vs. infraestructura en `docs/informe.md` §5 y `docs/arquitectura.md` §4. | `docs/evidencias/04_cloudwatch_container_insights.png`, `04_cloudwatch_logs_streams.png`, `04_cloudwatch_logs_bookinfo.png`, `04_cloudwatch_pods.txt`, `04_cloudwatch_logs.txt`, `04_cloudwatch_metricas.txt` |
| **IE5** | 15 % | Documentar la arquitectura de observabilidad y explicar cómo apoya la toma de decisiones técnicas. | `docs/arquitectura.md` (componentes, flujo, preguntas operativas, decisiones y limitaciones) e `docs/informe.md` §6. | `docs/arquitectura.md`, `docs/informe.md`, `docs/evidencias/05_recursos.txt`, `05_versiones.txt` |
| **IE6** | 10 % | Evidenciar la limpieza completa de recursos (clúster, nodos y balanceadores) y el control de costos del Learner Lab. | `scripts/cleanup.sh` elimina Bookinfo, Istio, addons, agente y el clúster; verifica `aws eks list-clusters` y `aws elbv2 describe-load-balancers`. | `docs/evidencias/05_limpieza.txt` |

## Aspectos formales

- [x] Repositorio público de GitHub con manifiestos YAML, configuración del clúster y documentación.
- [x] Scripts reproducibles (`scripts/deploy.sh`, `traffic.sh`, `cleanup.sh`).
- [x] Sin credenciales versionadas (`.gitignore` excluye `secret.yaml`).
- [x] Conclusiones (sección 8) y declaración de uso de IA (sección 9) completas (redacción asistida autorizada por el docente).
- [ ] Subir el enlace en AVA.
- [ ] Enviar el enlace por correo al docente.
