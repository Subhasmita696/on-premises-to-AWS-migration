output "ecr_repository_url" {
  description = "ECR repository URL for container images."
  value       = module.aws_ecr.repository_url
}

output "eks_cluster_name" {
  description = "EKS cluster name."
  value       = module.aws_eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "EKS cluster API endpoint."
  value       = module.aws_eks.cluster_endpoint
}

output "eks_cluster_ca_data" {
  description = "EKS cluster certificate authority data."
  value       = module.aws_eks.cluster_certificate_authority_data
}
