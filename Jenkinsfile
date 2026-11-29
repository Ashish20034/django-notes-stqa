
pipeline {
    agent { label 'Ash' }

    stages {
        stage('Code Checkout') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/Ashish20034/django-notes-stqa.git'
            }
        }

        stage('Docker Build') {
            steps {
                sh 'docker build -t notes-app:latest .'
            }
        }

        stage('Docker Validation') {
            steps {
                sh 'docker --version'
                sh 'docker images notes-app'
            }
        }

        stage('Django Tests') {
            steps {
                sh '''
                    docker run --rm notes-app:latest \
                    python manage.py test api \
                    --settings=notesapp.test_settings -v 2
                '''
            }
        }

        stage('Push to DockerHub') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerHubCreds',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh '''
                        echo "$DOCKER_PASS" | docker login \
                        -u "$DOCKER_USER" --password-stdin

                        docker tag notes-app:latest \
                        "$DOCKER_USER/notes-app:latest"

                        docker push "$DOCKER_USER/notes-app:latest"

                        docker logout
                    '''
                }
            }
        }

        stage('Deploy') {
            steps {
                echo 'Docker image pushed successfully.'
                echo 'Deployment stage ready.'
            }
        }
    }
}
