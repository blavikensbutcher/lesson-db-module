resource "kubernetes_service_account_v1" "build" {
  metadata {
    name      = "jenkins-build"
    namespace = "jenkins"
  }
}

resource "helm_release" "jenkins" {
  name       = "jenkins"
  namespace  = "jenkins"
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = var.chart_version
  timeout    = 1200
  atomic     = true

  values = [
    file("${path.module}/values.yaml"),
    yamlencode({
      persistence = {
        storageClass = var.storage_class
      }
      controller = {
        JCasC = {
          configScripts = {
            pipeline = <<-YAML
              credentials:
                system:
                  domainCredentials:
                    - credentials:
                        - usernamePassword:
                            scope: GLOBAL
                            id: github-write
                            username: "$${jenkins-github-username}"
                            password: "$${jenkins-github-token}"
              jobs:
                - script: >
                    pipelineJob('django-ci') {
                      parameters {
                        stringParam('ECR_REPOSITORY', '${var.image_repository}', 'Django image repository')
                        stringParam('GITOPS_REPO', '${var.gitops_repo}', 'GitOps HTTPS repository')
                      }
                      triggers {
                        scm('H/2 * * * *')
                      }
                      definition {
                        cpsScm {
                          scm {
                            git {
                              remote { url('${var.source_repo}') }
                              branch('*/lesson-8-9')
                            }
                          }
                          scriptPath('Jenkinsfile')
                          lightweight(true)
                        }
                      }
                    }
            YAML
          }
        }
      }
    })
  ]

  depends_on = [kubernetes_service_account_v1.build]

  lifecycle {
    precondition {
      condition     = var.source_repo != var.gitops_repo
      error_message = "Use a separate GitOps repository for the Helm chart."
    }
  }
}
