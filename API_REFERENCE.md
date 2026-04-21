# API Reference

Complete API documentation for all endpoints across all services.

## Base URLs

- **Production**: https://api.techsalary.com
- **Local Development**: http://localhost:8000 (via BFF)
- **Direct Service Access**: http://localhost:{port}

All examples use the BFF gateway URL.

## Authentication

Authentication is handled via JWT tokens.

### Token Format
```
Authorization: Bearer <JWT_TOKEN>
```

### Token Payload
```json
{
  "user_id": "550e8400-e29b-41d4-a716-446655440000",
  "email": "user@example.com",
  "iat": 1705330800,
  "exp": 1735866800
}
```

### Endpoints Requiring Authentication
- `POST /api/vote/*` - All vote operations

### Endpoints Not Requiring Authentication
- `POST /api/auth/signup` - Create account
- `POST /api/auth/login` - Get token
- `POST /api/salary/submit` - Submit salary
- `GET /api/search` - Search salaries
- `GET /api/stats` - View statistics
- `GET /health` - Health check

---

## Authentication Service (Identity Service)

Base: `POST /api/auth/*`

### Sign Up

Creates a new user account.

**Endpoint**: `POST /api/auth/signup`

**Request**
```json
{
  "email": "user@example.com",
  "password": "securepassword123"
}
```

**Response** (201 Created)
```json
{
  "token": "eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9...",
  "user_id": "550e8400-e29b-41d4-a716-446655440000"
}
```

**Error Responses**
```json
// 400 Bad Request - Email already exists
{
  "detail": "Email already registered"
}
```

**cURL Example**
```bash
curl -X POST http://localhost:8000/api/auth/signup \
  -H "Content-Type: application/json" \
  -d '{
    "email": "newuser@example.com",
    "password": "SecurePass123!"
  }'
```

---

### Login

Authenticates user and returns JWT token.

**Endpoint**: `POST /api/auth/login`

**Request**
```json
{
  "email": "user@example.com",
  "password": "securepassword123"
}
```

**Response** (200 OK)
```json
{
  "token": "eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9...",
  "user_id": "550e8400-e29b-41d4-a716-446655440000"
}
```

**Error Responses**
```json
// 401 Unauthorized - Invalid credentials
{
  "detail": "Invalid credentials"
}
```

**cURL Example**
```bash
curl -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "securepassword123"
  }'
```

---

### Verify Token

Validates JWT token and returns user info.

**Endpoint**: `GET /api/auth/verify`

**Headers**
```
Authorization: Bearer <JWT_TOKEN>
```

**Response** (200 OK)
```json
{
  "user_id": "550e8400-e29b-41d4-a716-446655440000"
}
```

**Error Responses**
```json
// 401 Unauthorized - Missing/invalid token
{
  "detail": "Missing or invalid authorization header"
}
```

**cURL Example**
```bash
curl -X GET http://localhost:8000/api/auth/verify \
  -H "Authorization: Bearer YOUR_JWT_TOKEN"
```

---

## Salary Submission Service

Base: `POST /api/salary/*`

### Submit Salary

Creates a new salary submission (anonymous, no auth required).

**Endpoint**: `POST /api/salary/submit`

**Request**
```json
{
  "job_title": "Senior Software Engineer",
  "company": "TechCorp Ltd",
  "country": "Sri Lanka",
  "city": "Colombo",
  "experience_level": "senior",
  "years_experience": 8,
  "annual_salary_lkr": 2500000,
  "anonymize": true
}
```

**Parameters**
- `job_title` (string, required): Job title
- `company` (string, required): Company name
- `country` (string, required): Country
- `city` (string, required): City
- `experience_level` (string, required): One of: junior, mid, senior, lead
- `years_experience` (integer, required): Years of experience
- `annual_salary_lkr` (integer, required): Annual salary in LKR
- `anonymize` (boolean, optional, default: true): Hide company name in results

**Response** (201 Created)
```json
{
  "id": "660e8400-e29b-41d4-a716-446655440001",
  "job_title": "Senior Software Engineer",
  "company": "TechCorp Ltd",
  "country": "Sri Lanka",
  "city": "Colombo",
  "experience_level": "senior",
  "years_experience": 8,
  "annual_salary_lkr": 2500000,
  "anonymize": true,
  "status": "PENDING",
  "net_votes": 0,
  "submitted_at": "2024-01-15T10:30:00"
}
```

**Status Values**
- `PENDING`: New submission, awaiting community approval
- `APPROVED`: Reached 3+ net votes, visible in search/stats

**cURL Example**
```bash
curl -X POST http://localhost:8000/api/salary/submit \
  -H "Content-Type: application/json" \
  -d '{
    "job_title": "Full Stack Developer",
    "company": "StartupXYZ",
    "country": "Sri Lanka",
    "city": "Colombo",
    "experience_level": "mid",
    "years_experience": 5,
    "annual_salary_lkr": 1800000,
    "anonymize": true
  }'
```

---

### Get Submissions (Admin)

Lists all submissions for debugging/admin purposes.

**Endpoint**: `GET /api/salary/submissions`

**Response** (200 OK)
```json
{
  "submissions": [
    {
      "id": "660e8400-e29b-41d4-a716-446655440001",
      "job_title": "Senior Software Engineer",
      "company": "TechCorp Ltd",
      "country": "Sri Lanka",
      "city": "Colombo",
      "experience_level": "senior",
      "years_experience": 8,
      "annual_salary_lkr": 2500000,
      "anonymize": true,
      "status": "APPROVED",
      "net_votes": 5,
      "submitted_at": "2024-01-15T10:30:00"
    }
  ]
}
```

**cURL Example**
```bash
curl http://localhost:8000/api/salary/submissions | jq
```

---

## Vote Service

Base: `POST /api/vote/*`

**Authentication Required**: Yes (JWT token)

### Vote on Submission

Records an upvote or downvote on a salary submission.

**Endpoint**: `POST /api/vote/{submission_id}`

**Parameters**
- `submission_id` (path parameter): UUID of submission to vote on
- `vote_type` (body): Either "up" or "down"

**Headers**
```
Authorization: Bearer <JWT_TOKEN>
Content-Type: application/json
```

**Request**
```json
{
  "vote_type": "up"
}
```

**Response** (201 Created)
```json
{
  "id": "770e8400-e29b-41d4-a716-446655440002",
  "user_id": "550e8400-e29b-41d4-a716-446655440000",
  "submission_id": "660e8400-e29b-41d4-a716-446655440001",
  "vote_type": "up",
  "created_at": "2024-01-15T10:35:00"
}
```

**Voting Logic**
- Users can only vote once per submission (UNIQUE constraint)
- Voting again overwrites previous vote
- `net_votes = upvotes - downvotes`
- When `net_votes >= 3`, submission automatically changes to APPROVED

**Error Responses**
```json
// 401 Unauthorized - Missing/invalid token
{
  "detail": "Missing or invalid authorization header"
}

// 400 Bad Request - Invalid vote type
{
  "detail": "Invalid vote_type. Must be 'up' or 'down'"
}
```

**cURL Example**
```bash
# Upvote
curl -X POST http://localhost:8000/api/vote/660e8400-e29b-41d4-a716-446655440001 \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_JWT_TOKEN" \
  -d '{"vote_type": "up"}'

# Downvote
curl -X POST http://localhost:8000/api/vote/660e8400-e29b-41d4-a716-446655440001 \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_JWT_TOKEN" \
  -d '{"vote_type": "down"}'
```

---

## Search Service

Base: `GET /api/search`

### Search Approved Salaries

Searches APPROVED salary submissions with optional filters.

**Endpoint**: `GET /api/search`

**Query Parameters** (all optional)
- `country` (string): Filter by country (case-insensitive substring match)
- `company` (string): Filter by company (case-insensitive substring match)
- `role` (string): Filter by job title (case-insensitive substring match)
- `level` (string): Filter by experience level (exact match): junior, mid, senior, lead

**Response** (200 OK)
```json
{
  "count": 2,
  "results": [
    {
      "id": "660e8400-e29b-41d4-a716-446655440001",
      "job_title": "Senior Software Engineer",
      "company": "Anonymous",
      "country": "Sri Lanka",
      "city": "Colombo",
      "experience_level": "senior",
      "years_experience": 8,
      "annual_salary_lkr": 2500000,
      "currency": "LKR",
      "anonymize": true,
      "status": "APPROVED",
      "net_votes": 5,
      "submitted_at": "2024-01-15T10:30:00"
    }
  ]
}
```

**Privacy Notes**
- If `anonymize=true`, company name is shown as "Anonymous"
- Only APPROVED submissions are returned
- Email is never included
- Vote details are hidden

**cURL Examples**
```bash
# Get all approved salaries
curl http://localhost:8000/api/search

# Filter by country
curl "http://localhost:8000/api/search?country=Sri%20Lanka"

# Filter by role
curl "http://localhost:8000/api/search?role=Engineer"

# Filter by level
curl "http://localhost:8000/api/search?level=senior"

# Multiple filters
curl "http://localhost:8000/api/search?country=Sri%20Lanka&level=senior&role=Engineer"
```

---

## Statistics Service

Base: `GET /api/stats`

### Get Salary Statistics

Returns aggregated statistics for APPROVED salaries.

**Endpoint**: `GET /api/stats`

**Query Parameters** (all optional)
- `country` (string): Filter by country
- `role` (string): Filter by job title

**Response** (200 OK)
```json
{
  "avg": 2350000.0,
  "median": 2300000.0,
  "p25": 2000000.0,
  "p75": 2800000.0,
  "count": 12
}
```

**Statistics Explained**
- `avg`: Mean (average) salary
- `median`: 50th percentile - middle value
- `p25`: 25th percentile - bottom 25% threshold
- `p75`: 75th percentile - top 25% threshold
- `count`: Number of data points used

**Example Usage**
Use these statistics to understand salary distribution:
- Salaries below p25 are lowest 25%
- Salaries between p25-p75 are the middle 50%
- Salaries above p75 are highest 25%

**cURL Examples**
```bash
# Get all-time statistics
curl http://localhost:8000/api/stats | jq

# Statistics for Sri Lanka
curl "http://localhost:8000/api/stats?country=Sri%20Lanka" | jq

# Statistics for Engineers
curl "http://localhost:8000/api/stats?role=Engineer" | jq

# Statistics for Senior Engineers in Sri Lanka
curl "http://localhost:8000/api/stats?country=Sri%20Lanka&role=Senior%20Engineer" | jq

# Format currency
curl "http://localhost:8000/api/stats?country=Sri%20Lanka" | \
  jq '{avg: .avg, median: .median, count: .count}'
```

---

## Health Check Endpoints

All services expose a health check endpoint.

**Endpoint**: `GET /health`

**Response** (200 OK)
```json
{
  "status": "ok"
}
```

**Available On**
- `GET http://localhost:8000/health` - BFF Gateway
- `GET http://localhost:8001/health` - Identity Service
- `GET http://localhost:8002/health` - Salary Service
- `GET http://localhost:8003/health` - Vote Service
- `GET http://localhost:8004/health` - Search Service
- `GET http://localhost:8005/health` - Stats Service

**cURL Example**
```bash
# Check all services
for port in 8000 8001 8002 8003 8004 8005; do
  echo "Port $port:"
  curl -s http://localhost:$port/health | jq .
done
```

---

## Complete Workflow Example

### 1. Sign Up

```bash
SIGNUP_RESPONSE=$(curl -s -X POST http://localhost:8000/api/auth/signup \
  -H "Content-Type: application/json" \
  -d '{
    "email": "alice@example.com",
    "password": "Password123!"
  }')

TOKEN=$(echo $SIGNUP_RESPONSE | jq -r '.token')
USER_ID=$(echo $SIGNUP_RESPONSE | jq -r '.user_id')

echo "Token: $TOKEN"
echo "User ID: $USER_ID"
```

### 2. Submit Salary

```bash
SUBMISSION=$(curl -s -X POST http://localhost:8000/api/salary/submit \
  -H "Content-Type: application/json" \
  -d '{
    "job_title": "Senior Developer",
    "company": "TechCorp",
    "country": "Sri Lanka",
    "city": "Colombo",
    "experience_level": "senior",
    "years_experience": 7,
    "annual_salary_lkr": 2200000,
    "anonymize": true
  }')

SUBMISSION_ID=$(echo $SUBMISSION | jq -r '.id')
echo "Submission ID: $SUBMISSION_ID"
```

### 3. Create Another Account to Vote

```bash
SIGNUP_RESPONSE2=$(curl -s -X POST http://localhost:8000/api/auth/signup \
  -H "Content-Type: application/json" \
  -d '{
    "email": "bob@example.com",
    "password": "Password123!"
  }')

TOKEN2=$(echo $SIGNUP_RESPONSE2 | jq -r '.token')
```

### 4. Vote 3+ Times

```bash
# Bob votes up (need at least 3 votes total)
curl -s -X POST http://localhost:8000/api/vote/$SUBMISSION_ID \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN2" \
  -d '{"vote_type": "up"}'

# Create two more users to vote...
# (repeat signup and vote steps)
```

### 5. View Approved Salary

```bash
# After 3 votes, submission becomes APPROVED
curl "http://localhost:8000/api/search" | jq '.results[] | select(.id == "'$SUBMISSION_ID'")'
```

### 6. Get Statistics

```bash
curl "http://localhost:8000/api/stats?country=Sri%20Lanka" | jq
```

---

## Error Handling

All errors return JSON with `detail` field:

**Common Error Codes**

| Code | Message | Reason |
|------|---------|--------|
| 200 | OK | Request successful |
| 201 | Created | Resource created |
| 400 | Bad Request | Invalid input |
| 401 | Unauthorized | Authentication required/failed |
| 404 | Not Found | Resource not found |
| 500 | Server Error | Internal error |

**Error Response Format**
```json
{
  "detail": "Error message describing what went wrong"
}
```

---

## Rate Limiting

Not implemented in development build. For production:
- Implement per-IP rate limiting
- Limit submissions to 1 per hour per IP
- Limit votes to 10 per minute per user
- Implement CAPTCHA for anonymous submissions

---

## Data Types

### Experience Levels
```
"junior"   - 0-2 years
"mid"      - 2-5 years
"senior"   - 5-10 years
"lead"     - 10+ years or leadership role
```

### Status Values
```
"PENDING"   - Awaiting 3+ net votes for approval
"APPROVED"  - Reached approval threshold, visible in search/stats
```

### Vote Types
```
"up"   - Positive vote (increases net_votes)
"down" - Negative vote (decreases net_votes)
```

### Currency
```
"LKR" - Sri Lankan Rupee (default)
```

---

## Pagination

Not implemented. All search and stats endpoints return complete results.

For production, implement:
- `limit` parameter (default: 50, max: 1000)
- `offset` parameter for pagination
- `total_count` in response

---

## Testing with Postman

1. Import the collection from the Swagger UI at any service `/docs` endpoint
2. Create environment variables:
   - `base_url`: http://localhost:8000
   - `token`: (populated after login)
3. Use pre-request scripts to extract tokens:
   ```
   var jsonData = pm.response.json();
   pm.environment.set("token", jsonData.token);
   ```

---

## WebSocket Support

Not implemented. For real-time features:
- Vote count updates
- New submission notifications
- Statistics updates

Consider adding Socket.io or WebSocket endpoints in future versions.

---

## API Versioning

Not implemented. Current API is v1 (implied).

For future versions, consider:
- `/api/v1/*` - Stable version
- `/api/v2/*` - New features
- Deprecation notices in response headers

---

## CORS Configuration

For browser-based clients, configure CORS in production:
```
Access-Control-Allow-Origin: https://techsalary.com
Access-Control-Allow-Methods: GET, POST, OPTIONS
Access-Control-Allow-Headers: Content-Type, Authorization
```

---

## Documentation

- **Interactive API Docs**: Visit `http://localhost:{port}/docs` for any service
- **ReDoc Alternative**: `http://localhost:{port}/redoc`
- **OpenAPI Schema**: `http://localhost:{port}/openapi.json`

All FastAPI services provide auto-generated OpenAPI/Swagger documentation.
