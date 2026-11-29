
pipeline {
    agent {
        label 'Ash'
    }

    environment {
        GEMINI_API_KEY = credentials('GEMINI_API_KEY')
    }

    stages {

        stage('code') {
            steps {
                sh 'mkdir -p reports/logs'
                sh 'rm -f reports/combined-failure.log reports/logs/*.log reports/failed-stage.txt'

                echo 'Code Checkout'

                git branch: 'main',
                    url: 'https://github.com/Ashish20034/django-notes-stqa.git'

                echo 'Code cloning successful'
            }
        }

        stage('build') {
            steps {
                sh '''
                    echo "Docker Build"
                    docker build -t notes-app:latest . > reports/logs/build.log 2>&1
                    rc=$?
                    cat reports/logs/build.log
                    exit $rc
                '''
            }
        }

        stage('Check Docker') {
            steps {
                sh '''
                    echo "Docker Check"
                    {
                        whoami
                        id
                        docker ps
                    } > reports/logs/docker-check.log 2>&1

                    rc=$?
                    cat reports/logs/docker-check.log
                    exit $rc
                '''
            }
        }

        stage('test') {
            steps {
                sh '''
                    echo "Django Tests"

                    docker run --rm notes-app:latest \
                    python manage.py test api \
                    --settings=notesapp.test_settings -v 2 \
                    > reports/logs/test.log 2>&1

                    rc=$?
                    cat reports/logs/test.log
                    exit $rc
                '''
            }
        }

        stage('AI Failure Test') {
            steps {
                sh '''
                    echo "AI Failure Test"
                    echo "Simulated failure for AI investigation testing" \
                    > reports/logs/ai-test.log

                    cat reports/logs/ai-test.log
                    exit 1
                '''
            }
        }

        stage('deploy') {
            steps {
                echo 'Deploying application'
                sh 'echo Deployment stage'
            }
        }
    }

    post {
        failure {
            script {
                echo 'Pipeline failed. Starting AI investigation.'

                sh '''
                    mkdir -p reports/logs

                    echo "Failed stage:" > reports/failed-stage.txt
                    echo "AI Failure Test" >> reports/failed-stage.txt

                    {
                        echo "Failed stage:"
                        cat reports/failed-stage.txt

                        echo ""
                        echo "Pipeline failure logs:"

                        for file in reports/logs/ai-test.log \
                                    reports/logs/build.log \
                                    reports/logs/docker-check.log \
                                    reports/logs/test.log
                        do
                            if [ -f "$file" ]; then
                                echo ""
                                echo "===== $file ====="
                                cat "$file"
                            fi
                        done
                    } > reports/combined-failure.log
                '''

                withCredentials([
                    string(
                        credentialsId: 'GEMINI_API_KEY',
                        variable: 'GEMINI_API_KEY'
                    )
                ]) {
                    sh '''
                        set +x

                        export LANG=C.UTF-8
                        export LC_ALL=C.UTF-8
                        export PYTHONUTF8=1
                        export PYTHONIOENCODING=utf-8

                        echo "Starting Gemini investigation..."

                        /home/ubuntu/.venv-ai/bin/python \
                        ai_agent/investigate.py \
                        --log reports/combined-failure.log \
                        --reports reports \
                        --stage "AI Failure Test" \
                        --build "$BUILD_NUMBER"
                    '''
                }

                archiveArtifacts(
                    artifacts: 'reports/*.md,reports/*.html,reports/combined-failure.log,reports/logs/*.log',
                    allowEmptyArchive: true
                )
            }
        }
    }
}
