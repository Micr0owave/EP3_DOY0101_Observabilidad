# Captura las salidas de comandos usadas como evidencia en docs/evidencias.
# Uso: powershell -ExecutionPolicy Bypass -File scripts/capture-evidencias.ps1
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'docs\evidencias'
New-Item -ItemType Directory -Force -Path $out | Out-Null
$env:AWS_PROFILE = 'lab'

function Save($name, $cmd) {
  $file = Join-Path $out $name
  "== $name ==" | Out-File -FilePath $file -Encoding utf8
  $res = Invoke-Expression "$cmd 2>&1"
  $res | Out-File -FilePath $file -Encoding utf8 -Append
  "OK $name"
}

Save '01_eks_cluster.txt'     'kubectl cluster-info'
Save '01_eks_nodos.txt'       'kubectl get nodes -o wide'
Save '01_eks_nodegroups.txt'  'aws eks list-nodegroups --cluster-name ep3-observabilidad --query nodegroups --output text'
Save '02_istio_pods.txt'      'kubectl get pods -n istio-system'
Save '02_bookinfo_pods.txt'   'kubectl get pods -n bookinfo -o wide'
Save '02_sidecars.txt'        'kubectl get pods -n bookinfo -o jsonpath="{range .items[*]}{.metadata.name}{\"`t\"}{.spec.containers[*].name}{\"`n\"}{end}"'
Save '03_servicios.txt'       'kubectl get svc istio-ingressgateway kiali prometheus -n istio-system'
Save '03_gateway.txt'         'kubectl get gateway,virtualservice,destinationrule -n bookinfo'
Save '04_cloudwatch_pods.txt' 'kubectl get pods -n amazon-cloudwatch'
Save '04_cloudwatch_logs.txt' 'aws logs describe-log-streams --log-group-name /aws/containerinsights/ep3-observabilidad/application --order-by LastEventTime --descending --max-items 5 --query "logStreams[].[logStreamName,lastEventTimestamp]" --output text'
Save '04_cloudwatch_metricas.txt' 'aws cloudwatch list-metrics --namespace ContainerInsights --query "Metrics[].MetricName" --output text'
Save '05_recursos.txt'        'kubectl get all -n bookinfo'
Save '05_versiones.txt'       'kubectl version --output=yaml'
