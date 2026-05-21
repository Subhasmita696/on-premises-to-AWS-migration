variable "environment" {
  description = "Deployment environment name."
  type        = string
  default     = "dev"
}

variable "repository_name" {
  description = "Name of the ECR repository to create."
  type        = string
  default     = "app-repo"
}

variable "tags" {
  description = "Tags to apply to the ECR repository."
  type        = map(string)
  default     = {}
}
