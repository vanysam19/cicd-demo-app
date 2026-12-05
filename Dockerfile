pipeline {
    agent any
    parameters {
        string(name: 'REPO_URL', defaultValue: 'https://github.com/vanysam19/cicd-demo-app.git', description: 'URL форка')
        string(name: 'GIT_BRANCH', defaultValue: 'master', description: 'Ветка')
        booleanParam(name: 'RUN_TESTS', defaultValue: true, description: 'Запускать тесты')
        booleanParam(name: 'DEPLOY', defaultValue: false, description: 'Локальный деплой')
        string(name: 'APP_PORT', defaultValue: '18080', description: 'Порт хоста')
    }
    stages {
        stage('Checkout') {
            steps {
                git url: params.REPO_URL, branch: params.GIT_BRANCH
                script {
                    env.SHA = sh(returnStdout: true, script: 'git rev-parse HEAD').trim()
                    env.IMAGE = "student-app:${env.BUILD_NUMBER}-${env.SHA.take(7)}"
                }
                echo "SHA=${env.SHA} BRANCH=${params.GIT_BRANCH} BUILD=${env.BUILD_NUMBER}"
            }
        }
        stage('Validate') {
            steps {
                script {
                    if (!params.REPO_URL.trim() || !params.GIT_BRANCH.trim()) {
                        error('REPO_URL и GIT_BRANCH не должны быть пустыми')
                    }
                    if (!(params.APP_PORT ==~ /\d+/) || params.APP_PORT.toInteger() < 1024 || params.APP_PORT.toInteger() > 65535) {
                        error('APP_PORT должен быть целым числом 1024-65535')
                    }
                    if (params.DEPLOY && !params.RUN_TESTS) {
                        error('DEPLOY=true запрещён при RUN_TESTS=false')
                    }
                    for (f in ['Dockerfile', '.dockerignore', 'Jenkinsfile', 'ansible/deploy.yml', 'requirements.txt']) {
                        if (!fileExists(f)) { error("Нет файла: ${f}") }
                    }
                }
            }
        }
        stage('Lint') {
            steps {
                sh '''
                    python3 -m venv .venv
                    . .venv/bin/activate
                    pip install -r requirements.txt flake8 coverage
                    flake8 src tests
                '''
            }
        }
        stage('Test') {
            when { expression { params.RUN_TESTS } }
            steps {
                sh '''
                    . .venv/bin/activate
                    coverage run -m unittest discover -s tests -v
                    coverage xml -o coverage.xml
                '''
            }
        }
        stage('Build Image') {
            steps {
                sh "docker build -t ${env.IMAGE} ."
                writeFile file: 'build-info.txt',
                    text: "SHA=${env.SHA}\nBRANCH=${params.GIT_BRANCH}\nBUILD=${env.BUILD_NUMBER}\nIMAGE=${env.IMAGE}\n"
            }
        }
        stage('Deploy') {
            when { expression { params.DEPLOY } }
            steps {
                sh "ansible-playbook ansible/deploy.yml -e image_name=${env.IMAGE} -e app_port=${params.APP_PORT}"
            }
        }
        stage('Verify') {
            when { expression { params.DEPLOY } }
            steps {
                sh "curl --fail http://127.0.0.1:${params.APP_PORT}/health"
            }
        }
    }
    post {
        always {
            echo "Итог: ${currentBuild.currentResult}"
            archiveArtifacts artifacts: 'build-info.txt, coverage.xml', allowEmptyArchive: true
        }
    }
}
