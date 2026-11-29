
pipeline {
    agent { label 'Ash' }

    environment {
        AI_PYTHON = '/home/ubuntu/.venv-ai/bin/python'
        HOME = '/home/ubuntu'
        LANG = 'C.UTF-8'
        LC_ALL = 'C.UTF-8'
        PYTHONUTF8 = '1'
        PYTHONIOENCODING = 'utf-8'
        PYTHONUNBUFFERED = '1'
    }

    stages {

        stage("code") {
            steps {
                script {
                    sh '''
                        mkdir -p reports/logs
                        rm -f reports/*.md reports/*.html
                        rm -f reports/*.log reports/logs/*.log
                        echo "Code Checkout" > reports/failed-stage.txt
                    '''

                    try {
                        git url: "https://github.com/Ashish20034/django-notes-stqa.git",
                            branch: "main"

                        sh '''
                            echo "===== CHECKED OUT CODE ====="
                            git log -1 --oneline
                            git log -1 --oneline -- ai_agent/investigate.py
                            git status --short
                            ls -la ai_agent/investigate.py
                            ls -la .dockerignore
                        '''

                        echo "Code cloning successful"

                    } catch (err) {
                        sh '''
                            echo "Git checkout failed." \
                                > reports/logs/code.log
                        '''
                        throw err
                    }
                }
            }
        }

        stage("build") {
            steps {
                script {
                    sh 'echo "Docker Build" > reports/failed-stage.txt'

                    int result = sh(
                        returnStatus: true,
                        script: '''
                            docker build -t notes-app:latest . \
                                > reports/logs/build.log 2>&1

                            rc=$?
                            cat reports/logs/build.log
                            exit $rc
                        '''
                    )

                    if (result != 0) {
                        error("Docker image build failed")
                    }
                }
            }
        }

        stage("Check Docker") {
            steps {
                script {
                    sh 'echo "Docker Check" > reports/failed-stage.txt'

                    int result = sh(
                        returnStatus: true,
                        script: '''
                            {
                                whoami
                                id
                                docker ps
                            } > reports/logs/docker-check.log 2>&1

                            rc=$?
                            cat reports/logs/docker-check.log
                            exit $rc
                        '''
                    )

                    if (result != 0) {
                        error("Docker check failed")
                    }
                }
            }
        }

        stage("test") {
            steps {
                script {
                    sh 'echo "Django Tests" > reports/failed-stage.txt'

                    int result = sh(
                        returnStatus: true,
                        script: '''
                            docker run --rm notes-app:latest \
                                python manage.py test api \
                                --settings=notesapp.test_settings -v 2 \
                                > reports/logs/test.log 2>&1

                            rc=$?
                            cat reports/logs/test.log
                            exit $rc
                        '''
                    )

                    if (result != 0) {
                        error("Django API tests failed")
                    }
                }
            }
        }

        // TEMPORARY FAILURE TEST
        stage("AI Failure Test") {
            steps {
                script {
                    sh 'echo "AI Failure Test" > reports/failed-stage.txt'

                    sh '''
                        echo "Simulated failure for AI investigation testing" \
                            > reports/logs/ai-test.log

                        cat reports/logs/ai-test.log
                        exit 1
                    '''
                }
            }
        }

        stage("deploy") {
            steps {
                script {
                    sh 'echo "Deployment" > reports/failed-stage.txt'

                    int result = sh(
                        returnStatus: true,
                        script: '''
                            docker compose up -d --build \
                                > reports/logs/deploy.log 2>&1

                            rc=$?
                            cat reports/logs/deploy.log
                            exit $rc
                        '''
                    )

                    if (result != 0) {
                        error("Deployment failed")
                    }
                }
            }
        }
    }

    post {
        failure {
            script {
                echo "Pipeline failed. Starting AI investigation."

                sh '''
                    mkdir -p reports/logs

                    {
                        echo "Failed stage:"
                        cat reports/failed-stage.txt 2>/dev/null || echo "Unknown Stage"
                        echo ""
                        echo "Pipeline failure logs:"

                        for f in reports/logs/*.log; do
                            if [ -f "$f" ]; then
                                echo ""
                                echo "===== $f ====="
                                cat "$f"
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

                    int aiResult = sh(
                        returnStatus: true,
                        script: '''
                            set +x

                            echo "===== GEMINI CREDENTIAL CHECK ====="

                            "$AI_PYTHON" - <<'PY'
import os

key = os.getenv("GEMINI_API_KEY", "")

print("Key present:", bool(key))
print("Key length:", len(key))
print("Key is ASCII:", key.isascii())
print("Leading/trailing whitespace:", key != key.strip())
print("Contains newline:", "\\n" in key or "\\r" in key)

bad = [
    (i, f"U+{ord(ch):04X}")
    for i, ch in enumerate(key)
    if not ch.isascii()
]

print("Non-ASCII character positions:", bad)
PY

                            echo "===== END CREDENTIAL CHECK ====="

                            echo "===== JENKINS PYTHON DIAGNOSTICS ====="

                            whoami
                            locale

                            "$AI_PYTHON" - <<'PY'
import sys
import locale
import os

print("Python version:", sys.version)
print("Python executable:", sys.executable)
print("Filesystem encoding:", sys.getfilesystemencoding())
print("Preferred encoding:", locale.getpreferredencoding(False))
print("Stdout encoding:", sys.stdout.encoding)
print("Stderr encoding:", sys.stderr.encoding)
print("PYTHONUTF8:", os.getenv("PYTHONUTF8"))
print("PYTHONIOENCODING:", os.getenv("PYTHONIOENCODING"))
print("HOME:", os.getenv("HOME"))
print("Gemini API key available:", bool(os.getenv("GEMINI_API_KEY")))
PY

                            echo "===== END DIAGNOSTICS ====="

                            FAILED_STAGE=$(cat reports/failed-stage.txt 2>/dev/null || echo "Unknown Stage")

                            if [ -x "$AI_PYTHON" ] && \
                               [ -f ai_agent/investigate.py ]; then

                                echo "Starting Gemini investigation..."

                                "$AI_PYTHON" ai_agent/investigate.py \
                                    --log reports/combined-failure.log \
                                    --reports reports \
                                    --stage "$FAILED_STAGE" \
                                    --build "$BUILD_NUMBER"

                            else
                                echo "AI agent or Python environment unavailable."
                                exit 1
                            fi
                        '''
                    )

                    if (aiResult != 0) {
                        echo "AI investigation failed. Generating fallback reports."

                        sh '''
                            REPORT_ID="failure-build-${BUILD_NUMBER}"
                            FAILED_STAGE=$(cat reports/failed-stage.txt 2>/dev/null || echo "Unknown Stage")

                            {
                                echo "# CI/CD Pipeline Failure Report"
                                echo ""
                                echo "- Build: ${BUILD_NUMBER}"
                                echo "- Failed stage: ${FAILED_STAGE}"
                                echo "- AI status: UNAVAILABLE"
                                echo "- Deployment status: BLOCKED"
                                echo ""
                                echo "## Failure logs"
                                cat reports/combined-failure.log
                            } > "reports/${REPORT_ID}.md"

                            {
                                echo "<html><body>"
                                echo "<h1>CI/CD Pipeline Failure Report</h1>"
                                echo "<p>Build: ${BUILD_NUMBER}</p>"
                                echo "<p>Failed stage: ${FAILED_STAGE}</p>"
                                echo "<p>AI status: UNAVAILABLE</p>"
                                echo "<p>Deployment status: BLOCKED</p>"
                                echo "<h2>Failure logs</h2><pre>"
                                cat reports/combined-failure.log
                                echo "</pre></body></html>"
                            } > "reports/${REPORT_ID}.html"
                        '''
                    }
                }

                archiveArtifacts(
                    artifacts: 'reports/*.md,reports/*.html',
                    allowEmptyArchive: true,
                    fingerprint: true
                )
            }
        }
    }
}
