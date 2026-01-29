# AyeTasks

> "Divide and Conquer" - A flexible, blank-canvas task management system where users define their own hierarchy.

## Project Philosophy

AyeTasks is built on the principle that **everything is a task**. Users can create infinite nested hierarchies to organize their work, whether it's Academic, Financial, Personal, or any custom structure they design.

### Example Hierarchy
```
University
└── Semester 5
    └── Algorithms Class
        └── Project 1
            └── Backend
                └── API Design
```

## Monorepo Structure

```
AyeTasks/
├── backend/          # FastAPI Python backend
├── ios/              # iOS Swift application (future)
├── android/          # Android Kotlin application (future)
└── web/              # Web React application (future)
```

## Key Features

- **Infinite Task Hierarchy**: Tree structure with up to 25 levels of nesting
- **Flexible Time Management**: 
  - No due date
  - Exact date/time
  - Scoped periods (This Day, This Week, This Month)
  - Recurring tasks with offset configuration
- **Customization**: Colors (hex codes) and tagging system
- **Lifecycle Tracking**: Status management (Pending, In Progress, Done, Archived)

## Tech Stack

### Backend
- **Language**: Python 3.14
- **Framework**: FastAPI
- **Database**: MongoDB Atlas (Async with Beanie ODM)
- **Authentication**: JWT tokens
- **Future**: AWS S3 for attachments

## Getting Started

### Quick Start with Docker (Recommended)

```bash
# Start all services (backend + MongoDB)
docker-compose up -d

# View API documentation
open http://localhost:8000/docs

# View logs
docker-compose logs -f backend

# Stop services
docker-compose down
```

### Backend Setup (Local Development)

```bash
cd backend
python -m venv .venv
source .venv/bin/activate  # On macOS/Linux
pip install -r requirements.txt
cp .env.example .env
# Edit .env with your configuration
uvicorn main:app --reload
```

## API Documentation

Once the backend is running, visit:
- Swagger UI: `http://localhost:8000/docs`
- ReDoc: `http://localhost:8000/redoc`

## License

MIT License - See LICENSE file for details.
