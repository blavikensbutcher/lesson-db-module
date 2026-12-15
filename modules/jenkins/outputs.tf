output "access" {
  value = {
    url      = "http://localhost:8080"
    forward  = "kubectl -n ${helm_release.jenkins.namespace} port-forward svc/jenkins 8080:8080"
    password = "kubectl -n jenkins get secret jenkins -o jsonpath='{.data.jenkins-admin-password}' | base64 -d"
  }
}
