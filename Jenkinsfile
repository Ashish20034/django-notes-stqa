
@Library('Shared')_

pipeline {
    agent {
        label 'Ash'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    stages {

        stage('Code Checkout') {
            steps {
                echo 'Checking out latest application code'
                sh 'whoami'

                clone(
                    'https://github.com/Ashish20034/django-notes-stqa.git',
                    'main'
                )
            }
        }

        stage('Docker Build') {
            steps {
                echo 'Building updated Django and React application'

                dockerbuild('notes-app', 'latest')
            }
        }

        stage('Docker Validation') {
            steps {
                sh 'docker image inspect notes-app:latest'
            }
        }

        stage('Django Tests') {
            steps {
                echo 'Running Django automated tests'

                sh '''
                    docker run --rm notes-app:latest \
                    python manage.py test api \
                    --settings=notesapp.test_settings -v 2
                '''
            }
        }

        stage('Push to DockerHub') {
            steps {
                echo 'Pushing tested image to DockerHub'

                dockerpush(
                    'dockerHubCreds',
                    'notes-app',
                    'latest'
                )
            }
        }

        stage('Deploy') {
            steps {
                echo 'Deploying updated application'

                deploy()
            }
        }

    }

    post {
        success {
            echo 'CI/CD pipeline completed successfully!'
            echo 'Application deployment completed.'
        }

        failure {
            echo 'Pipeline failed.'
            echo 'Deployment will not proceed after a failed stage.'
        }

        always {
            echo 'Jenkins pipeline execution finished.'
        }
    }
}
