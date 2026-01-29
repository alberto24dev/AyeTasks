# AyeTasks Backend

FastAPI backend for the AyeTasks task management system.

## Quick Start

### Option 1: Docker (Recommended)

```bash
# Start with local MongoDB
cd ..  # Go to project root
docker-compose up -d

# Start with Mongo Express UI (optional)
docker-compose --profile dev up -d

# View logs
docker-compose logs -f backend

# API available at: http://localhost:8000
# Swagger docs: http://localhost:8000/docs
# Mongo Express: http://localhost:8081 (admin/admin123)
```

### Option 2: Local Python

```bash
# Create virtual environment
python -m venv .venv
source .venv/bin/activate  # macOS/Linux

# Install dependencies
pip install -r requirements.txt

# Configure environment
cp .env.example .env
# Edit .env with your MongoDB Atlas URI and JWT secret

# Run development server
uvicorn main:app --reload
```

## Project Structure

```
backend/
├── main.py                 # FastAPI application entry point
├── app/
│   ├── api/
│   │   └── v1/
│   │       ├── router.py   # API v1 router aggregator
│   │       └── endpoints/  # Route handlers
│   │           ├── auth.py
│   │           └── tasks.py
│   ├── core/               # Core utilities
│   │   ├── config.py       # Settings management
│   │   ├── security.py     # JWT & password hashing
│   │   ├── deps.py         # FastAPI dependencies
│   │   └── date_utils.py   # ISO week utilities
│   ├── db/
│   │   └── mongodb.py      # Database connection
│   ├── models/             # Beanie document models
│   │   ├── user.py
│   │   └── task.py
│   ├── schemas/            # Pydantic schemas
│   │   ├── user.py
│   │   ├── task.py
│   │   └── date_types.py
│   └── services/           # Business logic
│       └── task_service.py
├── tests/                  # Test suite
├── pyproject.toml
├── requirements.txt
└── .env.example
```

## API Endpoints

### Authentication
- `POST /api/v1/auth/register` - Create new user
- `POST /api/v1/auth/login` - Login and get JWT token

### Tasks
- `POST /api/v1/tasks` - Create task
- `GET /api/v1/tasks` - List all tasks (flat)
- `GET /api/v1/tasks/tree` - Get task hierarchy tree
- `GET /api/v1/tasks/{task_id}` - Get task by ID
- `PUT /api/v1/tasks/{task_id}` - Update task
- `DELETE /api/v1/tasks/{task_id}` - Delete task (promotes children)

## Architecture Decisions

### Everything is a Task
No separate Category model. Tasks can contain other tasks, creating a unified hierarchy.

### 25-Level Depth Limit
Tasks can be nested up to 25 levels deep to prevent infinite recursion issues.

### Children Promotion on Delete
When a parent task is deleted, children are promoted to the parent's level (their `parent_id` becomes the deleted task's `parent_id`).

### Flat Query + App-Level Tree Building
For performance, we fetch all user tasks in a single query and build the tree structure in Python rather than using recursive database queries.

### Polymorphic Due Dates
Tasks support flexible due dates:
- `none` - No due date
- `exact` - Specific datetime
- `scoped` - Period (DAY, WEEK, MONTH) using ISO weeks
- `recurring` - Repeating with offset configuration
