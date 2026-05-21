output "cluster_name" {
  description = "EKS cluster name."
  value       = aws_eks_cluster.this.name
}

output "cluster_endpoint" {
  description = "EKS cluster endpoint."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority_data" {
  description = "EKS cluster certificate authority data."
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

output "subnet_ids" {
  description = "Public subnet IDs created for the cluster."
  value       = aws_subnet.public[*].id
}

output "vpc_id" {
  description = "VPC ID created for the cluster."
  value       = aws_vpc.this.id
}
