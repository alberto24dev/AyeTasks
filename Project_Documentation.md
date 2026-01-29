# AyeTasks - Complete Project Documentation

**Version:** 1.0.0  
**Last Updated:** January 29, 2026  
**Project Philosophy:** "Divide and Conquer"

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Architecture](#architecture)
3. [Tech Stack](#tech-stack)
4. [Data Models](#data-models)
5. [Polymorphic Date System](#polymorphic-date-system)
6. [Authentication & Authorization](#authentication--authorization)
7. [API Reference](#api-reference)
8. [Service Layer](#service-layer)
9. [Database Design](#database-design)
10. [Configuration](#configuration)
11. [Setup & Installation](#setup--installation)
12. [Design Decisions](#design-decisions)
13. [Future Enhancements](#future-enhancements)

---

## Project Overview

### Philosophy: "Divide and Conquer"

AyeTasks is a flexible, blank-canvas task management system where **everything is a task**. There are no predefined categories or rigid structures. Users create their own hierarchies that match their mental models.

### Example Hierarchy

```
📚 University
└── 📖 Semester 5
    └── 💻 Algorithms Class
        └── 📝 Project 1
            └── ⚙️ Backend
                └── 🔧 API Design
                    └── ✅ Implement Authentication
```

### Core Principles

1. **Infinite Flexibility**: Users define their own organizational structure
2. **Everything is a Task**: No distinction between categories, projects, and tasks
3. **Horizontal Authorization**: Each user sees only their own data
4. **Flexible Time Management**: Support for no dates, exact dates, and fuzzy scopes
5. **Scalability**: Clean architecture ready for mobile and web clients

---

## Architecture

### Monorepo Structure

```
AyeTasks/
├── .gitignore
├── README.md
├── Project_Documentation.md
│
├── backend/              # FastAPI Python Backend (IMPLEMENTED)
│   ├── main.py
│   ├── pyproject.toml
│   ├── requirements.txt
│   ├── .env.example
│   ├── tests/
│   └── app/
│       ├── api/v1/
│       │   ├── router.py
│       │   └── endpoints/
│       │       ├── auth.py
│       │       └── tasks.py
│       ├── core/
│       │   ├── config.py
│       │   ├── security.py
│       │   ├── deps.py
│       │   └── date_utils.py
│       ├── db/
│       │   └── mongodb.py
│       ├── models/
│       │   ├── user.py
│       │   └── task.py
│       ├── schemas/
│       │   ├── user.py
│       │   ├── task.py
│       │   └── date_types.py
│       └── services/
│           └── task_service.py
│
├── ios/                  # iOS Swift App (PLANNED)
│   └── README.md
│
├── android/              # Android Kotlin App (PLANNED)
│   └── README.md
│
└── web/                  # React/Next.js Web App (PLANNED)
    └── README.md
```

### Backend Architecture: Clean Architecture

The backend follows **Clean Architecture** principles with clear separation of concerns:

```
┌─────────────────────────────────────────────┐
│           API Layer (FastAPI)               │
│   ┌─────────────────────────────────┐       │
│   │  Endpoints (auth.py, tasks.py)  │       │
│   └─────────────────────────────────┘       │
└─────────────────┬───────────────────────────┘
                  │
┌─────────────────▼───────────────────────────┐
│           Service Layer                     │
│   ┌─────────────────────────────────┐       │
│   │  Business Logic & Validation    │       │
│   │  - Depth checking               │       │
│   │  - Tree building                │       │
│   │  - Authorization filtering      │       │
│   └─────────────────────────────────┘       │
└─────────────────┬───────────────────────────┘
                  │
┌─────────────────▼───────────────────────────┐
│       Data Access Layer (Beanie ODM)        │
│   ┌─────────────────────────────────┐       │
│   │  Models (User, Task)            │       │
│   │  MongoDB Operations             │       │
│   └─────────────────────────────────┘       │
└─────────────────┬───────────────────────────┘
                  │
┌─────────────────▼───────────────────────────┐
│           MongoDB Atlas                     │
└─────────────────────────────────────────────┘
```

---

## Tech Stack

### Backend

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| **Language** | Python | 3.14+ | Core programming language |
| **Framework** | FastAPI | 0.115+ | High-performance async web framework |
| **Database** | MongoDB Atlas | Latest | Document database for flexible schema |
| **ODM** | Beanie | 1.27+ | Async MongoDB ODM with Pydantic |
| **Auth** | PyJWT | 2.10+ | JWT token generation/validation |
| **Password** | Passlib[bcrypt] | 1.7.4+ | Secure password hashing |
| **Server** | Uvicorn | 0.32+ | ASGI server |
| **Validation** | Pydantic | 2.10+ | Data validation and settings |

### Future Clients

| Platform | Technology | Status |
|----------|-----------|--------|
| **iOS** | Swift 5.9+, SwiftUI | Planned |
| **Android** | Kotlin, Jetpack Compose | Planned |
| **Web** | React 18+/Next.js, TypeScript | Planned |

---

## Data Models

### User Model

**File:** `backend/app/models/user.py`

```python
class User(Document):
    email: Indexed(EmailStr, unique=True)  # Unique email
    hashed_password: str                   # Bcrypt hashed
    full_name: Optional[str]               # Display name
    is_active: bool = True                 # Account status
    created_at: datetime                   # Immutable creation time
    updated_at: datetime                   # Last modification time
```

**MongoDB Collection:** `users`

**Indexes:**
- `email` (unique)

### Task Model

**File:** `backend/app/models/task.py`

```python
class Task(Document):
    # Ownership & Hierarchy
    user_id: Link[User]                    # Owner (for authorization)
    parent_id: Optional[PydanticObjectId]  # Self-reference for nesting
    
    # Core Data
    title: Indexed(str)                    # Task name
    description: Optional[str]             # Detailed description
    
    # Visual Organization
    color: Optional[str]                   # Hex code (e.g., "#FF5733")
    tags: List[str]                        # List of tags
    
    # Lifecycle
    status: TaskStatus                     # PENDING, IN_PROGRESS, DONE, ARCHIVED
    
    # Time Management - The Lifecycle Triad
    created_at: datetime                   # Immutable creation time
    start_date: Optional[datetime]         # When work begins
    due_date: Dict[str, Any]               # Polymorphic (see below)
    
    # Metadata
    updated_at: datetime                   # Last modification
    
    # Future: attachments: List[str]       # S3 object keys
```

**MongoDB Collection:** `tasks`

**Indexes:**
- `user_id`
- `parent_id`
- `status`
- `tags`
- `title`

**Status Enum:**
```python
class TaskStatus(str, Enum):
    PENDING = "PENDING"
    IN_PROGRESS = "IN_PROGRESS"
    DONE = "DONE"
    ARCHIVED = "ARCHIVED"
```

---

## Polymorphic Date System

### The Problem

Traditional task management systems force users into rigid deadline structures. AyeTasks supports multiple ways of thinking about time:

1. **No deadline** - "I'll do this eventually"
2. **Exact deadline** - "Due February 15, 2026 at 3:00 PM"
3. **Fuzzy deadline** - "Due this week" or "Due this month"
4. **Recurring** - "Every Monday" or "Monthly report"

### The Solution: Discriminated Union

**File:** `backend/app/schemas/date_types.py`

The `due_date` field uses Pydantic's discriminated union with a `type` discriminator:

```python
DueDate = Union[NoDate, ExactDate, ScopedDate, RecurringDate]
```

### Date Types

#### 1. NoDate
```python
{
    "type": "none"
}
```
Task has no due date assigned.

#### 2. ExactDate
```python
{
    "type": "exact",
    "date": "2026-02-15T15:00:00Z"  # ISO 8601 UTC datetime
}
```
Task is due at a specific date and time.

#### 3. ScopedDate
```python
{
    "type": "scoped",
    "scope": "WEEK",                          # DAY, WEEK, or MONTH
    "reference_date": "2026-01-29T00:00:00Z"  # Optional, defaults to creation
}
```

Task is due within a period. Uses **ISO 8601 week numbering**:
- Weeks start on Monday
- Week 1 contains the first Thursday of the year
- Resolved using `app/core/date_utils.py`

**Example Resolution:**
- `scope: "DAY"` → Today (00:00:00 to 23:59:59 UTC)
- `scope: "WEEK"` → This ISO week (Monday to Sunday)
- `scope: "MONTH"` → This calendar month (1st to last day)

#### 4. RecurringDate
```python
{
    "type": "recurring",
    "interval": "WEEKLY",  # DAILY, WEEKLY, BIWEEKLY, MONTHLY, QUARTERLY, YEARLY
    "start_date": "2026-02-01T00:00:00Z",
    "end_date": null,      # Optional, null = infinite
    "offset_config": {     # Optional, for referencing previous periods
        "compare_to": "previous",
        "periods_back": 1
    }
}
```

Recurring tasks that repeat on a schedule. The `offset_config` allows referencing data from previous periods (e.g., "Weekly sales report comparing to last week").

### ISO Week Utilities

**File:** `backend/app/core/date_utils.py`

```python
def get_iso_week_number(dt: date) -> Tuple[int, int]:
    """Returns (iso_year, iso_week_number)"""

def get_iso_week_range(year: int, week: int) -> Tuple[datetime, datetime]:
    """Returns (week_start, week_end) in UTC"""

def resolve_scoped_date(scope: DateScope, reference_date: datetime = None) -> Tuple[datetime, datetime]:
    """Resolves a scope to concrete (start, end) datetime range"""
```

---

## Authentication & Authorization

### Authentication: JWT Tokens

**Flow:**

1. **Register** → `POST /api/v1/auth/register`
   - User provides email + password
   - Password hashed with bcrypt
   - User created in database
   - JWT token returned

2. **Login** → `POST /api/v1/auth/login`
   - User provides email + password
   - Password verified against hash
   - JWT token returned

3. **Authenticated Requests**
   - Include token in header: `Authorization: Bearer <token>`
   - Token decoded and validated
   - User extracted from token

**JWT Configuration:**
```python
# .env
JWT_SECRET_KEY=your-secret-key
JWT_ALGORITHM=HS256
JWT_EXPIRATION_MINUTES=10080  # 7 days
```

**Token Payload:**
```json
{
    "sub": "user_id_here",
    "iat": 1738195200,  // Issued at
    "exp": 1738800000   // Expiration
}
```

### Authorization: Horizontal Access Control

**Principle:** Each user can only access their own data.

**Implementation:**

All task operations filter by `user_id`:

```python
# Service layer always includes user filter
tasks = await Task.find(
    Task.user_id.id == user.id,  # ← Horizontal authorization
    # ... other conditions
).to_list()
```

**Dependency Injection:**

```python
# backend/app/core/deps.py
async def get_current_user(credentials: HTTPAuthorizationCredentials) -> User:
    """Extract user from JWT token"""
    token = credentials.credentials
    payload = decode_token(token)
    user = await User.get(payload["sub"])
    return user

# Usage in endpoints
@router.get("/tasks")
async def list_tasks(current_user: CurrentUser):  # ← User injected
    return await task_service.list_tasks(current_user)
```

---

## API Reference

### Base URL

```
http://localhost:8000
```

### Authentication Endpoints

#### Register User

```http
POST /api/v1/auth/register
Content-Type: application/json

{
    "email": "user@example.com",
    "password": "securepassword123",
    "full_name": "John Doe"  // Optional
}
```

**Response:**
```json
{
    "user": {
        "id": "65b1234567890abcdef12345",
        "email": "user@example.com",
        "full_name": "John Doe",
        "is_active": true,
        "created_at": "2026-01-29T10:00:00Z",
        "updated_at": "2026-01-29T10:00:00Z"
    },
    "token": {
        "access_token": "eyJhbGciOiJIUzI1NiIs...",
        "token_type": "bearer",
        "expires_in": 604800
    }
}
```

#### Login User

```http
POST /api/v1/auth/login
Content-Type: application/json

{
    "email": "user@example.com",
    "password": "securepassword123"
}
```

**Response:** Same as register

---

### Task Endpoints

All task endpoints require authentication via `Authorization: Bearer <token>` header.

#### Create Task

```http
POST /api/v1/tasks
Authorization: Bearer <token>
Content-Type: application/json

{
    "title": "Complete Backend API",
    "description": "Implement all CRUD endpoints",
    "parent_id": "65b1234567890abcdef12345",  // Optional, for nesting
    "color": "#4A90E2",                       // Optional
    "tags": ["backend", "api", "urgent"],     // Optional
    "status": "IN_PROGRESS",                  // Default: PENDING
    "start_date": "2026-01-29T10:00:00Z",     // Optional
    "due_date": {
        "type": "scoped",
        "scope": "WEEK"
    }
}
```

**Response:**
```json
{
    "id": "65b9876543210fedcba98765",
    "user_id": "65b1234567890abcdef12345",
    "parent_id": "65b1234567890abcdef12345",
    "title": "Complete Backend API",
    "description": "Implement all CRUD endpoints",
    "color": "#4A90E2",
    "tags": ["backend", "api", "urgent"],
    "status": "IN_PROGRESS",
    "created_at": "2026-01-29T10:30:00Z",
    "start_date": "2026-01-29T10:00:00Z",
    "due_date": {
        "type": "scoped",
        "scope": "WEEK",
        "reference_date": "2026-01-29T10:30:00Z"
    },
    "updated_at": "2026-01-29T10:30:00Z",
    "depth": 1
}
```

#### List Tasks (Flat)

```http
GET /api/v1/tasks?status=IN_PROGRESS&tags=backend,urgent
Authorization: Bearer <token>
```

**Query Parameters:**
- `status` (optional): Filter by status (PENDING, IN_PROGRESS, DONE, ARCHIVED)
- `tags` (optional): Comma-separated list of tags

**Response:**
```json
{
    "tasks": [
        {
            "id": "65b9876543210fedcba98765",
            "title": "Complete Backend API",
            // ... full task object
        }
    ],
    "total_count": 15
}
```

#### Get Task Tree

```http
GET /api/v1/tasks/tree
Authorization: Bearer <token>
```

**Response:**
```json
{
    "tasks": [
        {
            "id": "65b1111111111111111111111",
            "title": "University",
            "depth": 0,
            "children": [
                {
                    "id": "65b2222222222222222222222",
                    "title": "Semester 5",
                    "depth": 1,
                    "children": [
                        {
                            "id": "65b3333333333333333333333",
                            "title": "Algorithms Class",
                            "depth": 2,
                            "children": []
                        }
                    ]
                }
            ]
        }
    ],
    "total_count": 3
}
```

#### Get Single Task

```http
GET /api/v1/tasks/{task_id}
Authorization: Bearer <token>
```

**Response:** Single task object

#### Update Task

```http
PUT /api/v1/tasks/{task_id}
Authorization: Bearer <token>
Content-Type: application/json

{
    "title": "Updated Title",           // All fields optional
    "status": "DONE",
    "parent_id": ""                     // Empty string = move to root
}
```

**Response:** Updated task object

#### Delete Task

```http
DELETE /api/v1/tasks/{task_id}
Authorization: Bearer <token>
```

**Response:**
```json
{
    "message": "Task deleted successfully",
    "deleted_task_id": "65b9876543210fedcba98765",
    "promoted_children_count": 3
}
```

**Behavior:** Children are promoted to the deleted task's parent level.

---

## Service Layer

### Task Service Architecture

**File:** `backend/app/services/task_service.py`

The service layer implements all business logic:

#### Key Features

1. **Horizontal Authorization**
   - Every operation filters by `user_id`
   - Users can never access other users' tasks

2. **Depth Validation (25 Levels Max)**
   ```python
   async def _calculate_depth(task_id, user) -> int:
       # Traverses parent chain
       # Detects cycles
       # Enforces max depth
   ```

3. **Flat Query + App-Level Tree Building**
   ```python
   # Fetch all user tasks in ONE query
   tasks = await Task.find(Task.user_id.id == user.id).to_list()
   
   # Build tree in Python (O(n) with dict lookup)
   tree = self._build_tree(tasks)
   ```

4. **Children Promotion on Delete**
   ```python
   # Find children
   children = await Task.find(Task.parent_id == deleted_task.id).to_list()
   
   # Promote to grandparent level
   for child in children:
       child.parent_id = deleted_task.parent_id  # Could be None
       await child.save()
   ```

5. **Cycle Detection**
   - Prevents circular references
   - Validates on parent change
   - Checks if new parent is descendant

#### Tree Building Algorithm

```python
def _build_tree(tasks: List[Task]) -> List[TaskTreeNode]:
    # Step 1: Create lookup dict
    task_lookup = {str(task.id): TaskTreeNode(...) for task in tasks}
    
    # Step 2: Calculate depths (memoized)
    depth_cache = {}
    for task_id in task_lookup:
        task_lookup[task_id].depth = get_depth(task_id, depth_cache)
    
    # Step 3: Build parent-child relationships
    root_nodes = []
    for task_id, node in task_lookup.items():
        parent_id = node.parent_id
        if parent_id is None:
            root_nodes.append(node)
        else:
            task_lookup[parent_id].children.append(node)
    
    return root_nodes
```

**Time Complexity:** O(n) where n = number of tasks  
**Space Complexity:** O(n) for lookup dict

---

## Database Design

### MongoDB Collections

#### `users` Collection

```javascript
{
    "_id": ObjectId("65b1234567890abcdef12345"),
    "email": "user@example.com",  // Indexed (unique)
    "hashed_password": "$2b$12$...",
    "full_name": "John Doe",
    "is_active": true,
    "created_at": ISODate("2026-01-29T10:00:00Z"),
    "updated_at": ISODate("2026-01-29T10:00:00Z")
}
```

#### `tasks` Collection

```javascript
{
    "_id": ObjectId("65b9876543210fedcba98765"),
    "user_id": ObjectId("65b1234567890abcdef12345"),  // Indexed
    "parent_id": ObjectId("65b1111111111111111111111"), // Indexed, null = root
    "title": "Complete Backend API",                   // Indexed
    "description": "Implement all CRUD endpoints",
    "color": "#4A90E2",
    "tags": ["backend", "api", "urgent"],              // Indexed (multi-key)
    "status": "IN_PROGRESS",                           // Indexed
    "created_at": ISODate("2026-01-29T10:30:00Z"),
    "start_date": ISODate("2026-01-29T10:00:00Z"),
    "due_date": {
        "type": "scoped",
        "scope": "WEEK",
        "reference_date": ISODate("2026-01-29T10:30:00Z")
    },
    "updated_at": ISODate("2026-01-29T10:30:00Z")
}
```

### Why MongoDB?

1. **Flexible Schema**: Polymorphic `due_date` field can store different structures
2. **Document Model**: Tasks are self-contained documents
3. **Indexing**: Fast queries on `user_id`, `parent_id`, `status`, `tags`
4. **Atlas**: Managed cloud service with global distribution
5. **Beanie ODM**: Type-safe Pydantic models with MongoDB

### Indexes

```python
# Defined in Task model
class Settings:
    indexes = [
        "user_id",      # Horizontal authorization queries
        "parent_id",    # Tree traversal
        "status",       # Filtering
        "tags",         # Tag-based searches
    ]
```

---

## Configuration

### Environment Variables

**File:** `backend/.env` (copy from `.env.example`)

```bash
# Application
APP_NAME=AyeTasks
APP_VERSION=1.0.0
DEBUG=true

# MongoDB Atlas
MONGODB_URI=mongodb+srv://username:password@cluster.mongodb.net/?retryWrites=true&w=majority
MONGODB_DATABASE=ayetasks

# JWT Authentication
JWT_SECRET_KEY=your-super-secret-key-change-this-in-production
JWT_ALGORITHM=HS256
JWT_EXPIRATION_MINUTES=10080  # 7 days

# CORS (comma-separated)
CORS_ORIGINS=http://localhost:3000,http://localhost:5173,http://127.0.0.1:3000

# Future: AWS S3
# AWS_ACCESS_KEY_ID=your-access-key
# AWS_SECRET_ACCESS_KEY=your-secret-key
# S3_BUCKET_NAME=ayetasks-attachments
```

### Generating JWT Secret

```bash
python -c "import secrets; print(secrets.token_urlsafe(64))"
```

### Settings Management

**File:** `backend/app/core/config.py`

```python
class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env")
    
    app_name: str = "AyeTasks"
    mongodb_uri: str
    jwt_secret_key: str
    max_task_depth: int = 25
    
    @property
    def cors_origins_list(self) -> List[str]:
        return self.cors_origins.split(",")

# Singleton instance
settings = get_settings()
```

---

## Setup & Installation

### Prerequisites

**Option 1: Docker (Recommended)**
- Docker Desktop (macOS/Windows) or Docker Engine (Linux)
- Docker Compose v2+
- Git

**Option 2: Local Development**
- Python 3.14+
- MongoDB Atlas account (free tier available) OR local MongoDB
- Git

---

### Backend Setup with Docker (Recommended)

Docker provides the easiest setup with all dependencies included.

```bash
# 1. Clone repository
git clone <your-repo-url>
cd AyeTasks

# 2. Start all services (backend + MongoDB)
docker-compose up -d

# 3. (Optional) Start with Mongo Express web UI
docker-compose --profile dev up -d

# Services:
# - Backend API: http://localhost:8000
# - API Docs: http://localhost:8000/docs
# - MongoDB: localhost:27017
# - Mongo Express: http://localhost:8081 (admin/admin123)

# 4. View logs
docker-compose logs -f backend

# 5. Stop services
docker-compose down

# 6. Stop and remove data (clean slate)
docker-compose down -v
```

#### Docker Production Setup (with MongoDB Atlas)

```bash
# 1. Configure environment
cd backend
cp .env.example .env
# Edit .env with your MongoDB Atlas URI and JWT secret

# 2. Start production container
cd ..
docker-compose -f docker-compose.prod.yml up -d

# 3. View logs
docker-compose -f docker-compose.prod.yml logs -f
```

#### Docker Commands Reference

See [`backend/DOCKER.md`](backend/DOCKER.md) for comprehensive Docker commands and troubleshooting.

---

### Backend Setup without Docker

```bash
# 1. Clone repository
git clone <your-repo-url>
cd AyeTasks/backend

# 2. Create virtual environment
python -m venv .venv

# 3. Activate virtual environment
source .venv/bin/activate  # macOS/Linux
# or
.venv\Scripts\activate  # Windows

# 4. Install dependencies
pip install -r requirements.txt

# 5. Configure environment
cp .env.example .env
# Edit .env with your MongoDB Atlas URI and JWT secret

# 6. Run development server
uvicorn main:app --reload

# Server runs at: http://localhost:8000
# API docs at: http://localhost:8000/docs
```

### MongoDB Atlas Setup

1. Create account at [mongodb.com/cloud/atlas](https://www.mongodb.com/cloud/atlas)
2. Create a new cluster (free M0 tier available)
3. Create database user with password
4. Whitelist your IP address (or use 0.0.0.0/0 for development)
5. Get connection string and add to `.env`:
   ```
   mongodb+srv://<username>:<password>@cluster0.xxxxx.mongodb.net/
   ```

### Testing the API

```bash
# Health check
curl http://localhost:8000/health

# Register user
curl -X POST http://localhost:8000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "testpassword123",
    "full_name": "Test User"
  }'

# Save the token from response
export TOKEN="<your-token-here>"

# Create task
curl -X POST http://localhost:8000/api/v1/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "My First Task",
    "due_date": {"type": "scoped", "scope": "WEEK"}
  }'

# Get task tree
curl -X GET http://localhost:8000/api/v1/tasks/tree \
  -H "Authorization: Bearer $TOKEN"
```

### Interactive API Documentation

Visit `http://localhost:8000/docs` for Swagger UI with interactive API testing.

---

## Docker Architecture

### Container Structure

```
┌─────────────────────────────────────────┐
│         Docker Compose Network          │
│                                         │
│  ┌──────────────┐   ┌───────────────┐  │
│  │   Backend    │   │   MongoDB     │  │
│  │   FastAPI    │──▶│   Database    │  │
│  │   Port 8000  │   │   Port 27017  │  │
│  └──────────────┘   └───────────────┘  │
│         │                     │         │
│         │            ┌────────▼──────┐  │
│         │            │ Mongo Express │  │
│         │            │  Port 8081    │  │
│         │            └───────────────┘  │
└─────────┼─────────────────────────────┘
          │
     Host Machine
```

### Docker Files

| File | Purpose |
|------|---------|
| `backend/Dockerfile` | Backend container image definition |
| `backend/.dockerignore` | Files excluded from Docker build |
| `docker-compose.yml` | Local development setup (MongoDB included) |
| `docker-compose.prod.yml` | Production setup (MongoDB Atlas) |
| `backend/DOCKER.md` | Docker commands reference |

### Container Features

**Backend Container:**
- Python 3.14 slim base image
- Non-root user for security
- Health check endpoint
- Auto-restart on failure
- Port 8000 exposed

**MongoDB Container:**
- MongoDB 7 official image
- Persistent volumes for data
- Health check with mongosh
- Port 27017 exposed

**Mongo Express (Optional):**
- Web UI for MongoDB
- Only starts with `--profile dev` flag
- Basic auth (admin/admin123)
- Port 8081 exposed

### Environment Variables in Docker

Docker Compose uses environment variables defined in `docker-compose.yml`. For production, create `backend/.env`:

```bash
# Production MongoDB Atlas
MONGODB_URI=mongodb+srv://username:password@cluster.mongodb.net/
MONGODB_DATABASE=ayetasks

# Strong JWT secret
JWT_SECRET_KEY=<generate-secure-key>
JWT_ALGORITHM=HS256
JWT_EXPIRATION_MINUTES=10080

# Production CORS origins
CORS_ORIGINS=https://yourdomain.com,https://app.yourdomain.com
```

### Docker Volumes

Persistent data storage:

```yaml
volumes:
  mongodb_data:       # MongoDB database files
  mongodb_config:     # MongoDB configuration
```

To reset database, remove volumes:
```bash
docker-compose down -v
```

---

## Design Decisions

### 1. Everything is a Task

**Decision:** Single `Task` model for all hierarchy levels (categories, folders, items).

**Alternatives Considered:**
- Separate `Category` and `Task` models
- Polymorphic model with discriminator

**Rationale:**
- Simplifies data model
- Maximum flexibility for users
- Easier to implement infinite nesting
- Users can define their own semantics

### 2. Self-Referencing with ObjectId (Not Link)

**Decision:** `parent_id: Optional[PydanticObjectId]` stored as plain ObjectId.

**Alternatives Considered:**
- `parent_id: Optional[Link[Task]]` (Beanie Link type)
- Materialized path (store full ancestry)
- Nested sets (left/right values)

**Rationale:**
- Simple to understand and implement
- Easy to update (just change parent_id)
- Works well with flat query strategy
- No need for automatic dereferencing (fetched separately)

### 3. 25-Level Depth Limit

**Decision:** Maximum task nesting depth of 25 levels.

**Alternatives Considered:**
- Unlimited depth
- Lower limit (10-15 levels)

**Rationale:**
- Prevents infinite recursion bugs
- 25 levels is more than sufficient for practical use
- Protects against accidental circular references
- Can be adjusted via configuration

### 4. Flat Query + App-Level Tree Building

**Decision:** Fetch all user tasks in one query, build tree in Python.

**Alternatives Considered:**
- Recursive MongoDB `$graphLookup` aggregation
- Multiple queries (fetch parent, then children)
- Materialized path with string prefix matching

**Rationale:**
- **Performance**: Single query is fast for typical dataset sizes
- **Simplicity**: Easier to debug and maintain
- **Flexibility**: Easy to add filtering/sorting logic
- **O(n) Complexity**: Dict lookup makes tree building efficient
- **No N+1 Problem**: Avoids multiple round-trips to database

**Performance Analysis:**
```
User with 1,000 tasks:
- Database: 1 query (~50ms)
- Tree building: O(n) with dict lookup (~5ms)
- Total: ~55ms

vs. Recursive queries:
- Database: Up to 25 queries (depth) × ~50ms = ~1,250ms
```

### 5. Children Promotion on Delete

**Decision:** When deleting a task, promote children to parent's level.

**Alternatives Considered:**
- Cascade delete (delete children recursively)
- Orphan children (set parent_id to null)
- Block deletion if task has children

**Rationale:**
- **Preserves Data**: Users don't lose nested work
- **Flexible**: Users can reorganize after deletion
- **Intuitive**: Matches folder deletion in file systems
- **Recoverable**: Children remain accessible

Example:
```
Before:                After deleting "Semester 5":
University             University
└── Semester 5         └── Algorithms Class  ← Promoted
    └── Algorithms         └── Project 1
        └── Project 1
```

### 6. Polymorphic Due Dates with Discriminated Union

**Decision:** Single `due_date` field storing different structures based on `type`.

**Alternatives Considered:**
- Separate fields: `exact_date`, `scoped_date`, `recurring_date`
- String field with parsing logic
- Enum + separate config field

**Rationale:**
- **Type Safety**: Pydantic validates structure based on discriminator
- **Flexibility**: Easy to add new date types
- **Storage**: Efficient MongoDB document
- **API Clarity**: Clear JSON structure for clients

### 7. ISO Week Numbering

**Decision:** Use ISO 8601 week numbering (Monday-Sunday, week 1 has first Thursday).

**Alternatives Considered:**
- User's local timezone preferences
- Sunday-Saturday weeks
- Simple date ranges (7 days from now)

**Rationale:**
- **International Standard**: ISO 8601 is globally recognized
- **Consistency**: Same week definition across all users
- **Simplicity**: No timezone complexity in backend
- **Business Logic**: Aligns with most business calendars

### 8. Horizontal Authorization in Service Layer

**Decision:** All queries include `user_id` filter in service layer.

**Alternatives Considered:**
- Database-level row security
- Middleware filtering
- Trust endpoint layer

**Rationale:**
- **Security**: Impossible to forget authorization check
- **Single Point**: All logic in service layer
- **Testable**: Easy to verify in unit tests
- **Performance**: Index on `user_id` makes queries fast

### 9. JWT with Bearer Tokens

**Decision:** Stateless JWT tokens in Authorization header.

**Alternatives Considered:**
- Session-based auth with Redis
- OAuth2 with refresh tokens
- API keys

**Rationale:**
- **Stateless**: No server-side session storage
- **Scalable**: Works across multiple servers
- **Standard**: OAuth2 Bearer token standard
- **Mobile-Friendly**: Easy to implement in iOS/Android
- **Future**: Can add refresh tokens later

### 10. Clean Architecture with Service Layer

**Decision:** Separate endpoints, services, models, and schemas.

**Alternatives Considered:**
- Flat structure (all in endpoints)
- Domain-driven design with aggregates
- Vertical slice architecture

**Rationale:**
- **Testability**: Service layer can be tested without FastAPI
- **Reusability**: Services can be called from CLI, background jobs
- **Separation**: Business logic separate from HTTP concerns
- **Maintainability**: Clear boundaries between layers
- **Scalability**: Easy to split into microservices later

---

## Future Enhancements

### Phase 1: Core Features (Current)
✅ User authentication (JWT)  
✅ Task CRUD with infinite hierarchy  
✅ Polymorphic due dates  
✅ Horizontal authorization  
✅ Tree building and depth validation  

### Phase 2: Attachments (Next)
- [ ] AWS S3 integration
- [ ] File upload endpoints
- [ ] Attachment model with metadata
- [ ] File type validation
- [ ] Presigned URLs for secure access

### Phase 3: Advanced Features
- [ ] Task sharing and collaboration
- [ ] Subtask completion tracking (progress %)
- [ ] Task comments and activity log
- [ ] Due date notifications
- [ ] Task search with full-text indexing
- [ ] Bulk operations (move, archive, delete)

### Phase 4: Mobile Clients
- [ ] iOS app (Swift, SwiftUI)
- [ ] Android app (Kotlin, Compose)
- [ ] Offline support with sync
- [ ] Push notifications
- [ ] Widgets

### Phase 5: Web Client
- [ ] React/Next.js web app
- [ ] Drag-and-drop task organization
- [ ] Real-time collaboration
- [ ] Keyboard shortcuts
- [ ] Dark mode

### Phase 6: Enterprise Features
- [ ] Team workspaces
- [ ] Role-based access control
- [ ] Audit logs
- [ ] API rate limiting
- [ ] Webhook integrations
- [ ] Export to various formats

### Phase 7: Intelligence
- [ ] AI task suggestions
- [ ] Natural language date parsing
- [ ] Smart task prioritization
- [ ] Time estimation based on history
- [ ] Automatic categorization

---

## API Documentation URLs

Once the server is running:

- **Swagger UI**: http://localhost:8000/docs
- **ReDoc**: http://localhost:8000/redoc
- **OpenAPI JSON**: http://localhost:8000/openapi.json
- **Health Check**: http://localhost:8000/health

---

## Contributing

This is a personal project currently in development. Contribution guidelines will be added once the project reaches a stable state.

---

## License

MIT License - See LICENSE file for details.

---

## Contact

For questions or feedback about this project, please open an issue in the repository.

---

**Last Updated:** January 29, 2026  
**Documentation Version:** 1.0.0  
**Project Status:** Backend MVP Complete ✅
