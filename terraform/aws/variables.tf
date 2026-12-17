variable "aws_region" {
  type    = string
  default = "ap-south-1"
}
variable "jenkins_ami_id" {
  description = "Amazon Linux 2023 AMI ID for Jenkins"
  type        = string
}
variable "project_name" {
  type    = string
  default = "aws-devops-lab"
}
variable "environment" {
  type    = string
  default = "lab"
}
variable "vpc_cidr" {
  type    = string
  default = "10.10.0.0/16"
}
variable "kubectl_version" {
  description = "Kubectl version"
  type        = string
  default     = "1.31.0"
}
variable "admin_cidr" {
  description = "Your public IPv4 CIDR (/32 recommended); restricts Jenkins UI and EKS public API access."
  type        = string
  validation {
    condition     = can(cidrhost(var.admin_cidr, 0))
    error_message = "admin_cidr must be a valid IPv4 CIDR, e.g. 203.0.113.10/32."
  }
}
variable "db_username" {
  type      = string
  sensitive = true
}
variable "db_password" {
  type      = string
  sensitive = true
}
variable "db_name" {
  type    = string
  default = "devopsdb"
}
variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}
variable "jenkins_instance_type" {
  type    = string
  default = "t3.medium"
}
variable "eks_cluster_version" {
  type    = string
  default = "1.32"
}
variable "eks_node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}
variable "eks_node_desired_size" {
  type    = number
  default = 2
}
variable "eks_node_min_size" {
  type    = number
  default = 1
}
variable "eks_node_max_size" {
  type    = number
  default = 3
}
variable "tags" {
  description = "Common resource tags"
  type        = map(string)

  default = {
    Environment = "Dev"
    Project     = "Jenkins"
    ManagedBy   = "Terraform"
  }
}