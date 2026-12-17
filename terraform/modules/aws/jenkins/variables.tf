
variable "name" {
  type = string
}

variable "jenkins_ami_id" {
  description = "Approved Amazon Linux 2023 AMI ID"
  type        = string
}

variable "instance_type" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "security_group_id" {
  type = string
}

variable "kubectl_version" {
  type    = string
  default = "1.32"
}

variable "tags" {
  type    = map(string)
  default = {}
}
