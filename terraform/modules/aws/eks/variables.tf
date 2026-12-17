variable "name" { type = string }
variable "subnet_ids" { type = list(string) }
variable "admin_cidr" { type = string }
variable "jenkins_role_arn" { type = string }
variable "jenkins_role_name" { type = string }
variable "cluster_version" {
  type    = string
  default = "1.32"
}
variable "node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}
variable "node_disk_size" {
  type    = number
  default = 30
}
variable "node_desired_size" {
  type    = number
  default = 2
}
variable "node_min_size" {
  type    = number
  default = 1
}
variable "node_max_size" {
  type    = number
  default = 3
}
variable "tags" {
  type    = map(string)
  default = {}
}
