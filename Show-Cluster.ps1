param([string]$Namespace)   # optional: .\Show-Cluster.ps1 -Namespace lab

$nodes = kubectl get nodes -o json | ConvertFrom-Json
$pods  = kubectl get pods -A -o json | ConvertFrom-Json
if ($Namespace) { $pods.items = $pods.items | Where-Object { $_.metadata.namespace -eq $Namespace } }

$nodes.items | Group-Object { $_.metadata.labels.agentpool } | ForEach-Object {
  "POOL: $($_.Name)"
  foreach ($n in $_.Group) {
    "  NODE: $($n.metadata.name)"
    $pods.items |
      Where-Object { $_.spec.nodeName -eq $n.metadata.name } |
      Sort-Object { $_.metadata.namespace }, { $_.metadata.name } |
      ForEach-Object { "      [{0}] {1}  ({2})" -f $_.metadata.namespace, $_.metadata.name, $_.status.phase }
  }
}