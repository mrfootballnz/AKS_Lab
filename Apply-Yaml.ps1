param(
  [Parameter(Mandatory)][string]$File
)

if (-not $env:ACR_LOGIN_SERVER) {
  throw "ACR_LOGIN_SERVER is not set. Run: `$env:ACR_LOGIN_SERVER = terraform -chdir=infra output -raw acr_login_server"
}

(Get-Content $File -Raw).Replace('${ACR_LOGIN_SERVER}', $env:ACR_LOGIN_SERVER) | kubectl apply -f -
