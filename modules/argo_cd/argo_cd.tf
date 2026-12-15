resource "helm_release" "server" {
  name       = "argocd"
  namespace  = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.chart_version
  timeout    = 900
  atomic     = true
  values     = [file("${path.module}/values.yaml")]
}

resource "helm_release" "applications" {
  name      = "lesson9-apps"
  namespace = helm_release.server.namespace
  chart     = "${path.module}/charts"
  values = [yamlencode({
    applications = [{
      name    = "django"
      repoURL = var.gitops_repo
    }]
  })]
  depends_on = [helm_release.server]
}
