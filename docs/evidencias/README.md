# Evidencias — EP3 DOY0101

Capturas de pantalla y salidas de comandos obtenidas del despliegue real en el
AWS Academy Learner Lab (cuenta `578618135096`, región `us-east-1`).

| Archivo | Qué demuestra | Ítem |
|---|---|---|
| `01_eks_cluster.png` | Consola EKS: clúster `ep3-observabilidad` **Active**, Kubernetes 1.37, ARN y endpoint. | IE1 |
| `01_eks_cluster.txt` | `kubectl cluster-info`: plano de control y DNS en ejecución. | IE1 |
| `01_eks_nodos.txt` | 2 nodos `Ready` con `v1.37.1-eks-9adbfea` y sus IPs. | IE1 |
| `01_eks_nodegroups.txt` | Managed Node Group `ng-observabilidad`. | IE1 |
| `02_istio_pods.txt` | `istiod`, ingress/egress gateway, Kiali y Prometheus en `Running`. | IE2 |
| `02_bookinfo_pods.txt` | 6 pods de Bookinfo en `2/2 Running`. | IE2 |
| `02_sidecars.txt` | `istio-proxy` inyectado en cada pod (contenedor nativo). | IE2 |
| `03_kiali_overview.png` | Panel de Kiali: malla, planos de control/datos y estado. | IE3 |
| `03_kiali_graph.png` | Grafo versionado `productpage → details/reviews → ratings`. | IE3 |
| `03_kiali_workloads.png` | Workloads de `bookinfo` con salud y tráfico. | IE3 |
| `03_prometheus.png` | Consulta `sum(rate(istio_requests_total{...}[5m]))` con resultados. | IE3 |
| `03_servicios.txt` | Servicios `LoadBalancer` con sus hostnames de ELB. | IE3 |
| `03_gateway.txt` | `Gateway`, `VirtualService` y `DestinationRule` aplicados. | IE3 |
| `04_cloudwatch_container_insights.png` | Container Insights del clúster: nodos, CPU y memoria. | IE4 |
| `04_cloudwatch_logs_streams.png` | Grupo de logs con streams `bookinfo`, `istio-system`, etc. | IE4 |
| `04_cloudwatch_logs_bookinfo.png` | Logs de acceso de Envoy de Bookinfo (`GET /productpage 200`). | IE4 |
| `04_cloudwatch_pods.txt` | Dos pods del agente (uno por nodo) en `Running`. | IE4 |
| `04_cloudwatch_logs.txt` | Streams y última marca de tiempo en CloudWatch Logs. | IE4 |
| `04_cloudwatch_metricas.txt` | Métricas disponibles en el namespace `ContainerInsights`. | IE4 |
| `05_recursos.txt` | Inventario final de pods, servicios y deployments. | IE5 |
| `05_versiones.txt` | Versión de cliente y servidor de Kubernetes. | IE5 |
| `05_costos_learner_lab.png` | Panel del Learner Lab con el consumo (1.1 de 50 USD). | IE6 |
| `05_limpieza.txt` | Verificación posterior a la limpieza (sin clúster, ELB ni log groups). | IE6 |
