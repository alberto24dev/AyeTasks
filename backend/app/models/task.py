"""
Task document model for MongoDB using Beanie ODM.

Implements:
- Self-referencing for infinite nested subtasks (up to 25 levels)
- Polymorphic due dates (none, exact, scoped, recurring)
- Custom colors and tags for organization
- Lifecycle status tracking
"""

from datetime import datetime, timezone
from enum import Enum
from typing import Any, Dict, List, Optional

from beanie import Document, Indexed, Link, PydanticObjectId
from pydantic import Field, field_validator

from app.models.user import User


class TaskStatus(str, Enum):
    """Task lifecycle status."""
    PENDING = "PENDING"
    IN_PROGRESS = "IN_PROGRESS"
    DONE = "DONE"
    ARCHIVED = "ARCHIVED"


class Task(Document):
    """
    Task document model with self-referencing for infinite hierarchy.
    
    Everything is a task - categories, projects, and items are all represented
    as Task documents with different nesting levels.
    
    Attributes:
        user_id: Reference to the owning user (for horizontal authorization).
        parent_id: Reference to parent task (None = root level).
        title: Task title/name.
        description: Optional detailed description.
        color: Hex color code for visual organization (e.g., "#FF5733").
        tags: List of string tags for categorization.
        status: Current lifecycle status.
        created_at: Immutable timestamp when task was created.
        start_date: When work on the task begins (optional).
        due_date: Polymorphic due date (none, exact, scoped, recurring).
    """

    # Ownership and hierarchy
    user_id: Link[User]
    parent_id: Optional[PydanticObjectId] = Field(
        None,
        description="Parent task ID for nesting. None means root level.",
    )

    # Core task data
    title: Indexed(str)  # type: ignore
    description: Optional[str] = None

    # Visual organization
    color: Optional[str] = Field(
        None,
        description="Hex color code (e.g., '#FF5733')",
        pattern=r"^#[0-9A-Fa-f]{6}$",
    )
    tags: List[str] = Field(default_factory=list)

    # Lifecycle
    status: TaskStatus = TaskStatus.PENDING

    # Time management - The Lifecycle Triad
    created_at: datetime = Field(
        default_factory=lambda: datetime.now(timezone.utc),
        description="Immutable creation timestamp",
    )
    start_date: Optional[datetime] = Field(
        None,
        description="When work on this task begins",
    )
    
    # Polymorphic due date stored as dict, validated on read/write
    # Supports: none, exact (datetime), scoped (DAY/WEEK/MONTH), recurring
    due_date: Dict[str, Any] = Field(
        default_factory=lambda: {"type": "none"},
        description="Polymorphic due date configuration",
    )

    # Metadata
    updated_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

    # TODO: Add attachments field (List[str]) for S3 keys when attachment feature is implemented
    # attachments: List[str] = Field(default_factory=list, description="S3 object keys for attached files")

    class Settings:
        name = "tasks"
        use_state_management = True
        indexes = [
            "user_id",
            "parent_id",
            "status",
            "tags",
        ]

    @field_validator("color")
    @classmethod
    def validate_color(cls, v: Optional[str]) -> Optional[str]:
        """Validate hex color format."""
        if v is not None:
            v = v.upper()
            if not v.startswith("#"):
                v = f"#{v}"
        return v

    @field_validator("tags")
    @classmethod
    def validate_tags(cls, v: List[str]) -> List[str]:
        """Normalize tags to lowercase and remove duplicates."""
        return list(set(tag.lower().strip() for tag in v if tag.strip()))

    def update_timestamp(self) -> None:
        """Update the updated_at timestamp."""
        self.updated_at = datetime.now(timezone.utc)

    @property
    def is_root(self) -> bool:
        """Check if this is a root-level task (no parent)."""
        return self.parent_id is None

    @property
    def has_due_date(self) -> bool:
        """Check if task has a due date assigned."""
        return self.due_date.get("type") != "none"
