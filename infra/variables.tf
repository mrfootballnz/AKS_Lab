variable "location" {
  type    = string
  default = "australiaeast"
}

variable "prefix" {
  type    = string
  default = "payk8s"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "kubernetes_version" {
  type        = string
  default     = "1.36"
  description = "Minor version; AKS picks the latest supported patch."
}

variable "vm_size" {
  type        = string
  default     = "Standard_D2s_v5"
  description = "2 vCPU / 8 GiB."
}

variable "tags" {
  type = map(string)
  default = {
    project = "aks-payments-lab"
    owner   = "DS-Modernization"
  }
}

variable "admin_object_id" {
  type        = string
  description = "Object ID of the human admin who gets cluster access."
}