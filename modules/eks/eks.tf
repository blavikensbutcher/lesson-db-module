resource "aws_eks_cluster" "django" {
  name     = var.name
  role_arn = var.cluster_role_arn

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = true
  }

  vpc_config {
    subnet_ids              = var.subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = [var.admin_cidr]
  }
}

resource "aws_eks_node_group" "workers" {
  cluster_name    = aws_eks_cluster.django.name
  node_group_name = "django"
  node_role_arn   = var.node_role_arn
  subnet_ids      = var.subnet_ids
  instance_types  = ["t3.medium"]

  scaling_config {
    desired_size = 2
    min_size     = 2
    max_size     = 3
  }
}

resource "aws_eks_addon" "metrics" {
  cluster_name = aws_eks_cluster.django.name
  addon_name   = "metrics-server"
  depends_on   = [aws_eks_node_group.workers]
}
