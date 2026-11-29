
@Library('Shared')_

pipeline {
    agent { label 'Ash' }

    parameters {
        booleanParam(
            name: 'RUN_AI_FAILURE_TEST',
            defaultValue: false,
            description: 'Enable intentional failure for Gemini AI investigation demo'
        )
    }

    stages {
        stage("Code clone") {
            steps {
                sh "whoami"
                clone(
                    "https://github.com/Ashish20034/django-notes-stqa.git",
                    "main"
                )
            }
        }

        stage("Code Build") {
            steps {
                dockerbuild("notes-app", "latest")
            }
        }

        stage("Test") {
            steps {
                sh '''
                    docker run --rm notes-app:latest \
                    python manage.py test api \
                    --settings=notesapp.test_settings -v 2
                '''
            }
        }

        stage("AI Failure Test") {
            when {
                expression {
                    params.RUN_AI_FAILURE_TEST
                }
            }
            steps {
                echo "Triggering intentional failure for Gemini investigation"
                sh 'exit 1'
            }
        }

        stage("Push to DockerHub") {
            when {
                expression {
                    !params.RUN_AI_FAILURE_TEST
                }
            }
            steps {
                dockerpush("dockerHubCreds", "notes-app", "latest")
            }
        }

        stage("Deploy") {
            when {
                expression {
                    !params.RUN_AI_FAILURE_TEST
                }
            }
            steps {
                deploy()
            }
        }
    }

    post {
        failure {
            script {
                echo "Pipeline failed. Starting Gemini AI investigation."

                sh '''
                    mkdir -p reports

                    if [ ! -f reports/combined-failure.log ]; then
                        echo "Failure log was not collected by the pipeline." \
                            > reports/combined-failure.log
                    fi

                    /home/ubuntu/.venv-ai/bin/python \
                    ai_agent/investigate.py \
                    --log reports/combined-failure.log \
                    --reports reports \
                    --stage "${FAILED_STAGE:-${STAGE_NAME:-Unknown}}" \
                    --build "$BUILD_NUMBER"
                '''
            }
        }

        always {
            archiveArtifacts(
                artifacts: 'reports/**/*.md,reports/**/*.html,reports/*.log',
                allowEmptyArchive: true,
                fingerprint: true
            )

            echo "Pipeline execution completed."
        }
    }
}
