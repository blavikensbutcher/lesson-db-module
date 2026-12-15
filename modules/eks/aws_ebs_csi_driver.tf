resource "aws_eks_addon" "pod_identity" {
  cluster_name = aws_eks_cluster.django.name
  addon_name   = "eks-pod-identity-agent"
}

resource "aws_eks_addon" "ebs_csi" {
  cluster_name = aws_eks_cluster.django.name
  addon_name   = "aws-ebs-csi-driver"

  pod_identity_association {
    role_arn        = var.ebs_role_arn
    service_account = "ebs-csi-controller-sa"
  }

  depends_on = [aws_eks_addon.pod_identity, aws_eks_node_group.workers]
}

resource "aws_eks_pod_identity_association" "jenkins_build" {
  cluster_name    = aws_eks_cluster.django.name
  namespace       = "jenkins"
  service_account = "jenkins-build"
  role_arn        = var.ci_role_arn

  depends_on = [aws_eks_addon.pod_identity]
}
