
pipeline {
    agent any

    environment {
        IMAGE_NAME = 'sitharthraviprabaharan/kanban-dashboard'
    }

    stages {

        stage('Checkout') {
            steps {
                echo 'Checking out source code from GitHub'
                checkout scm
            }
        }

        stage('Build Docker Image') {
            steps {
                echo 'Building Docker image'

                sh '''
                    docker build \
                        -t ${IMAGE_NAME}:${BUILD_NUMBER} \
                        -t ${IMAGE_NAME}:latest \
                        .
                '''
            }
        }

        stage('Push to Docker Hub') {
            steps {
                echo 'Pushing Docker image to Docker Hub'

                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKERHUB_USER',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x

                        export DOCKER_CONFIG="$(mktemp -d)"
                        trap 'docker logout >/dev/null 2>&1 || true; rm -rf "$DOCKER_CONFIG"' EXIT

                        echo "$DOCKERHUB_TOKEN" | docker login \
                            -u "$DOCKERHUB_USER" \
                            --password-stdin

                        docker push ${IMAGE_NAME}:${BUILD_NUMBER}
                        docker push ${IMAGE_NAME}:latest
                    '''
                }
            }
        }

        stage('Deploy to EC2') {
            steps {
                echo 'Deploying application to EC2'

                sh '''
                    set -eu

                    NEW_IMAGE="${IMAGE_NAME}:${BUILD_NUMBER}"
                    OLD_CONTAINER="kanban-dashboard-rollback-${BUILD_NUMBER}"
                    OLD_RENAMED=false
                    NEW_STARTED=false

                    rollback() {
                        echo "Deployment failed. Attempting rollback..."

                        docker rm -f kanban-dashboard >/dev/null 2>&1 || true

                        if [ "$OLD_RENAMED" = "true" ]; then
                            docker rename "$OLD_CONTAINER" kanban-dashboard
                            docker start kanban-dashboard
                        fi
                    }

                    echo "Pulling image: $NEW_IMAGE"
                    docker pull "$NEW_IMAGE"

                    if ! docker inspect kanban-dashboard >/dev/null 2>&1; then
                        echo "ERROR: Existing application container not found."
                        exit 1
                    fi

                    if docker inspect "$OLD_CONTAINER" >/dev/null 2>&1; then
                        echo "ERROR: Rollback container name already exists."
                        exit 1
                    fi

                    echo "Stopping existing application..."
                    if ! docker stop kanban-dashboard; then
                        exit 1
                    fi

                    if ! docker rename kanban-dashboard "$OLD_CONTAINER"; then
                        docker start kanban-dashboard || true
                        exit 1
                    fi

                    OLD_RENAMED=true

                    echo "Starting new application..."
                    if ! docker run -d \
                        --name kanban-dashboard \
                        --restart unless-stopped \
                        -p 8081:8080 \
                        "$NEW_IMAGE"; then
                        rollback
                        exit 1
                    fi

                    NEW_STARTED=true

                    echo "Waiting for Docker health check..."

                    HEALTHY=false

                    for attempt in $(seq 1 24); do
                        STATUS=$(docker inspect \
                            --format='{{.State.Health.Status}}' \
                            kanban-dashboard 2>/dev/null || echo "missing")

                        echo "Health check $attempt/24: $STATUS"

                        if [ "$STATUS" = "healthy" ]; then
                            HEALTHY=true
                            break
                        fi

                        if [ "$STATUS" = "unhealthy" ] || [ "$STATUS" = "missing" ]; then
                            break
                        fi

                        sleep 5
                    done

                    if [ "$HEALTHY" = "true" ] && \
                       curl --fail --silent --show-error \
                       http://127.0.0.1:8081/ >/dev/null; then

                        echo "New application is healthy."
                        docker rm "$OLD_CONTAINER"
                        echo "Deployment completed successfully!"

                    else
                        echo "ERROR: Application health validation failed."
                        rollback
                        exit 1
                    fi
                '''
            }
        }
    }

    post {
        success {
            echo 'SUCCESS: Docker image built, pushed and deployed!'
        }

        failure {
            echo 'FAILURE: Pipeline execution failed. Check Jenkins console output.'
        }

        always {
            echo 'Jenkins pipeline execution completed.'
        }
    }
}
