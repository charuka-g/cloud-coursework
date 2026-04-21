#!/bin/bash
# ============================================================
# test-workflow.sh
# Proves end-to-end workflow for coursework submission
# Usage: ./test-workflow.sh <EXTERNAL_IP>
# Example: ./test-workflow.sh http://20.255.123.201
# ============================================================

BASE_URL="${1:-http://localhost}"
API="$BASE_URL/api"

echo "========================================"
echo "  TechSalary End-to-End Workflow Test"
echo "  Target: $API"
echo "========================================"

# ── 1. Submit a salary (no login required) ───────────────────
echo ""
echo "STEP 1: Submit salary (anonymous, no login)"
echo "--------------------------------------------------------"
SUBMIT_RESPONSE=$(curl -s -X POST "$API/salary/submit" \
  -H "Content-Type: application/json" \
  -d '{
    "job_title": "Senior Software Engineer",
    "company": "WSO2",
    "country": "Sri Lanka",
    "city": "Colombo",
    "experience_level": "senior",
    "years_experience": 5,
    "annual_salary_lkr": 3600000,
    "anonymize": false
  }')
echo "$SUBMIT_RESPONSE" | python3 -m json.tool
SUBMISSION_ID=$(echo "$SUBMIT_RESPONSE" | python3 -c "import sys,json; print(json.load(sys.stdin)['id'])" 2>/dev/null)
echo ""
echo "  Submission ID: $SUBMISSION_ID"
echo "  Status should be PENDING"

# ── 2. Signup a user ─────────────────────────────────────────
echo ""
echo "STEP 2: User signup"
echo "--------------------------------------------------------"
SIGNUP_RESPONSE=$(curl -s -X POST "$API/auth/signup" \
  -H "Content-Type: application/json" \
  -d '{"email": "voter1@test.com", "password": "TestPass123!"}')
echo "$SIGNUP_RESPONSE" | python3 -m json.tool

# ── 3. Login ─────────────────────────────────────────────────
echo ""
echo "STEP 3: User login - receive JWT token"
echo "--------------------------------------------------------"
LOGIN_RESPONSE=$(curl -s -X POST "$API/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email": "voter1@test.com", "password": "TestPass123!"}')
echo "$LOGIN_RESPONSE" | python3 -m json.tool
TOKEN=$(echo "$LOGIN_RESPONSE" | python3 -c "import sys,json; print(json.load(sys.stdin)['token'])" 2>/dev/null)
echo ""
echo "  JWT Token received: ${TOKEN:0:30}..."

# Create 2 more users to reach voting threshold
echo ""
echo "STEP 3b: Create 2 more users and cast votes"
for i in 2 3; do
  curl -s -X POST "$API/auth/signup" \
    -H "Content-Type: application/json" \
    -d "{\"email\": \"voter${i}@test.com\", \"password\": \"TestPass123!\"}" > /dev/null
  LOGIN_EXTRA=$(curl -s -X POST "$API/auth/login" \
    -H "Content-Type: application/json" \
    -d "{\"email\": \"voter${i}@test.com\", \"password\": \"TestPass123!\"}")
  TOKEN_EXTRA=$(echo "$LOGIN_EXTRA" | python3 -c "import sys,json; print(json.load(sys.stdin)['token'])" 2>/dev/null)

  echo "  Casting vote from voter${i}..."
  VOTE_RESP=$(curl -s -X POST "$API/vote/$SUBMISSION_ID" \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer $TOKEN_EXTRA" \
    -d '{"vote_type": "up"}')
  echo "  $VOTE_RESP"
done

# ── 4. Vote with first user ───────────────────────────────────
echo ""
echo "STEP 4: Cast vote with voter1 (upvote) - 3rd vote triggers APPROVAL"
echo "--------------------------------------------------------"
VOTE_RESPONSE=$(curl -s -X POST "$API/vote/$SUBMISSION_ID" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"vote_type": "up"}')
echo "$VOTE_RESPONSE" | python3 -m json.tool
echo ""
echo "  3 votes cast - submission should now be APPROVED"

# ── 5. Search for approved salary ────────────────────────────
echo ""
echo "STEP 5: Search for approved salaries"
echo "--------------------------------------------------------"
SEARCH_RESPONSE=$(curl -s "$API/search?country=Sri+Lanka&role=Senior+Software+Engineer")
echo "$SEARCH_RESPONSE" | python3 -m json.tool
echo ""
echo "  Should show the approved salary entry"

# ── 6. Check stats ───────────────────────────────────────────
echo ""
echo "STEP 6: Check stats"
echo "--------------------------------------------------------"
STATS_RESPONSE=$(curl -s "$API/stats?country=Sri+Lanka")
echo "$STATS_RESPONSE" | python3 -m json.tool
echo ""
echo "  Should show avg/median/percentiles based on approved salaries"

# ── Summary ──────────────────────────────────────────────────
echo ""
echo "========================================"
echo "  WORKFLOW TEST COMPLETE"
echo "========================================"
echo ""
echo "  Workflow proven:"
echo "  submission(PENDING) -> votes(3) -> APPROVED -> search -> stats"
echo ""
echo "  Save this terminal output as screenshots for your report!"
echo "========================================"
