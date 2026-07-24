pipeline {
    agent { label 'java21' }

    options {
        buildDiscarder(logRotator(numToKeepStr: '20'))
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
    }

    stages {
        stage('Test and Build') {
            steps {
                sh './gradlew clean check bootJar --no-daemon'
            }
            post {
                always {
                    junit allowEmptyResults: false, testResults: 'build/test-results/test/*.xml'
                    archiveArtifacts artifacts: 'build/reports/jacoco/test/**', allowEmptyArchive: true
                    archiveArtifacts artifacts: 'build/libs/*.jar', fingerprint: true
                }
            }
        }

        stage('SonarQube Analysis') {
            steps {
                withSonarQubeEnv('SonarQube') {
                    sh './gradlew sonar --no-daemon'
                }
            }
        }

        stage('Quality Gate') {
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }

        stage('Trivy Filesystem Scan') {
            steps {
                sh '''
                    trivy fs \
                      --exit-code 1 \
                      --ignore-unfixed \
                      --severity HIGH,CRITICAL \
                      --skip-dirs .gradle \
                      --skip-dirs build \
                      .
                '''
            }
        }

        stage('Deploy to EC2') {
            when {
                expression {
                    env.BRANCH_NAME == 'main' ||
                        env.GIT_BRANCH == 'main' ||
                        env.GIT_BRANCH == 'origin/main'
                }
            }
            steps {
                withCredentials([
                    string(credentialsId: 'ec2-host', variable: 'EC2_HOST')
                ]) {
                    sshagent(credentials: ['ec2-ssh-key']) {
                        sh '''
                            ./deploy/deploy-ec2.sh \
                              "${EC2_HOST}" \
                              "${EC2_USER:-ec2-user}" \
                              build/libs/api-*.jar
                        '''
                    }
                }
            }
        }
    }

    post {
        always {
            cleanWs()
        }
    }
}
