# Informe EP3 — Observabilidad de microservicios con Istio, Kiali y CloudWatch

**Asignatura:** DOY0101 — Ingeniería DevOps
**Evaluación:** Parcial N°3 (30 %)
**Integrantes:** Jesus Garcia Reinoso
**Fecha:** diciembre de 2026

---

## 1. Resumen

Se desplegó un clúster de Amazon EKS con `eksctl`, se instaló Istio 1.32 con inyección automática de sidecars y se desplegó la aplicación de microservicios Bookinfo. La malla se observó con Kiali y Prometheus, expuestos mediante servicios `LoadBalancer`, y la infraestructura se monitoreó con AWS CloudWatch (Container Insights y logs). Finalmente se eliminaron todos los recursos para evitar cobros en el Learner Lab.

## 2. IE1 — Clúster EKS con eksctl

El clúster se define de forma declarativa en `k8s/cluster.yaml`:

- Nombre: `ep3-observabilidad`, región `us-east-1`.
- Versión de Kubernetes: **1.37** (EKS).
- Managed Node Group `ng-observabilidad` con 2 nodos `t3.large` (mínimo 2, máximo 3).
- Se reutilizan los roles existentes del Learner Lab (`LabEksClusterRole` y `LabEksNodeRole`); **no se crearon roles IAM nuevos**.
- Etiquetas `proyecto`, `asignatura` y `ambiente` para trazabilidad y control de costos.

Comando de creación:

```bash
eksctl create cluster -f k8s/cluster.yaml
```

Resultado verificado:

- `kubectl get nodes` → 2 nodos `Ready`, versión `v1.37.1-eks-9adbfea`
  (`ip-192-168-23-23.ec2.internal` y `ip-192-168-38-8.ec2.internal`).
- `aws eks list-nodegroups` → `ng-observabilidad`.
- API server: `https://D7843C6B0FA29C840526D1B47E6F9D52.gr7.us-east-1.eks.amazonaws.com`.

Evidencias: `docs/evidencias/01_eks_nodos.txt`, `docs/evidencias/01_eks_cluster.txt`, `docs/evidencias/01_eks_nodegroups.txt`, `docs/evidencias/01_eks_cluster.png`.

## 3. IE2 — Istio y microservicios con sidecars

Se instaló Istio con perfil `demo` y se habilitó la inyección automática en el namespace `bookinfo`:

```bash
istioctl install --set profile=demo -y
kubectl label namespace bookinfo istio-injection=enabled --overwrite
kubectl apply -f k8s/istio/bookinfo.yaml -n bookinfo
kubectl apply -f k8s/istio/bookinfo-gateway.yaml -n bookinfo
kubectl apply -f k8s/istio/destination-rule-all.yaml -n bookinfo
```

Componentes de la malla en `istio-system`:

| Pod | Estado |
|---|---|
| `istiod-5b4f5c4699-b7wdg` | `1/1 Running` |
| `istio-ingressgateway-59859d889c-4kt8s` | `1/1 Running` |
| `istio-egressgateway-84b6d9fcb9-vcmfx` | `1/1 Running` |
| `kiali-6699bbc6db-4kzks` | `1/1 Running` |
| `prometheus-6447557fdc-295wz` | `2/2 Running` |

Los seis pods de Bookinfo quedaron `2/2 Running`: el contenedor de la aplicación y el proxy
`istio-proxy` (Istio 1.32 lo inyecta como contenedor nativo con `restartPolicy: Always`).
`GET http://<ingress>/productpage` responde **HTTP 200**, con las llamadas internas registradas
por los sidecars (`inbound|9080||`, `outbound|9080||reviews...`).

Evidencias: `docs/evidencias/02_istio_pods.txt`, `docs/evidencias/02_bookinfo_pods.txt`, `docs/evidencias/02_sidecars.txt`.

## 4. IE3 — Kiali + Prometheus y grafo de la malla

Kiali y Prometheus se instalaron desde los addons de Istio y se expusieron con `Service` tipo `LoadBalancer`:

```bash
kubectl apply -f k8s/istio/prometheus.yaml
kubectl apply -f k8s/istio/kiali.yaml
kubectl patch svc kiali -n istio-system -p '{"spec":{"type":"LoadBalancer"}}'
kubectl patch svc prometheus -n istio-system -p '{"spec":{"type":"LoadBalancer"}}'
```

Endpoints públicos obtenidos:

| Servicio | URL |
|---|---|
| `istio-ingressgateway` | `http://aa9e688f256c24a81878ce10fb1fc89e-956180159.us-east-1.elb.amazonaws.com` |
| Kiali | `http://ad077298b0f384f1ab1200a40bf438eb-1145416485.us-east-1.elb.amazonaws.com:20001/kiali/` |
| Prometheus | `http://a5cd799a968ee45868f7246adf2fb28b-1863811528.us-east-1.elb.amazonaws.com:9090` |

Se generó tráfico con `scripts/traffic.sh` (350 peticiones a `productpage`) para poblar el grafo. En Kiali se observan:

- Topología `productpage → details / reviews → ratings`.
- Tráfico dividido entre `reviews` v1, v2 y v3.
- Latencia y porcentaje de errores por arista.
- Estado de los sidecars y del ingress gateway.

En Prometheus se consultó `sum(rate(istio_requests_total{destination_workload_namespace="bookinfo"}[5m]))`,
que devuelve la tasa de peticiones por segundo de la malla y confirma que las métricas de los
sidecars están siendo recolectadas.

Indicadores observados en Kiali durante la prueba de carga (últimos 5 minutos):

| Servicio | Tasa de error | Latencia media |
|---|---|---|
| `productpage` | 0.00 % | 69.95 ms |
| `reviews` | 0.00 % | 41.47 ms |
| `ratings` | 0.00 % | 5.25 ms |
| `details` | 0.00 % | 4.79 ms |

Tráfico agregado: **1.6 RPS entrante / 1.5 RPS saliente**, 9 aplicaciones saludables y
0 fallos. El grafo registró **5 aplicaciones (7 versiones), 4 servicios y 11 conexiones**.
La latencia mayor de `productpage` se explica porque es el servicio que orquesta las
llamadas a `details`, `reviews` y `ratings`.

Evidencias: `docs/evidencias/03_kiali_graph.png`, `docs/evidencias/03_kiali_overview.png`, `docs/evidencias/03_kiali_workloads.png`, `docs/evidencias/03_prometheus.png`, `docs/evidencias/03_servicios.txt`, `docs/evidencias/03_gateway.txt`.

## 5. IE4 — CloudWatch (Container Insights y logs)

Se desplegó el CloudWatch Agent como DaemonSet en el namespace `amazon-cloudwatch` (un pod por nodo,
`1/1 Running` en ambos), con:

- Métricas de Kubernetes hacia el namespace `ContainerInsights`: CPU, memoria, red y filesystem por nodo y por pod.
- Logs de contenedores hacia el grupo `/aws/containerinsights/ep3-observabilidad/application`.

La consola de CloudWatch muestra el clúster `ep3-observabilidad` con 2 nodos `Ready`, y el grupo de
logs contiene los streams `bookinfo`, `istio-system`, `ep3-observabilidad` y `{host_name}`. En el
stream `bookinfo` se leen las líneas de acceso de Envoy, por ejemplo:

```
"GET /productpage HTTP/1.1" 200 - via_upstream ... inbound|9080||
"GET /reviews/0 HTTP/1.1"  200 - via_upstream ... outbound|9080||reviews.bookinfo.svc.cluster.local
```

Métricas confirmadas con `aws cloudwatch list-metrics --namespace ContainerInsights`:
`node_cpu_utilization`, `node_memory_utilization`, `node_network_total_bytes`,
`pod_cpu_utilization`, `pod_memory_utilization`, `pod_network_rx_bytes`,
`service_number_of_running_pods`, `cluster_node_count`, `cluster_failed_node_count`, entre otras.

> **Limitación del entorno:** el Learner Lab bloquea `iam:AttachRolePolicy`, por lo que no es posible crear el rol de IRSA que normalmente usa el add-on de CloudWatch. El agente se autentica con las credenciales temporales del laboratorio inyectadas en un Secret, que se elimina en la limpieza.

> **Sobre el aviso de la consola:** Container Insights muestra un aviso de que el clúster
> no está incorporado al add-on de *observabilidad mejorada* para EKS. Ese add-on requiere
> permisos IAM que el Learner Lab no permite; el agente desplegado publica igualmente las
> métricas básicas de nodos, pods y contenedores en el namespace `ContainerInsights`,
> lo que se verificó con la CLI y se ve en los widgets del panel.

**Diferencia con Kiali/Prometheus:**

| Pregunta | Kiali + Prometheus | CloudWatch |
|---|---|---|
| ¿Qué servicio falla y en qué ruta? | Sí (malla) | No |
| ¿Cuánta CPU/memoria consume cada nodo o pod? | No | Sí (Container Insights) |
| ¿Qué línea de log emitió el contenedor? | Parcial (access logs) | Sí (CloudWatch Logs) |
| ¿Cómo se comporta la infraestructura AWS? | No | Sí |

Evidencias: `docs/evidencias/04_cloudwatch_container_insights.png`, `docs/evidencias/04_cloudwatch_logs_bookinfo.png`, `docs/evidencias/04_cloudwatch_logs_streams.png`, `docs/evidencias/04_cloudwatch_pods.txt`, `docs/evidencias/04_cloudwatch_logs.txt`, `docs/evidencias/04_cloudwatch_metricas.txt`.

## 6. IE5 — Arquitectura y toma de decisiones

La arquitectura completa está en `docs/arquitectura.md`. En síntesis:

- **Istio** provee la capa de datos (sidecars) y la telemetría de tráfico.
- **Prometheus** almacena las métricas de la malla.
- **Kiali** las visualiza y permite diagnosticar rutas, latencias, errores y configuración.
- **CloudWatch** cubre la infraestructura y los logs, un plano que la malla no observa.

Ejemplo de decisión técnica: si Kiali muestra latencia alta en `reviews` y CloudWatch muestra la CPU del nodo al 95 %, la causa probable es saturación de recursos y la acción es escalar nodos o limitar réplicas; si la CPU está normal, la causa está en la aplicación o en una regla de Istio.

## 7. IE6 — Operación responsable y limpieza

La limpieza se ejecutó en este orden: cargas de trabajo, Prometheus/Kiali, agente de CloudWatch,
`istioctl uninstall --purge`, `eksctl delete cluster -f k8s/cluster.yaml --force` y, por último,
la eliminación de los grupos de logs de Container Insights.

Verificación final (ver `docs/evidencias/05_limpieza.txt`):

| Recurso | Resultado |
|---|---|
| Clústeres EKS | ninguno |
| Balanceadores (`elbv2`) | ninguno |
| Stacks CloudFormation de `eksctl` | ninguno |
| Grupos de logs `/aws/containerinsights/ep3-observabilidad/*` | ninguno |

El consumo del Learner Lab durante toda la evaluación fue de **1.1 de 50 USD** y la sesión se
cerró sin recursos del proyecto activos, cumpliendo el uso responsable y costo-eficiente del entorno.

Evidencias: `docs/evidencias/05_limpieza.txt`, `docs/evidencias/05_costos_learner_lab.png`.

## 8. Conclusiones

De lo que aprendí haciendo esta evaluación fue que estas herramientas ayudan realmente al desarrollo y a la operación de los sistemas, porque permiten visualizar los datos y la comunicación entre las aplicaciones de una empresa. Me resultó interesante ver cómo Istio y Kiali muestran el tráfico entre los servicios, mientras que CloudWatch entrega las métricas y los logs de la infraestructura. Fue un trabajo muy interesante y ojalá algún día pueda aplicarlo laboralmente.


## 9. Declaración de uso de IA

El uso de la IA en este proyecto fue para redactar, ordenar y guiarme de mejor manera en el desarrollo de la evaluación. Me ayudó a expresar mejor las ideas y a no olvidar detalles importantes que aportan al informe (tengo muy mala memoria). También la utilicé como apoyo para generar y ajustar los manifiestos YAML y los comandos del despliegue, revisando y validando siempre los resultados antes de incluirlos. Las conclusiones de la sección 8 recogen mi experiencia y fueron revisadas por mí.
