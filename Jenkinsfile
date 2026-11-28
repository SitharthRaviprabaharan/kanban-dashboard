
pipeline {
    agent any

    environment {
        IMAGE_NAME = 'sitharthraviprabaharan/kanban-dashboard'
    }

    stages {

        // Stage 1: Checkout source code
        stage('Checkout') {
            steps {
                echo 'Checking out source code from GitHub'
                checkout scm
            }
        }

        // Stage 2: Build Docker image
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

        // Stage 3: Push image to Docker Hub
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

        // Stage 4: Deploy application to EC2 with automatic rollback
        stage('Deploy to EC2') {
            steps {
                echo 'Deploying application to EC2'

                sh '''
                    set -eu

                    NEW_IMAGE="${IMAGE_NAME}:${BUILD_NUMBER}"
                    OLD_CONTAINER="kanban-dashboard-rollback-${BUILD_NUMBER}"

                    OLD_RENAMED=false
                    DEPLOYMENT_COMMITTED=false

                    rollback() {
                        EXIT_CODE=$?
                        trap - EXIT

                        if [ "$EXIT_CODE" -ne 0 ] && \
                           [ "$DEPLOYMENT_COMMITTED" != "true" ]; then

                            echo "Deployment failed. Attempting rollback..."

                            if [ "$OLD_RENAMED" = "true" ]; then

                                # Remove failed or partially created replacement
                                if docker inspect kanban-dashboard \
                                    >/dev/null 2>&1; then

                                    echo "Removing failed deployment..."

                                    docker rm -f kanban-dashboard \
                                        >/dev/null 2>&1 || true
                                fi

                                # Restore previous application
                                if docker inspect "$OLD_CONTAINER" \
                                    >/dev/null 2>&1; then

                                    echo "Restoring previous application..."

                                    docker rename "$OLD_CONTAINER" kanban-dashboard

                                    docker start kanban-dashboard

                                    echo "Previous application restored."

                                else
                                    echo "ERROR: Previous container not found!"
                                fi

                            else

                                # Restart original container if it was stopped
                                if docker inspect kanban-dashboard \
                                    >/dev/null 2>&1; then

                                    ORIGINAL_STATUS=$(docker inspect \
                                        --format='{{.State.Running}}' \
                                        kanban-dashboard)

                                    if [ "$ORIGINAL_STATUS" = "false" ]; then

                                        echo "Restarting original application..."

                                        docker start kanban-dashboard
                                    fi
                                fi
                            fi
                        fi

                        exit "$EXIT_CODE"
                    }

                    # Register automatic rollback on unsuccessful exit
                    trap rollback EXIT

                    echo "Pulling image: $NEW_IMAGE"

                    docker pull "$NEW_IMAGE"

                    # Verify existing application
                    if ! docker inspect kanban-dashboard \
                        >/dev/null 2>&1; then

                        echo "ERROR: Existing application container not found."
                        exit 1
                    fi

                    # Prevent rollback container name conflicts
                    if docker inspect "$OLD_CONTAINER" \
                        >/dev/null 2>&1; then

                        echo "ERROR: Rollback container name already exists."
                        exit 1
                    fi

                    # Stop existing application
                    echo "Stopping existing application..."

                    docker stop kanban-dashboard

                    # Preserve previous container
                    echo "Renaming existing container..."

                    docker rename kanban-dashboard "$OLD_CONTAINER"

                    OLD_RENAMED=true

                    # Start new application
                    echo "Starting new application..."

                    docker run -d \
                        --name kanban-dashboard \
                        --restart unless-stopped \
                        --memory=256m \
                        --cpus=0.5 \
                        -p 8081:8080 \
                        "$NEW_IMAGE"

                    # Wait for Docker health check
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

                        if [ "$STATUS" = "unhealthy" ] || \
                           [ "$STATUS" = "missing" ]; then
                            break
                        fi

                        sleep 5
                    done

                    # Validate Docker health
                    if [ "$HEALTHY" != "true" ]; then

                        echo "ERROR: Docker health check failed."

                        exit 1
                    fi

                    # Validate HTTP response
                    if ! curl --fail --silent --show-error \
                        http://127.0.0.1:8081/ >/dev/null; then

                        echo "ERROR: HTTP validation failed."

                        exit 1
                    fi

                    echo "New application is healthy."

                    # Mark deployment successful after validation
                    DEPLOYMENT_COMMITTED=true

                    # Remove previous container
                    echo "Removing previous container..."

                    docker rm "$OLD_CONTAINER" || \
                        echo "WARNING: Previous container cleanup failed."

                    echo "Deployment completed successfully!"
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
