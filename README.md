# Kanban Dashboard — CI/CD Deployment Using Jenkins, Docker and AWS EC2

## 1. Project Overview

This project demonstrates an automated Continuous Integration and Continuous Deployment (CI/CD) pipeline for deploying a React-based Kanban Dashboard application using Docker, Jenkins and AWS EC2.

The objective is to automate the application deployment process so that every code push to the GitHub repository triggers Jenkins, builds a Docker image, publishes it to Docker Hub and deploys the latest application version to an AWS EC2 instance.

The pipeline also implements Docker health checks, deployment validation, automatic rollback on deployment failure, container resource limits and vulnerability scanning.

### Project Objectives

- Containerize the React application using a multi-stage Docker buil.

- Automate Docker image creation using Jenkins.

- Publish versioned Docker images to Docker Hub.

- Deploy the application on AWS EC2.

- Trigger CI/CD automatically through GitHub webhooks.

- Implement Docker health checks and HTTP validation.

- Implement automatic rollback when deployment validation fails.

- Apply Docker security practices and resource limits.

- Scan Docker images for known vulnerabilities.

## 2. Architecture

### CI/CD Architecture

```text

             Developer

                 |

                 | Git Push

                 v

          GitHub Repository

                 |

                 | Webhook

                 v

          Jenkins Pipeline

                 |

          +------+------+

          |             |

          v             v

      Checkout      Docker Build

                        |

                        v

                  Docker Image

                        |

                        v

                   Docker Hub

                        |

                        | Pull Image

                        v

                  AWS EC2 Instance

                        |

                        v

                 Docker Container

                        |

                        v

                 Nginx Web Server

                        |

                        v

                 Kanban Dashboard

                        |

                        v

                Health Validation

                        |

                 +------+------+

                 |             |

               Pass          Fail

                 |             |

                 v             v

             Deployment     Rollback

              Success       Previous

                           Application

```

### Deployment Workflow

1. Developer pushes changes to GitHub.

2. GitHub sends a webhook notification.

3. Jenkins automatically starts the pipeline.

4. Jenkins checks out the latest source code.

5. Docker builds the application image.

6. The image receives a build-number tag and the `latest` tag.

7. Jenkins authenticates with Docker Hub using stored credentials.

8. Jenkins pushes the images to Docker Hub.

9. Jenkins connects to the deployment environment on EC2.

10. The new image is pulled from Docker Hub.

11. The existing application container is stopped and preserved temporarily.

12. The new container is started with resource limits.

13. Docker health checks and HTTP validation are performed.

14. On success, the previous container is removed.

15. On failure, the previous application container is restored.

## 3. Technology Stack

| Component | Technology |

|---|---|

| Frontend | React |

| Programming Language | TypeScript |

| Build Tool | Vite |

| Web Server | Nginx |

| Containerization | Docker |

| Container Registry | Docker Hub |

| CI/CD | Jenkins |

| Cloud Platform | AWS |

| Compute | Amazon EC2 |

| Operating System | Ubuntu Server 24.04 LTS |

| Source Control | Git and GitHub |

| Vulnerability Scanner | Trivy |

| Deployment Trigger | GitHub Webhook |

## 4. Repository Structure

```text
kanban-dashboard/
├── public/
├── src/
├── evidence/
│   ├── 01-local-application-1.png
│   ├── 01-local-application-2.png
│   ├── 01-local-application-3.png
│   ├── 02-dockerfile.png
│   ├── 03-local-docker-app-1.png
│   ├── 03-local-docker-app-2.png
│   ├── 03-local-docker-container.png
│   ├── 03-local-docker-container-logs.png
│   ├── 04-dockerhub-tags-1.png
│   ├── 04-dockerhub-tags-2.png
│   ├── 04-dockerhub-tags-3.png
│   ├── 05-ec2-instance-1.png
│   ├── 05-ec2-instance-2.png
│   ├── 06-security-group-1.png
│   ├── 06-security-group-2.png
│   ├── 07-jenkins-dashboard.png
│   ├── 08-jenkins-build-9-success.png
│   ├── 08-jenkins-build-9-console-1.png
│   ├── 08-jenkins-build-9-console-2.png
│   ├── 09-jenkins-rollback.png
│   ├── 09-jenkins-rollback-2.png
│   ├── 10-github-webhook-1.png
│   ├── 10-github-webhook-2.png
│   ├── 10-github-webhoo3.png
│   ├── 11-container-health.png
│   ├── 12-container-logs.png
│   ├── 13a-non-root-user.png
│   ├── 13b-container-resource-limits.png
│   └── 14-trivy-vulnerability-scan.png
├── Dockerfile
├── Jenkinsfile
├── nginx.conf
├── .dockerignore
├── .gitignore
├── package.json
├── package-lock.json
└── README.md
```

The evidence filenames above match the screenshots collected for this project. The final live application screenshot is listed in Section 18 and should be added to this folder as `15-ec2-live-application.png`.

## 5. Application Setup

### Prerequisites

Install the following tools:

- Node.js 22 or compatible version

- npm

- Git

- Docker

### Clone the Repository

```bash

git clone https://github.com/SitharthRaviprabaharan/kanban-dashboard.git

cd kanban-dashboard

```

### Install Dependencies

```bash

npm ci

```

### Run the Application Locally

```bash

npm run dev

```

Open:

```text

http://localhost:5173

```

### Build the Application

```bash

npm run build

```

The production build is generated in the `dist/` directory.

### Run the Production Preview

```bash

npm run preview

```

The Vite preview server normally runs on port `4173`.

## 6. Docker Implementation

### Multi-Stage Docker Build

The application uses a multi-stage Dockerfile to separate the frontend build environment from the production runtime environment.

****Stage 1 — Builder****

- Uses `node:22-alpine`.

- Installs dependencies using `npm ci`.

- Copies the application source code.

- Generates production assets using `npm run build`.

****Stage 2 — Runtime****

- Uses `nginx:alpine`.

- Copies the custom Nginx configuration.

- Copies only the production `dist` directory from the builder stage.

- Upgrades available Alpine packages.

- Runs Nginx as a non-root user.

- Exposes port `8080`.

- Implements a Docker HEALTHCHECK.

### Dockerfile

```dockerfile

\# Stage 1: Build the React application

FROM node:22-alpine AS builder

WORKDIR /app

COPY package*.json ./

RUN npm ci

COPY . .

RUN npm run build

\# Stage 2: Serve the production build

FROM nginx:alpine AS runtime

COPY nginx.conf /etc/nginx/nginx.conf

COPY --from=builder /app/dist /usr/share/nginx/html

\# Upgrade Alpine packages to their latest available patched versions

RUN apk update && apk upgrade --no-cache

\# Run Nginx as a non-root user

USER nginx

\# Document the application port

EXPOSE 8080

\# Check whether Nginx is responding

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \\

    CMD wget -q --spider http://127.0.0.1:8080/ || exit 1

```

### Build the Docker Image

```bash

docker build -t kanban-dashboard:v1 .

```

### Run the Container Locally

```bash

docker run -d \\

  --name kanban-dashboard \\

  -p 8081:8080 \\

  kanban-dashboard:v1

```

Open:

```text

http://localhost:8081

```

### Verify the Container

```bash

docker ps

```

```bash

docker logs kanban-dashboard

```

```bash

docker inspect kanban-dashboard

```

## 7. Docker Security Configuration

The project implements several Docker security practices.

| Security practice | Implementation |

|---|---|

| Multi-stage build | Separate builder and runtime images |

| Minimal runtime image | Nginx Alpine |

| Non-root execution | `USER nginx` |

| Health monitoring | Docker HEALTHCHECK |

| Build context protection | `.dockerignore` |

| Secret handling | Jenkins Credentials |

| Package updates | Alpine package upgrade |

| Resource restrictions | CPU and memory limits |

### Docker Ignore Configuration

The `.dockerignore` file prevents unnecessary files from being included in the Docker build context.

```text

node_modules

dist

.git

.env

.env.*

*.log

.DS_Store

evidence

```

### Non-Root Execution

The application container runs using the Nginx user instead of root.

Verification:

```bash

docker exec kanban-dashboard id

```

Expected output:

```text

uid=101(nginx) gid=101(nginx) groups=101(nginx)

```

## 8. Docker Hub Integration

Docker Hub is used as the container image registry.

### Repository

https://hub.docker.com/r/sitharthraviprabaharan/kanban-dashboard

### Image Tagging Strategy

Jenkins generates versioned images using the Jenkins build number.

Example:

```text

sitharthraviprabaharan/kanban-dashboard:9

sitharthraviprabaharan/kanban-dashboard:latest

```

The build-number tag provides version tracking, while `latest` identifies the most recently published image.

### Push and Pull

Images are pushed to Docker Hub by Jenkins.

Example manual pull:

```bash

docker pull sitharthraviprabaharan/kanban-dashboard:9

```

## 9. AWS EC2 Infrastructure

The deployment environment uses an AWS EC2 instance in the Mumbai region. Jenkins, Docker and the deployed application run on this same EC2 host; the pipeline performs deployment commands locally on the instance.

### EC2 Configuration

| Configuration | Value |

|---|---|

| Instance Name | project-02-jenkins-server |

| Instance Type | t3.small |

| Operating System | Ubuntu Server 24.04 LTS |

| Architecture | x86_64 |

| Region | ap-south-1 |

| Root Storage | 20 GiB gp3 |

| Container Runtime | Docker |

| CI/CD Server | Jenkins |

The EC2 instance hosts Jenkins, Docker and the deployed Kanban application.

### Security Group Configuration

The inbound security group rules are restricted to the required ports.

| Port | Purpose |

|---|---|

| 22 | SSH access |

| 8080 | Jenkins access |

| 8081 | Application access |

Access is restricted to the administrator's public IP address using `/32` source rules.

Jenkins is accessed through an SSH tunnel rather than exposing its port publicly.

### Application URL

Current EC2 public IPv4 address at the time of documentation:

```text
65.2.4.67
```

Application URL:

```text
http://65.2.4.67:8081
```

The public IPv4 address is dynamically assigned and may change after an EC2 stop/start operation. Verify the current address in the EC2 console before using or sharing the URL. An Elastic IP can be associated with the instance if a persistent public address is required.


### Jenkins SSH Tunnel

```bash

ssh -i ~/Downloads/sitharth-devops-key.pem \\

  -N -L 9090:localhost:8080 \\

  ubuntu@\<EC2_PUBLIC_IP>

```

Open Jenkins locally:

```text

http://localhost:9090

```

Replace `\<EC2_PUBLIC_IP>` with the instance's current public IPv4 address.

## 10. Jenkins Configuration

Jenkins is used to automate the CI/CD workflow.

### Jenkins Environment

- Jenkins LTS

- Git plugin

- Credentials Binding plugin

- Docker Pipeline plugin

- Webhook Relay plugin

### Jenkins Pipeline Job

Job name:

```text

kanban-dashboard-cicd

```

Pipeline configuration:

- Pipeline definition: Pipeline script from SCM

- SCM: Git

- Repository: Personal GitHub repository

- Branch: `*/main`

- Script path: `Jenkinsfile`

### Jenkins Credentials

Docker Hub credentials are stored securely in Jenkins Credentials.

Credential ID:

```text

dockerhub-credentials

```

The pipeline uses username/password binding to retrieve the Docker Hub username and access token.

Credentials are not hardcoded in the Jenkinsfile.

## 11. Jenkins Pipeline Implementation

The CI portion checks out the source, builds the Docker image and publishes versioned images to Docker Hub. The CD portion pulls the selected image on the EC2 host, deploys it, and validates application health. The Jenkins pipeline automates the following stages.

### Stage 1 — Checkout

Retrieves the source code from GitHub.

```groovy

stage('Checkout') {

    steps {

        checkout scm

    }

}

```

### Stage 2 — Build Docker Image

Builds the Docker image using the Jenkins build number.

```bash

docker build \\

  -t ${IMAGE_NAME}:${BUILD_NUMBER} \\

  -t ${IMAGE_NAME}:latest \\

  .

```

### Stage 3 — Push to Docker Hub

Authenticates with Docker Hub and pushes both image tags.

The pipeline uses Jenkins Credentials and a temporary Docker configuration directory to avoid retaining registry authentication configuration after the push stage.

### Stage 4 — Deploy to EC2

The deployment stage:

1. Pulls the new Docker image.

2. Checks for the existing application container.

3. Stops and renames the previous container.

4. Starts the new application container.

5. Applies CPU and memory limits.

6. Waits for the Docker health check.

7. Performs HTTP validation.

8. Removes the previous container after successful validation.

### Post Actions

The pipeline reports success or failure and completes the execution.

Jenkins build history includes successful deployments and an intentional failure used to test rollback.

## 12. GitHub Webhook Integration

GitHub webhooks are configured to automatically trigger Jenkins when changes are pushed to the repository.

### Workflow

```text

Developer Push

      |

      v

GitHub Repository

      |

      v

Push Webhook

      |

      v

Webhook Relay

      |

      v

Jenkins Pipeline

      |

      v

Automated Build and Deployment

```

The GitHub webhook is configured for push events.

The Jenkins job is configured to respond to GitHub hook triggers.

This removes the need to manually start a Jenkins build after every code change.

## 13. Deployment Validation and Health Checks

The deployment is considered successful only when the new container passes its health and HTTP validation checks.

### Docker Health Check

The Dockerfile defines a health check that verifies the Nginx web server responds successfully.

### Jenkins Deployment Validation

The pipeline checks the container health status:

```bash

docker inspect \\

  --format='{{.State.Health.Status}}' \\

  kanban-dashboard

```

It also validates the application through HTTP:

```bash

curl --fail --silent --show-error \\

  http://127.0.0.1:8081/

```

### Manual Verification

```bash

docker ps --filter name=kanban-dashboard

```

```bash

docker inspect \\

  --format='Image: {{.Config.Image}} | Running: {{.State.Running}} | Health: {{.State.Health.Status}}' \\

  kanban-dashboard

```

The successful Build #9 deployment completed with:

- Docker container running.

- Docker health status: `healthy`.

- HTTP validation successful.

- Previous container removed after validation.

## 14. Automatic Rollback Mechanism

The pipeline implements a rollback mechanism to restore the previous application when a deployment fails.

### Rollback Workflow

1. The existing container is stopped.

2. The existing container is renamed to a temporary rollback name.

3. The new container is started.

4. Docker health checks are performed.

5. HTTP validation is performed.

6. If validation succeeds, the old container is removed.

7. If validation fails, the failed replacement is removed.

8. The previous container is renamed back and restarted.

### Rollback Testing

An intentional deployment failure was introduced during Build #6 by changing the HTTP validation endpoint to an invalid port.

Expected result:

- Docker health check passed.

- HTTP validation failed.

- Jenkins marked the deployment as failed.

- Automatic rollback was triggered.

- The previous application container was restored.

Build #6 therefore demonstrates a failed deployment with successful recovery.

Build #7 subsequently verified successful deployment after restoring the correct validation endpoint.

****Deployment strategy limitation:**** This implementation uses stop-and-replace deployment with rollback. It does not implement zero-downtime blue-green deployment. The previous container is stopped before the replacement is started.

## 15. Docker Resource Limits

The deployment pipeline applies resource limits to the application container.

```bash

docker run -d \\

  --name kanban-dashboard \\

  --restart unless-stopped \\

  --memory=256m \\

  --cpus=0.5 \\

  -p 8081:8080 \\

  "$NEW_IMAGE"

```

### Resource Configuration

| Resource | Limit |

|---|---|

| Memory | 256 MiB |

| CPU | 0.5 CPU |

These limits help prevent the application container from consuming unlimited host resources.

### Verification

```bash

docker inspect \\

  --format='Memory: {{.HostConfig.Memory}} bytes | NanoCPUs: {{.HostConfig.NanoCpus}}' \\

  kanban-dashboard

```

Expected values:

```text

Memory: 268435456 bytes

NanoCPUs: 500000000

```

## 16. Logging and Monitoring

Docker and Jenkins provide the primary operational visibility for this project.

### Container Status

```bash

docker ps

```

### Container Logs

```bash

docker logs --tail 50 kanban-dashboard

```

### Container Health

```bash

docker inspect kanban-dashboard

```

### Jenkins Build History

The Jenkins dashboard provides visibility into:

- Successful pipeline executions.

- Failed pipeline executions.

- Build duration.

- Build console output.

- Deployment and rollback messages.

## 17. Docker Image Vulnerability Scanning

Trivy is used to scan the Docker image for known vulnerabilities.

### Scanner Version

Trivy 0.76.2

### Vulnerability Scan

```bash

trivy image \\

  --scanners vuln \\

  --severity HIGH,CRITICAL \\

  sitharthraviprabaharan/kanban-dashboard:9

```

### Results

The Build #9 image scan reported:

- HIGH vulnerabilities: 0

- CRITICAL vulnerabilities: 0

An earlier scan identified HIGH-severity vulnerabilities in an Alpine package dependency. The Dockerfile was updated to upgrade available Alpine packages during the image build.

The subsequent image scan reported zero HIGH and CRITICAL vulnerabilities.

### Secret Scanning Limitation

Trivy's secret scanner returned `-` for the image scan summary in this environment. This result is inconclusive and must not be interpreted as proof that the image contains no secrets.

The project uses Jenkins Credentials for Docker Hub authentication and excludes environment files from the Docker build context using `.dockerignore`.

## 18. Project Evidence

The `evidence/` directory contains screenshots demonstrating the implementation, configuration and validation of the CI/CD pipeline.

### Application and Docker

| Screenshot | Description |
|---|---|
| [Local Application 1](evidence/01-local-application-1.png) | Kanban application running locally |
| [Local Application 2](evidence/01-local-application-2.png) | Additional local application view |
| [Local Application 3](evidence/01-local-application-3.png) | Additional local application view |
| [Dockerfile](evidence/02-dockerfile.png) | Multi-stage Docker build and security configuration |
| [Local Docker Application 1](evidence/03-local-docker-app-1.png) | Application running inside Docker |
| [Local Docker Application 2](evidence/03-local-docker-app-2.png) | Additional Docker application view |
| [Local Docker Container](evidence/03-local-docker-container.png) | Docker container execution |
| [Local Docker Container Logs](evidence/03-local-docker-container-logs.png) | Local container logs |

### Docker Hub and AWS

| Screenshot | Description |
|---|---|
| [Docker Hub Tags 1](evidence/04-dockerhub-tags-1.png) | Published Docker image tags |
| [Docker Hub Tags 2](evidence/04-dockerhub-tags-2.png) | Additional Docker Hub repository view |
| [Docker Hub Tags 3](evidence/04-dockerhub-tags-3.png) | Additional Docker Hub repository view |
| [EC2 Instance 1](evidence/05-ec2-instance-1.png) | AWS EC2 deployment instance |
| [EC2 Instance 2](evidence/05-ec2-instance-2.png) | Additional EC2 configuration |
| [Security Group 1](evidence/06-security-group-1.png) | EC2 inbound security rules |
| [Security Group 2](evidence/06-security-group-2.png) | Additional security group view |

### Jenkins CI/CD Pipeline

| Screenshot | Description |
|---|---|
| [Jenkins Dashboard](evidence/07-jenkins-dashboard.png) | Pipeline build history |
| [Build 9 Success](evidence/08-jenkins-build-9-success.png) | Successful pipeline execution |
| [Build 9 Console 1](evidence/08-jenkins-build-9-console-1.png) | Pipeline execution details |
| [Build 9 Console 2](evidence/08-jenkins-build-9-console-2.png) | Deployment and validation details |
| [Rollback Test 1](evidence/09-jenkins-rollback.png) | Intentional deployment failure and rollback |
| [Rollback Test 2](evidence/09-jenkins-rollback-2.png) | Additional rollback output |

### GitHub Webhook

| Screenshot | Description |
|---|---|
| [Webhook Delivery 1](evidence/10-github-webhook-1.png) | GitHub webhook delivery history |
| [Webhook Delivery 2](evidence/10-github-webhook-2.png) | Webhook event details |
| [Webhook Delivery 3](evidence/10-github-webhoo3.png) | Additional webhook evidence |

### Deployment Validation and Security

| Screenshot | Description |
|---|---|
| [Container Health](evidence/11-container-health.png) | Docker running and health status |
| [Container Logs](evidence/12-container-logs.png) | Deployed Nginx container logs |
| [Non-Root Execution](evidence/13a-non-root-user.png) | Nginx user verification |
| [Resource Limits](evidence/13b-container-resource-limits.png) | Docker CPU and memory limits |
| [Trivy Scan](evidence/14-trivy-vulnerability-scan.png) | Docker image vulnerability scan |

### Live Application Access

| Screenshot | Description |
|---|---|
| [EC2 Live Application - 1](evidence/15-ec2-live-application-1.png) | Application opened through the EC2 public IP |
| [EC2 Live Application - 2](evidence/15-ec2-live-application-2.png) | EC2 container status and HTTP validation output |

## 19. Troubleshooting

### Docker container is not running

Check:

```bash

docker ps -a

```

Inspect logs:

```bash

docker logs kanban-dashboard

```

### Docker container is unhealthy

Inspect health status:

```bash

docker inspect kanban-dashboard

```

Check the application logs and verify that Nginx is listening on port `8080` inside the container.

### Application is not accessible

Verify:

- EC2 instance is running.

- Docker container is running.

- Application port mapping is correct.

- Security group allows inbound TCP port `8081` from the intended client IP.

### Jenkins is not accessible

Verify:

- EC2 instance is running.

- SSH connectivity works.

- The SSH tunnel is active.

- Jenkins is listening on port `8080` on EC2.

### GitHub push does not trigger Jenkins

Check:

- GitHub webhook delivery history.

- Webhook Relay configuration.

- Jenkins GitHub hook trigger configuration.

- Jenkins job SCM configuration.

### Deployment fails

Inspect the Jenkins console output and Docker container logs.

If deployment validation fails, the pipeline attempts to restore the previous application container.

## 20. Project Outcome

This project demonstrates an end-to-end automated CI/CD workflow using GitHub, Jenkins, Docker, Docker Hub and AWS EC2.

The implementation includes:

- Automated GitHub webhook triggers.

- Jenkins-based CI/CD pipeline.

- Multi-stage Docker image builds.

- Versioned Docker image publishing.

- AWS EC2 application deployment.

- Non-root container execution.

- Docker health checks.

- HTTP deployment validation.

- Automatic rollback on deployment failure.

- CPU and memory restrictions.

- Docker image vulnerability scanning.

- Build and deployment logging.

The successful Build #9 confirms that the pipeline can build, publish and deploy the application automatically.

The intentional Build #6 failure demonstrates that the rollback mechanism can restore the previous application after deployment validation fails.

## 21. Project Links

****GitHub Repository****

https://github.com/SitharthRaviprabaharan/kanban-dashboard

****Docker Hub Repository****

https://hub.docker.com/r/sitharthraviprabaharan/kanban-dashboard

**---**

**Project-02 — Deploy Your Code on a Docker Container Using Jenkins on AWS**

**Technologies: React, TypeScript, Docker, Jenkins, Docker Hub, AWS EC2 and Trivy.**
