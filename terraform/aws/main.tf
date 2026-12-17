locals {
  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

module "networking" {
  source   = "../modules/aws/networking"
  name     = var.project_name
  vpc_cidr = var.vpc_cidr
  tags     = local.tags
}

module "security" {
  source           = "../modules/aws/security"
  name             = var.project_name
  vpc_id           = module.networking.vpc_id
  admin_cidr       = var.admin_cidr
  rds_client_cidrs = module.networking.private_subnet_cidrs
  tags             = local.tags
}

module "ecr" {
  source = "../modules/aws/ecr"
  name   = var.project_name
  tags   = local.tags
}

module "jenkins" {
  source = "../modules/aws/jenkins"

  name              = var.project_name
  jenkins_ami_id    = var.jenkins_ami_id
  instance_type     = var.jenkins_instance_type
  subnet_id         = module.networking.public_subnet_ids[0]
  security_group_id = module.security.jenkins_sg_id

  kubectl_version = var.kubectl_version
  tags             = var.tags
}

module "eks" {
  source              = "../modules/aws/eks"
  name                = var.project_name
  subnet_ids          = module.networking.private_subnet_ids
  admin_cidr          = var.admin_cidr
  jenkins_role_arn    = module.jenkins.instance_role_arn
  jenkins_role_name   = module.jenkins.instance_role_name
  cluster_version     = var.eks_cluster_version
  node_instance_types = var.eks_node_instance_types
  node_desired_size   = var.eks_node_desired_size
  node_min_size       = var.eks_node_min_size
  node_max_size       = var.eks_node_max_size
  tags                = local.tags
}

module "rds" {
  source            = "../modules/aws/rds"
  name              = var.project_name
  subnet_ids        = module.networking.private_subnet_ids
  security_group_id = module.security.rds_sg_id
  db_name           = var.db_name
  db_username       = var.db_username
  db_password       = var.db_password
  instance_class    = var.db_instance_class
  tags              = local.tags
}
