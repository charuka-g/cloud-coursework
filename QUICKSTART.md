# Quick Start Guide

## Prerequisites

- Docker Engine 20.10+
- Docker Compose 1.29+
- 8GB RAM recommended
- Ports 80, 8000-8005, 5432 available

## One-Command Startup

```bash
cd /sessions/affectionate-wizardly-ritchie/mnt/claude-project/techsalary
docker-compose up -d
```

Wait 30 seconds for PostgreSQL to initialize, then proceed.

## Access the Application

- **Web UI**: http://localhost
- **API Gateway**: http://localhost:8000
- **API Docs**: http://localhost:8001/docs (Identity Service example)

## Verify All Services Are Running

```bash
# Check container status
docker-compose ps

# Expected output: all services should show "Up"
```

## Quick Test Workflow

### 1. Create an Account
Open http://localhost in your browser and click "Login/Signup"
- Email: `test@example.com`
- Password: `securepass123`
- Click "Sign Up"

### 2. Submit a Salary
Click "Submit Salary" and fill in:
- Job Title: "Software Engineer"
- Company: "TechCorp"
- Country: "Sri Lanka"
- City: "Colombo"
- Experience Level: "mid"
- Years: "5"
- Salary: "2000000"
- Check "Keep my submission anonymous"
- Click Submit

Submit 3 more test salaries with different values.

### 3. Vote on Submissions
Go to "Search Salaries" (no filters needed).
You'll see your PENDING submissions (they won't show yet - need approval).

Wait a moment, then: Click the 👍 (upvote) button on submissions.
After 3 upvotes on a submission, it becomes APPROVED and visible in search.

### 4. View Statistics
Click "Statistics" and view:
- Average salary
- Median
- 25th/75th percentiles
- Data point count

Click "Get Statistics" to see results.

## Service Health Check

```bash
# Check all services
for port in 8000 8001 8002 8003 8004 8005; do
  echo "Port $port:"
  curl -s http://localhost:$port/health | jq .
done
```

## View Logs

```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f identity-service

# Last 50 lines
docker-compose logs --tail=50 bff-service
```

## Stop the Stack

```bash
docker-compose down
```

## Troubleshooting

### Services Won't Start
```bash
# Check PostgreSQL is healthy
docker-compose logs postgres

# Restart all services
docker-compose restart
```

### Port Already in Use
If a port is already in use, modify `docker-compose.yml`:
```yaml
services:
  frontend-service:
    ports:
      - "8080:80"  # Use 8080 instead of 80
```

### Database Connection Error
```bash
# Verify database is running
docker-compose ps postgres

# Check database credentials in docker-compose.yml match services
grep "DATABASE_URL\|POSTGRES" docker-compose.yml
```

### Cannot Access Frontend
```bash
# Verify BFF is running
curl http://localhost:8000/health

# Check nginx container logs
docker-compose logs frontend-service
```

## API Testing with curl

### Sign Up
```bash
curl -X POST http://localhost:8000/api/auth/signup \
  -H "Content-Type: application/json" \
  -d '{"email":"user@test.com","password":"pass123"}'
```

### Login
```bash
TOKEN=$(curl -s -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"user@test.com","password":"pass123"}' | jq -r '.token')

echo $TOKEN
```

### Submit Salary
```bash
curl -X POST http://localhost:8000/api/salary/submit \
  -H "Content-Type: application/json" \
  -d '{
    "job_title":"Engineer",
    "company":"TechCorp",
    "country":"Sri Lanka",
    "city":"Colombo",
    "experience_level":"mid",
    "years_experience":5,
    "annual_salary_lkr":2000000,
    "anonymize":true
  }'
```

### Vote on Submission
```bash
# Replace SUBMISSION_ID and TOKEN
curl -X POST http://localhost:8000/api/vote/SUBMISSION_ID \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"vote_type":"up"}'
```

### Search Salaries
```bash
curl "http://localhost:8000/api/search?country=Sri%20Lanka&level=mid"
```

### Get Stats
```bash
curl "http://localhost:8000/api/stats?country=Sri%20Lanka"
```

## Database Access

```bash
# Connect to PostgreSQL
docker exec -it techsalary-postgres-1 psql -U user -d techsalary

# Inside psql:
\dt                                    # List all tables
\dn                                    # List schemas
SELECT * FROM identity.users;          # View users
SELECT * FROM salary.submissions;      # View submissions
SELECT * FROM community.votes;         # View votes
```

## Monitor Real-Time Activity

```bash
# Watch logs in real-time (all services)
docker-compose logs -f --tail=20

# Watch specific service
docker-compose logs -f vote-service

# Watch with timestamps
docker-compose logs -f --timestamps
```

## Reset Everything

```bash
# Stop and remove all containers, volumes
docker-compose down -v

# Start fresh
docker-compose up -d
```

## Architecture Verification

```bash
# Check service dependencies
docker-compose ps

# Verify network connectivity
docker exec techsalary-bff-service-1 curl http://identity-service:8001/health

# Check PostgreSQL connectivity from a service
docker exec techsalary-identity-service-1 curl -v postgresql://postgres:5432
```

## Performance Testing

```bash
# Install apache bench
apt-get install apache2-utils  # Ubuntu/Debian
brew install httpd             # macOS

# Load test search endpoint
ab -n 100 -c 10 http://localhost:8000/api/search

# Load test stats endpoint
ab -n 100 -c 10 http://localhost:8000/api/stats
```

## Next Steps

1. **Explore the API**: Visit http://localhost:8001/docs for interactive Swagger UI
2. **Submit Real Data**: Use the web UI to submit salary data
3. **Test Voting**: Create multiple accounts and vote on submissions
4. **View Statistics**: See aggregated salary stats by country/role
5. **Read the README**: Full architecture and deployment docs in `README.md`

## Common Issues & Solutions

| Issue | Solution |
|-------|----------|
| `Cannot connect to Docker daemon` | Ensure Docker Desktop is running |
| `Port 80 already in use` | Change frontend port in docker-compose.yml |
| `services not healthy` | Wait 30s, check `docker-compose logs` |
| `Database errors` | Verify DATABASE_URL env vars match docker-compose.yml |
| `API returns 404` | Ensure you're using /api/* paths through BFF |
| `Authentication fails` | Check JWT_SECRET matches across services |

## Useful Docker Commands

```bash
# List all running containers
docker ps

# View container IP addresses
docker inspect -f '{{.Name}} - {{.NetworkSettings.IPAddress}}' $(docker ps -aq)

# Execute command in container
docker-compose exec service-name bash

# View resource usage
docker stats

# Prune unused resources
docker system prune
```

## Next: Deployment

For Kubernetes/Azure AKS deployment, see the main `README.md` and look for Kubernetes manifest files in the `k8s/` directory.

For scaling in production:
- Use managed PostgreSQL (Azure Database for PostgreSQL)
- Deploy services to Kubernetes
- Add API rate limiting
- Enable CORS for frontend domain
- Configure TLS/HTTPS

Enjoy exploring the Tech Salary Transparency Platform!
