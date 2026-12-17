pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }

    environment {
        AWS_REGION       = 'ap-south-1'
        ECR_REPOSITORY   = 'aws-devops-lab-app'
        EKS_CLUSTER_NAME = 'aws-devops-lab-eks'
        K8S_NAMESPACE    = 'devops'
    }

    stages {
        stage('Checkout') {
            steps { checkout scm }
        }

        stage('Test') {
            steps {
                dir('app') { sh 'mvn -B clean test' }
            }
        }

        stage('Build image') {
            steps {
                script {
                    def gitSha = sh(script: 'git rev-parse --short=12 HEAD', returnStdout: true).trim()
                    env.IMAGE_TAG = "${gitSha}-${env.BUILD_NUMBER}"
                    env.AWS_ACCOUNT_ID = sh(script: 'aws sts get-caller-identity --query Account --output text', returnStdout: true).trim()
                    env.ECR_REGISTRY = "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com"
                    env.IMAGE_URI = "${env.ECR_REGISTRY}/${env.ECR_REPOSITORY}:${env.IMAGE_TAG}"
                }
                sh 'docker build -t "$IMAGE_URI" ./app'
            }
        }

        stage('Push image to ECR') {
            steps {
                sh '''
                    aws ecr get-login-password --region "$AWS_REGION" |
                      docker login --username AWS --password-stdin "$ECR_REGISTRY"
                    docker push "$IMAGE_URI"
                '''
            }
        }

        stage('Connect to EKS') {
            steps {
                sh '''
                    aws eks update-kubeconfig \\
                      --region "$AWS_REGION" \\
                      --name "$EKS_CLUSTER_NAME"
                    kubectl cluster-info
                    kubectl get nodes
                '''
            }
        }

        stage('Deploy to EKS') {
            steps {
                withCredentials([
                    string(credentialsId: 'db-username', variable: 'DB_USERNAME'),
                    string(credentialsId: 'db-password', variable: 'DB_PASSWORD')
                ]) {
                    sh '''
                        set +x
                        kubectl apply -f kubernetes/namespace.yaml
                        kubectl apply -f kubernetes/configmap.yaml
                        kubectl create secret generic db-secret \\
                          --namespace "$K8S_NAMESPACE" \\
                          --from-literal=DB_USERNAME="$DB_USERNAME" \\
                          --from-literal=DB_PASSWORD="$DB_PASSWORD" \\
                          --dry-run=client -o yaml | kubectl apply -f -
                        kubectl apply -f kubernetes/service.yaml
                        kubectl apply -f kubernetes/ingress.yaml
                        kubectl apply -f kubernetes/deployment.yaml
                        kubectl set image deployment/devops-app \\
                          devops-app="$IMAGE_URI" \\
                          --namespace "$K8S_NAMESPACE"
                        kubectl rollout status deployment/devops-app \\
                          --namespace "$K8S_NAMESPACE" --timeout=300s
                    '''
                }
            }
        }

        stage('Verify') {
            steps {
                sh '''
                    kubectl get pods,svc,ingress -n "$K8S_NAMESPACE"
                    kubectl rollout status deployment/devops-app \\
                      -n "$K8S_NAMESPACE" --timeout=60s
                '''
            }
        }
    }

    post {
        success { echo "Deployment successful: ${env.IMAGE_URI}" }
        failure { echo 'Pipeline failed. Review Jenkins logs and Kubernetes events.' }
        always { cleanWs() }
    }
}
