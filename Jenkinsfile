pipeline {
    agent any
    environment {
        CONTAINER_NAME  = "nginx-devops"
        NGINX_PORT      = "8080"
        STUDENT_NAME    = "Toktar Abdulaziz"
    }
    stages {
        stage('Checkout') {
            steps {
                echo "Получение кода из git"
                checkout scm
            }
        }
        stage('Validate') {
            steps {
                sh 'terraform validate'
                sh 'ansible-playbook playbook.yml --syntax-check -i "localhost,"'
            }
        }
        stage('Infra Up') {
            steps {
                sh 'terraform init -input=false'
                sh 'terraform apply -input=false -auto-approve'
                sh 'sleep 5'
            }
        }
        stage('Configure') {
            steps {
                sh 'ansible-playbook playbook.yml -i "localhost," -c local'
            }
        }
        stage('Smoke Test') {
            steps {
                sh 'curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:${NGINX_PORT} | grep 200'
            }
        }
        stage('Destroy') {
            when { expression { return params.DESTROY_INFRA == true } }
            steps {
                sh 'terraform destroy -auto-approve -input=false'
            }
        }
    }
    post {
        always { echo "Pipeline завершён: ${currentBuild.currentResult}" }
        success { echo "Сайт доступен: http://127.0.0.1:${NGINX_PORT}" }
        failure { echo "Деплой провалился — проверь логи" }
    }
}
