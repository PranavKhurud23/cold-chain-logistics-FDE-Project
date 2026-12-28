variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "project_name" {
  type    = string
  default = "cold-chain-fde"
}

variable "instance_type" {
  type    = string
  default = "t3.small"
}

variable "root_volume_size" {
  type    = number
  default = 30
}

variable "allowed_cidr" {
  type        = string
  description = "Your IPv4 /32 CIDR for SSH (22) and MSSQL (1433)"
}

variable "mssql_sa_password" {
  type      = string
  sensitive = true
}
