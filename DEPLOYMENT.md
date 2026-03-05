# Deployment Guide

Dieser Guide beschreibt den Weg vom PoC zur Production (AWS, Docker, Monitoring).

---

## Phase 1: Local Development (make up)

**Ziel:** Workflow testen, Customization, Demo.

```bash
make setup
# → .env aus .env.example
make up
# → Docker: n8n auf :5678
curl http://localhost:5678/webhook/invoice-processing \
  -F "file=@demo-rechnungen/rechnung-it-dienstleistung.pdf"
```

**Dauer:** 5 Minuten

---

## Phase 2: Staging (AWS EC2 / Docker)

**Ziel:** Realistische Last, Authentifizierung, Monitoring.

### 2.1 AWS EC2 Instanz

```bash
# EC2 Instance (t3.medium)
aws ec2 run-instances \
  --image-id ami-0c55b159cbfafe1f0 \
  --instance-type t3.medium \
  --security-groups default \
  --region eu-central-1

# SSH Key
ssh -i ~/.ssh/your-key.pem ec2-user@your-instance-ip

# Docker installieren
sudo yum update -y
sudo yum install docker -y
sudo systemctl start docker
sudo usermod -aG docker ec2-user
```

### 2.2 Repository klonen & deployen

```bash
git clone https://github.com/vibtellect/pdf-invoice-automation.git
cd pdf-invoice-automation

# .env mit echten AWS Credentials
cat > .env << EOF
AWS_ACCESS_KEY_ID=AKIA...
AWS_SECRET_ACCESS_KEY=...
AWS_REGION=eu-central-1
EOF

# Container starten
docker compose up -d

# Health Check
curl http://localhost:5678/health
```

### 2.3 Reverse Proxy (Nginx)

```nginx
server {
    listen 80;
    server_name invoice-api.staging.example.com;

    client_max_body_size 50M;

    location / {
        proxy_pass http://localhost:5678;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

```bash
sudo systemctl restart nginx
```

### 2.4 SSL/TLS (Let's Encrypt)

```bash
sudo apt-get install certbot python3-certbot-nginx

certbot certonly --nginx -d invoice-api.staging.example.com

# Auto-renewal
sudo systemctl enable certbot.timer
sudo systemctl start certbot.timer
```

---

## Phase 3: Production (Kubernetes / ECS)

**Ziel:** Skalierung, Hochverfügbarkeit, Enterprise-Monitoring.

### 3.1 Option A: AWS ECS

```bash
# ECR Repository erstellen
aws ecr create-repository \
  --repository-name pdf-invoice-automation \
  --region eu-central-1

# Docker Image bauen
docker build -f Dockerfile -t pdf-invoice-automation:1.0.0 .

# Tag für ECR
docker tag pdf-invoice-automation:1.0.0 \
  123456789.dkr.ecr.eu-central-1.amazonaws.com/pdf-invoice-automation:1.0.0

# Push
aws ecr get-login-password --region eu-central-1 | \
  docker login --username AWS --password-stdin \
  123456789.dkr.ecr.eu-central-1.amazonaws.com

docker push 123456789.dkr.ecr.eu-central-1.amazonaws.com/pdf-invoice-automation:1.0.0
```

**ECS Task Definition (ecs-task-definition.json):**

```json
{
  "family": "pdf-invoice-automation",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "512",
  "memory": "1024",
  "containerDefinitions": [
    {
      "name": "n8n",
      "image": "n8nio/n8n:1.76.1",
      "portMappings": [
        {
          "containerPort": 5678,
          "hostPort": 5678,
          "protocol": "tcp"
        }
      ],
      "environment": [
        {
          "name": "N8N_HOST",
          "value": "invoice-api.example.com"
        },
        {
          "name": "N8N_PROTOCOL",
          "value": "https"
        },
        {
          "name": "N8N_PORT",
          "value": "5678"
        },
        {
          "name": "AWS_REGION",
          "value": "eu-central-1"
        }
      ],
      "secrets": [
        {
          "name": "AWS_ACCESS_KEY_ID",
          "valueFrom": "arn:aws:secretsmanager:eu-central-1:123456789:secret:n8n/aws-key-id"
        },
        {
          "name": "AWS_SECRET_ACCESS_KEY",
          "valueFrom": "arn:aws:secretsmanager:eu-central-1:123456789:secret:n8n/aws-secret-key"
        }
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/pdf-invoice-automation",
          "awslogs-region": "eu-central-1",
          "awslogs-stream-prefix": "ecs"
        }
      }
    }
  ]
}
```

**ECS Service:**

```bash
aws ecs create-service \
  --cluster pdf-invoice-prod \
  --service-name pdf-invoice-automation \
  --task-definition pdf-invoice-automation \
  --desired-count 2 \
  --launch-type FARGATE \
  --network-configuration "awsvpcConfiguration={subnets=[subnet-12345],securityGroups=[sg-12345],assignPublicIp=ENABLED}" \
  --load-balancers "targetGroupArn=arn:aws:elasticloadbalancing:eu-central-1:123456789:targetgroup/pdf-invoice-tg/abc123,containerName=n8n,containerPort=5678" \
  --region eu-central-1
```

### 3.2 Option B: Kubernetes (EKS)

**Helm Chart (values.yaml):**

```yaml
replicaCount: 2

image:
  repository: n8nio/n8n
  tag: "1.76.1"

service:
  type: LoadBalancer
  port: 5678

ingress:
  enabled: true
  className: nginx
  hosts:
    - host: invoice-api.example.com
      paths:
        - path: /
          pathType: Prefix

resources:
  limits:
    cpu: 500m
    memory: 512Mi
  requests:
    cpu: 250m
    memory: 256Mi

env:
  - name: AWS_REGION
    value: eu-central-1
  - name: N8N_PROTOCOL
    value: https

secrets:
  AWS_ACCESS_KEY_ID: "your-secret"
  AWS_SECRET_ACCESS_KEY: "your-secret"
```

**Deploy:**

```bash
helm repo add n8n https://charts.n8n.io
helm install pdf-invoice-automation n8n/n8n -f values.yaml \
  --namespace pdf-invoice --create-namespace
```

---

## Phase 4: Monitoring & Observability

### 4.1 CloudWatch Logs

```bash
# Log Group erstellen
aws logs create-log-group \
  --log-group-name /aws/pdf-invoice-automation \
  --region eu-central-1

# Retention setzen (30 Tage)
aws logs put-retention-policy \
  --log-group-name /aws/pdf-invoice-automation \
  --retention-in-days 30
```

### 4.2 CloudWatch Alarms

```bash
# Fehler-Rate Alarm
aws cloudwatch put-metric-alarm \
  --alarm-name pdf-invoice-error-rate \
  --alarm-description "Alert wenn Fehlerquote > 5%" \
  --metric-name ErrorCount \
  --namespace AWS/Lambda \
  --statistic Sum \
  --period 300 \
  --threshold 50 \
  --comparison-operator GreaterThanThreshold \
  --alarm-actions arn:aws:sns:eu-central-1:123456789:alerts
```

### 4.3 X-Ray Tracing

```bash
# X-Ray Daemon starten (Docker)
docker run -d --name xray -p 2000:2000/udp \
  amazon/aws-xray-daemon:latest

# In docker-compose.yml:
# services:
#   xray:
#     image: amazon/aws-xray-daemon
#     ports:
#       - "2000:2000/udp"
```

### 4.4 Datadog Integration

```bash
# Datadog Agent in Container
docker run -d \
  -e DD_AGENT_HOST=localhost \
  -e DD_TRACE_ENABLED=true \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -p 8126:8126 \
  datadog/agent:latest
```

---

## Phase 5: Database (PostgreSQL)

Für Production: In-Memory Speicherung durch Datenbank ersetzen.

### docker-compose-prod.yml

```yaml
version: '3.9'

services:
  postgres:
    image: postgres:16-alpine
    environment:
      POSTGRES_USER: n8n
      POSTGRES_PASSWORD: ${DB_PASSWORD}
      POSTGRES_DB: n8n
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U n8n"]
      interval: 10s
      timeout: 5s
      retries: 5

  n8n:
    image: n8nio/n8n:1.76.1
    restart: unless-stopped
    depends_on:
      postgres:
        condition: service_healthy
    environment:
      - DB_TYPE=postgresdb
      - DB_POSTGRESDB_HOST=postgres
      - DB_POSTGRESDB_USER=n8n
      - DB_POSTGRESDB_PASSWORD=${DB_PASSWORD}
      - DB_POSTGRESDB_DATABASE=n8n
      # ... weitere env vars
    ports:
      - "5678:5678"

volumes:
  postgres_data:
```

---

## Phase 6: Backup & Disaster Recovery

### 6.1 S3 Backups

```bash
# Daily Backup (CloudWatch Events + Lambda)
aws lambda create-function \
  --function-name pdf-invoice-backup \
  --runtime python3.11 \
  --handler index.handler \
  --zip-file fileb://backup-lambda.zip
```

### 6.2 Workflow Snapshots

```bash
# Backup der n8n Workflows
docker exec n8n n8n export:workflow > workflows-backup-$(date +%Y-%m-%d).json

# Oder: AWS Backup Service
aws backup create-backup-vault --backup-vault-name pdf-invoice-backups
```

---

## Phase 7: Security Hardening

### 7.1 WAF (Web Application Firewall)

```bash
aws wafv2 create-web-acl \
  --name pdf-invoice-waf \
  --scope REGIONAL \
  --default-action Allow={} \
  --rules \
  '[
    {
      "Name": "RateLimitRule",
      "Priority": 1,
      "Statement": {
        "RateBasedStatement": {"Limit": 2000, "AggregateKeyType": "IP"}
      },
      "Action": {"Block": {}},
      "VisibilityConfig": {"SampledRequestsEnabled": true, "CloudWatchMetricsEnabled": true, "MetricName": "RateLimitRule"}
    }
  ]' \
  --visibility-config SampledRequestsEnabled=true,CloudWatchMetricsEnabled=true,MetricName=pdf-invoice-waf
```

### 7.2 API Gateway (Authentication)

```bash
# API Key Authentifizierung
aws apigateway create-api-key \
  --name pdf-invoice-api-key \
  --enabled

# Usage Plan
aws apigateway create-usage-plan \
  --name pdf-invoice-plan \
  --throttle RateLimit=1000,BurstLimit=2000
```

### 7.3 VPC Isolation

```bash
# Private Subnets
aws ec2 create-subnet \
  --vpc-id vpc-12345 \
  --cidr-block 10.0.1.0/24 \
  --region eu-central-1

# Security Group
aws ec2 create-security-group \
  --group-name pdf-invoice-sg \
  --description "n8n PDF Invoice Processing" \
  --vpc-id vpc-12345
```

---

## Skalierungsrichtlinien

| Metrik | Threshold | Action |
|---|---|---|
| CPU | > 70% | Scale out (+1 Instanz) |
| Memory | > 80% | Scale out |
| Error Rate | > 5% | Alert + Rollback |
| Response Time | > 5s | Investigate + Scale |
| Pending Invoices | > 1000 | Add worker |

---

## Rollback-Plan

```bash
# Letzter funktionsfähiger Release Tag
git tag -l | sort -V | tail -1  # z.B. v1.0.0

# Rollback
git checkout v1.0.0
docker build -t pdf-invoice-automation:v1.0.0 .
docker compose down && docker compose up -d

# Health Check
curl http://localhost:5678/health
```

---

## Checkliste für Production

- [ ] AWS Account + IAM Credentials
- [ ] Bedrock Claude 3.5 Sonnet aktiviert (eu-central-1)
- [ ] RDS PostgreSQL für n8n Persistierung
- [ ] S3 Buckets mit Encryption + Versioning
- [ ] CloudWatch Logs + Alarms
- [ ] SSL/TLS Certificates (Let's Encrypt oder ACM)
- [ ] VPC + Security Groups
- [ ] Backup Strategy (täglich)
- [ ] Monitoring Dashboard (CloudWatch / Datadog)
- [ ] Incident Response Plan
- [ ] DSGVO-Audit durchführt
- [ ] Load Balancer (ALB / NLB)
- [ ] Auto-Scaling Policies
- [ ] API Keys + Rate Limiting
- [ ] Webhook Authentifizierung

---

## Support & Troubleshooting

**Problem: n8n reagiert nicht**
```bash
docker compose logs n8n | tail -50
docker compose restart n8n
```

**Problem: Bedrock Timeout**
```bash
# Credentials prüfen
aws bedrock list-foundation-models --region eu-central-1
```

**Problem: S3 Zugriff verweigert**
```bash
# IAM Policy prüfen
aws iam get-user-policy --user-name n8n-automation \
  --policy-name pdf-invoice-policy
```

---

**Fragen?** Kontakt: https://bojatschkin.de
