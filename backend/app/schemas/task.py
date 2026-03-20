"""
Pydantic schemas for task CRUD operations.
"""

from datetime import datetime
from typing import Any, Dict, List, Optional

from pydantic import BaseModel, ConfigDict, Field, field_validator, field_serializer
from pydantic.alias_generators import to_camel

from app.models.task import TaskStatus
from app.schemas.date_types import DueDate, NoDate


class TaskCreate(BaseModel):
    """Schema for creating a new task."""

    title: str = Field(..., min_length=1, max_length=500)
    description: Optional[str] = Field(None, max_length=5000)
    parent_id: Optional[str] = Field(
        None,
        description="Parent task ID for nesting. Omit for root-level tasks.",
    )
    color: Optional[str] = Field(
        None,
        pattern=r"^#?[0-9A-Fa-f]{6}$",
        description="Hex color code (e.g., '#FF5733' or 'FF5733')",
    )
    tags: List[str] = Field(default_factory=list, max_length=50)
    status: TaskStatus = TaskStatus.PENDING
    start_date: Optional[datetime] = None
    due_date: DueDate = Field(default_factory=NoDate)

    @field_validator("color")
    @classmethod
    def normalize_color(cls, v: Optional[str]) -> Optional[str]:
        """Ensure color has # prefix and is uppercase."""
        if v is not None:
            v = v.upper()
            if not v.startswith("#"):
                v = f"#{v}"
        return v


class TaskUpdate(BaseModel):
    """Schema for updating an existing task."""

    title: Optional[str] = Field(None, min_length=1, max_length=500)
    description: Optional[str] = Field(None, max_length=5000)
    parent_id: Optional[str] = Field(
        None,
        description="New parent task ID. Use empty string to move to root level.",
    )
    color: Optional[str] = Field(
        None,
        pattern=r"^#?[0-9A-Fa-f]{6}$",
    )
    tags: Optional[List[str]] = Field(None, max_length=50)
    status: Optional[TaskStatus] = None
    start_date: Optional[datetime] = None
    due_date: Optional[DueDate] = None

    @field_validator("color")
    @classmethod
    def normalize_color(cls, v: Optional[str]) -> Optional[str]:
        """Ensure color has # prefix and is uppercase."""
        if v is not None:
            v = v.upper()
            if not v.startswith("#"):
                v = f"#{v}"
        return v


class TaskResponse(BaseModel):
    """Schema for task response."""

    id: str
    user_id: str
    parent_id: Optional[str] = None
    title: str
    description: Optional[str] = None
    color: Optional[str] = None
    tags: List[str] = []
    status: TaskStatus
    created_at: datetime
    start_date: Optional[datetime] = None
    due_date: Dict[str, Any]
    updated_at: datetime
    depth: int = Field(0, description="Nesting depth level (0 = root)")

    model_config = ConfigDict(
        from_attributes=True,
        alias_generator=to_camel,
        populate_by_name=True,
        by_alias=True,
    )

    @field_serializer('created_at', 'updated_at', 'start_date')
    def serialize_datetime(self, dt: Optional[datetime], _info) -> Optional[str]:
        """Serialize datetime to ISO8601 format with timezone."""
        if dt is None:
            return None
        # Ensure timezone-aware datetime and format with 'Z' suffix for UTC
        if dt.tzinfo is None:
            from datetime import timezone
            dt = dt.replace(tzinfo=timezone.utc)
        return dt.isoformat().replace('+00:00', 'Z')


class TaskTreeNode(BaseModel):
    """Schema for a task node in the hierarchy tree."""

    id: str
    user_id: str
    parent_id: Optional[str] = None
    title: str
    description: Optional[str] = None
    color: Optional[str] = None
    tags: List[str] = []
    status: TaskStatus
    created_at: datetime
    start_date: Optional[datetime] = None
    due_date: Dict[str, Any]
    updated_at: datetime
    depth: int = 0
    children: List["TaskTreeNode"] = Field(default_factory=list)

    model_config = ConfigDict(
        from_attributes=True,
        alias_generator=to_camel,
        populate_by_name=True,
        by_alias=True,
    )

    @field_serializer('created_at', 'updated_at', 'start_date')
    def serialize_datetime(self, dt: Optional[datetime], _info) -> Optional[str]:
        """Serialize datetime to ISO8601 format with timezone."""
        if dt is None:
            return None
        # Ensure timezone-aware datetime and format with 'Z' suffix for UTC
        if dt.tzinfo is None:
            from datetime import timezone
            dt = dt.replace(tzinfo=timezone.utc)
        return dt.isoformat().replace('+00:00', 'Z')


# Enable forward reference for recursive type
TaskTreeNode.model_rebuild()


class TaskTreeResponse(BaseModel):
    """Schema for the full task tree response."""

    tasks: List[TaskTreeNode] = Field(
        ...,
        description="List of root-level tasks with nested children",
    )
    total_count: int = Field(..., description="Total number of tasks")


class TaskListResponse(BaseModel):
    """Schema for flat task list response."""

    tasks: List[TaskResponse]
    total_count: int
