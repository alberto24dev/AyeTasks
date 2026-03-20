"""
Polymorphic date type schemas for flexible task due dates.

Supports:
- NoDate: Task has no due date
- ExactDate: Task due at a specific datetime
- ScopedDate: Task due within a period (day, week, month) using ISO weeks
- RecurringDate: Task repeats on a schedule with optional offset configuration
"""

from datetime import datetime
from enum import Enum
from typing import Annotated, Any, Dict, Literal, Optional, Union

from pydantic import BaseModel, Field, field_serializer


class DateScope(str, Enum):
    """Scoped date period types using ISO standards."""
    DAY = "DAY"
    WEEK = "WEEK"  # ISO week (Monday-Sunday)
    MONTH = "MONTH"


class RecurrenceInterval(str, Enum):
    """Supported recurrence intervals."""
    DAILY = "DAILY"
    WEEKLY = "WEEKLY"
    BIWEEKLY = "BIWEEKLY"
    MONTHLY = "MONTHLY"
    QUARTERLY = "QUARTERLY"
    YEARLY = "YEARLY"


class NoDate(BaseModel):
    """
    No due date assigned to the task.
    
    Use when a task has no specific deadline.
    """
    type: Literal["none"] = "none"


class ExactDate(BaseModel):
    """
    Exact due date and time.
    
    Use when a task has a specific deadline.
    """
    type: Literal["exact"] = "exact"
    date: datetime = Field(..., description="Exact due date and time (UTC)")

    @field_serializer('date')
    def serialize_datetime(self, dt: datetime, _info) -> str:
        """Serialize datetime to ISO8601 format with timezone."""
        if dt.tzinfo is None:
            from datetime import timezone
            dt = dt.replace(tzinfo=timezone.utc)
        return dt.isoformat().replace('+00:00', 'Z')


class ScopedDate(BaseModel):
    """
    Scoped due date within a period.
    
    Use for fuzzy deadlines like "This Week" or "This Month".
    The scope is resolved relative to the reference_date (defaults to creation time).
    
    ISO week numbering is used:
    - Weeks start on Monday
    - Week 1 is the week containing the first Thursday of the year
    """
    type: Literal["scoped"] = "scoped"
    scope: DateScope = Field(..., description="Period type: DAY, WEEK, or MONTH")
    reference_date: Optional[datetime] = Field(
        None,
        description="Reference date for the scope. Defaults to task creation time.",
    )

    @field_serializer('reference_date')
    def serialize_datetime(self, dt: Optional[datetime], _info) -> Optional[str]:
        """Serialize datetime to ISO8601 format with timezone."""
        if dt is None:
            return None
        if dt.tzinfo is None:
            from datetime import timezone
            dt = dt.replace(tzinfo=timezone.utc)
        return dt.isoformat().replace('+00:00', 'Z')


class RecurringDate(BaseModel):
    """
    Recurring task schedule.
    
    Use for tasks that repeat on a regular schedule.
    The offset_config allows referencing data from previous periods
    (e.g., "Weekly report comparing to last week").
    """
    type: Literal["recurring"] = "recurring"
    interval: RecurrenceInterval = Field(..., description="How often the task repeats")
    start_date: datetime = Field(..., description="When the recurrence begins")
    end_date: Optional[datetime] = Field(
        None,
        description="When the recurrence ends (None = infinite)",
    )
    offset_config: Optional[Dict[str, Any]] = Field(
        None,
        description=(
            "Configuration for referencing previous period data. "
            "Example: {'compare_to': 'previous', 'periods_back': 1}"
        ),
    )

    @field_serializer('start_date', 'end_date')
    def serialize_datetime(self, dt: Optional[datetime], _info) -> Optional[str]:
        """Serialize datetime to ISO8601 format with timezone."""
        if dt is None:
            return None
        if dt.tzinfo is None:
            from datetime import timezone
            dt = dt.replace(tzinfo=timezone.utc)
        return dt.isoformat().replace('+00:00', 'Z')


# Discriminated union for all date types
# Pydantic uses the 'type' field to determine which model to use
DueDate = Annotated[
    Union[NoDate, ExactDate, ScopedDate, RecurringDate],
    Field(discriminator="type"),
]


# Default value for no due date
NO_DUE_DATE = NoDate()
