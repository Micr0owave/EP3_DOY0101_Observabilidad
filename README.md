# EP3 DOY0101 — Observabilidad de microservicios con Istio, Kiali y CloudWatch

Repositorio del encargo de la **Evaluación Parcial N°3 de Ingeniería DevOps (DOY0101)**.

Despliega Amazon EKS con `eksctl`, una malla de servicios Istio con microservicios Bookinfo, observabilidad de la malla con **Kiali + Prometheus** y observabilidad de infraestructura con **AWS CloudWatch** (Container Insights y logs).

## Arquitectura

```
Usuario → istio-ingressgateway (ELB)
            └─ productpage ─┬─ details
                            └─ reviews (v1/v2/v3) ── ratings

Observabilidad:
  Istio sidecars → Prometheus → Kiali        (plano de la malla)
  Nodos/pods/logs → CloudWatch Agent → CloudWatch (plano de infraestructura)
```

Detalle completo en [`docs/arquitectura.md`](docs/arquitectura.md) y el informe en [`docs/informe.md`](docs/informe.md).

## Estructura

```
k8s/
  cluster.yaml              # Clúster EKS declarativo (eksctl)
  istio/
    bookinfo.yaml           # Microservicios Bookinfo
    bookinfo-gateway.yaml   # Gateway de entrada
    destination-rule-all.yaml
    kiali.yaml              # Addon Kiali
    prometheus.yaml         # Addon Prometheus
  cloudwatch/
    namespace.yaml
    rbac.yaml               # Permisos de lectura del agente
    rbac-leader.yaml        # Leader election del DaemonSet
    configmap.yaml          # Métricas de clúster + logs de contenedores
    daemonset.yaml          # CloudWatch Agent
    secret.example.yaml     # Credenciales temporales (no versionar las reales)
scripts/
  deploy.sh                 # Despliegue completo
  traffic.sh                # Generación de tráfico
  cleanup.sh                # Limpieza y verificación de costos
  capture-evidencias.ps1    # Guarda salidas de comandos en docs/evidencias
docs/
  arquitectura.md
  informe.md
  evidencias/               # Capturas y salidas de comandos
```

## Requisitos

- AWS Academy Learner Lab iniciado (credenciales temporales vigentes).
- `awscli` v2, `eksctl`, `kubectl`, `istioctl` 1.32.x, `curl`.
- Rol del Learner Lab ya existente. **No se crean roles IAM nuevos.**

## Despliegue

```bash
# 1. Credenciales del Learner Lab (AWS Details → AWS CLI)
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
export AWS_SESSION_TOKEN=...
export AWS_REGION=us-east-1

# 2. Clúster + Istio + Bookinfo + Kiali/Prometheus + CloudWatch
bash scripts/deploy.sh

# 3. Tráfico real para el grafo de Kiali
bash scripts/traffic.sh

# 4. Endpoints públicos
kubectl -n istio-system get svc istio-ingressgateway kiali prometheus
```

Kiali queda disponible en `http://<KIALI_EXTERNAL_HOST>:20001/kiali/`.

## Evidencias

Las capturas y salidas de comandos están en [`docs/evidencias/`](docs/evidencias/) y el índice
que explica qué demuestra cada archivo está en [`docs/evidencias/README.md`](docs/evidencias/README.md).

La correspondencia con la pauta (IE1–IE6) está en [`docs/checklist-pauta.md`](docs/checklist-pauta.md).

## Limpieza y control de costos

```bash
bash scripts/cleanup.sh
```

El script elimina Bookinfo, Istio, los addons, el agente de CloudWatch y el clúster completo (nodos, VPC y balanceadores), y verifica que no queden recursos activos.

## Uso de IA

Ver la sección de declaración en [`docs/informe.md`](docs/informe.md). Las conclusiones y reflexiones personales son redactadas por los integrantes.
