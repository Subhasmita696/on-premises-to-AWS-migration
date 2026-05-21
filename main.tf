module "aws_ecr" {
  source = "./modules/aws_ecr_repository"

  environment     = var.environment
  repository_name = var.ecr_repository_name
  tags = {
    Environment = var.environment
    Project     = var.application_name
  }
}

module "aws_eks" {
  source = "./modules/aws_eks_cluster"

  environment                 = var.environment
  cluster_name                = var.cluster_name
  kubernetes_version          = var.kubernetes_version
  node_group_desired_capacity = var.node_group_desired_capacity
  node_group_min_capacity     = var.node_group_min_capacity
  node_group_max_capacity     = var.node_group_max_capacity
  node_group_instance_types   = var.node_group_instance_types
  vpc_cidr                    = var.vpc_cidr
}
