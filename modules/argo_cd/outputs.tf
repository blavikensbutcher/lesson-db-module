output "access" {
  value = {
    url      = "https://localhost:8443"
    forward  = "kubectl -n ${helm_release.server.namespace} port-forward svc/argocd-server 8443:443"
    password = "kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
  }
}
