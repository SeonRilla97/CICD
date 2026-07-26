pipeline {
    agent any

    stages {
        stage('GitHub Connection Test') {
            steps {
                echo "GitHub 연동 성공"
                echo "브랜치: ${env.BRANCH_NAME}"
                echo "커밋: ${env.GIT_COMMIT}"

                sh '''
                    echo "현재 작업 경로: $(pwd)"
                    git log -1 --oneline
                    ls -la
                '''
            }
        }
    }
}
