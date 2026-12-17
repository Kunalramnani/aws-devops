variable "name" { type = string }
variable "vpc_id" { type = string }
variable "admin_cidr" { type = string }
variable "rds_client_cidrs" {
  type    = list(string)
  default = []
}
variable "tags" {
  type    = map(string)
  default = {}
}
