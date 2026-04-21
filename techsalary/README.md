# TechSalary LK — Cloud Computing Coursework
**7BUIS027C.2 Cloud Computing Applications 2026**  
University of Westminster

A community-driven tech salary transparency platform for Sri Lanka, implemented as microservices on Azure Kubernetes Service.

---

## Architecture

```
User → HTTPS → Load Balancer → Ingress (nginx) → [app namespace]
                                                    ├── frontend-service  (port 80)
                                                    ├── bff-service        (port 8000)
                                                    ├── identity-service   (port 8001)
                                                    ├── salary-submission  (port 8002)
                                                    ├── vote-service       (port 8003)
                                                    ├── search-service     (port 8004)
                                                    └── stats-service      (port 8005)
                                                  [data namespace]
                                                    └── postgres           (port 5432)
```

## Services

| Service | Role | Auth required? |
|---|---|---|
| frontend | HTML/JS UI — calls only BFF | No |
| bff | Single entry point, routes requests, enforces JWT for voting | — |
| identity | Signup, login, JWT token generation (bcrypt passwords) | No |
| salary-submission | Validate & store salary as PENDING (no email stored) | No |
| vote | Upvote/downvote; auto-approves at 3 net votes | **Yes** |
| search | Filtered lookup of APPROVED salaries | No |
| stats | Avg/median/percentiles for APPROVED salaries | No |
| postgres | Single instance, 3 schemas: identity / salary / community | — |

## Database Schemas

- **identity.users** — email, hashed password (no salary data)
- **salary.submissions** — job data, anonymize flag, status (PENDING/APPROVED), net_votes (no email)
- **community.votes** — user_id, submission_id, vote_type

Privacy by design: salary records contain **no email or user identity**.

---

## Deployment (run on your local machine)

### Prerequisites
- Azure CLI installed and logged in (`az login`)
- Docker Desktop running
- kubectl installed

### One-command deploy
```bash
chmod +x deploy-azure.sh
./deploy-azure.sh
```

This script will:
1. Create ACR (`techsalaryacr`) in `cloud-coursework` resource group
2. Build and push all 7 Docker images
3. Create single-node AKS cluster
4. Enable ACR → AKS integration
5. Install nginx ingress controller
6. Apply all Kubernetes manifests in order
7. Initialize PostgreSQL schema
8. Print the external IP

### Manual step-by-step

#### 1. Create ACR
```bash
az acr create --resource-group cloud-coursework --name techsalaryacr --sku Basic --admin-enabled true
ACR=$(az acr show --name techsalaryacr --query loginServer -o tsv)
az acr login --name techsalaryacr
```

#### 2. Build & push images
```bash
for svc in frontend-service bff-service identity-service salary-submission-service vote-service search-service stats-service; do
  docker build -t $ACR/$svc:latest services/$svc/
  docker push $ACR/$svc:latest
done
```

#### 3. Patch manifests with ACR name
```bash
sed -i "s|REPLACE_WITH_ACR_NAME.azurecr.io|$ACR|g" k8s/04-app-deployments.yaml
```

#### 4. Create AKS cluster
```bash
az aks create \
  --resource-group cloud-coursework \
  --name techsalary-aks \
  --node-count 1 \
  --node-vm-size Standard_B2s \
  --attach-acr techsalaryacr \
  --generate-ssh-keys

az aks get-credentials --resource-group cloud-coursework --name techsalary-aks
```

#### 5. Install ingress controller
```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.10.1/deploy/static/provider/cloud/deploy.yaml
kubectl wait --namespace ingress-nginx --for=condition=ready pod --selector=app.kubernetes.io/component=controller --timeout=120s
```

#### 6. Apply manifests
```bash
kubectl apply -f k8s/00-namespaces.yaml
kubectl apply -f k8s/01-secrets.yaml
kubectl apply -f k8s/02-configmap.yaml
kubectl apply -f k8s/03-postgres.yaml
# wait for postgres
sleep 30
kubectl wait --namespace data --for=condition=ready pod --selector=app=postgres --timeout=120s
```

#### 7. Initialize database
```bash
POD=$(kubectl get pod -n data -l app=postgres -o jsonpath='{.items[0].metadata.name}')
kubectl cp db/init.sql data/$POD:/tmp/init.sql
kubectl exec -n data $POD -- psql -U techsalary -d techsalary -f /tmp/init.sql
```

#### 8. Deploy app services
```bash
kubectl apply -f k8s/04-app-deployments.yaml
kubectl apply -f k8s/05-ingress.yaml
```

#### 9. Get external IP
```bash
kubectl get svc -n ingress-nginx ingress-nginx-controller
# Use the EXTERNAL-IP value
```

---

## Test End-to-End Workflow

```bash
chmod +x test-workflow.sh
./test-workflow.sh http://<EXTERNAL-IP>
```

Or manually:

```bash
BASE=http://<EXTERNAL-IP>/api

# 1. Submit salary (no login)
curl -X POST $BASE/salary/submit \
  -H "Content-Type: application/json" \
  -d '{"job_title":"Senior Engineer","company":"WSO2","country":"Sri Lanka","city":"Colombo","experience_level":"senior","years_experience":5,"annual_salary_lkr":3600000,"anonymize":false}'

# 2. Signup & login
curl -X POST $BASE/auth/signup -H "Content-Type: application/json" -d '{"email":"user@test.com","password":"Pass123!"}'
TOKEN=$(curl -s -X POST $BASE/auth/login -H "Content-Type: application/json" \
  -d '{"email":"user@test.com","password":"Pass123!"}' | python3 -c "import sys,json;print(json.load(sys.stdin)['token'])")

# 3. Vote (repeat with 3 different users to reach threshold)
curl -X POST $BASE/vote/<submission_id> \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"vote_type":"up"}'

# 4. Search (should show APPROVED entry)
curl "$BASE/search/search?country=Sri+Lanka"

# 5. Stats
curl "$BASE/stats/stats?country=Sri+Lanka"
```

---

## Repository Structure

```
techsalary/
├── services/
│   ├── frontend-service/      index.html, Dockerfile
│   ├── bff-service/           main.py, requirements.txt, Dockerfile
│   ├── identity-service/      main.py, requirements.txt, Dockerfile
│   ├── salary-submission-service/
│   ├── vote-service/
│   ├── search-service/
│   └── stats-service/
├── k8s/
│   ├── 00-namespaces.yaml
│   ├── 01-secrets.yaml
│   ├── 02-configmap.yaml
│   ├── 03-postgres.yaml
│   ├── 04-app-deployments.yaml
│   └── 05-ingress.yaml
├── db/
│   └── init.sql
├── deploy-azure.sh            # One-command full deploy
├── test-workflow.sh           # End-to-end workflow test
└── README.md
```

## Security

- Passwords hashed with bcrypt (passlib)
- JWT tokens signed with HS256
- Internal services exposed only via ClusterIP (not publicly accessible)
- Voting endpoints require valid JWT (enforced in BFF)
- No email or user identity stored in salary tables
- Anonymize flag hides company name in public search results
- Secrets managed via Kubernetes Secrets (not hardcoded in source)

## Useful kubectl commands

```bash
# Check all pods
kubectl get pods -n app
kubectl get pods -n data

# View logs
kubectl logs -n app deployment/bff-service
kubectl logs -n app deployment/vote-service
kubectl logs -n data deployment/postgres

# Describe a pod (shows readiness/liveness probe evidence)
kubectl describe pod -n app -l app=identity-service

# Check ingress
kubectl get ingress -n app

# Check PVC (persistent storage)
kubectl get pvc -n data
```
