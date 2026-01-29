"""
User document model for MongoDB using Beanie ODM.
"""

from datetime import datetime, timezone
from typing import Optional

from beanie import Document, Indexed
from pydantic import EmailStr, Field


class User(Document):
    """
    User document model.
    
    Attributes:
        email: Unique email address for the user.
        hashed_password: Bcrypt hashed password.
        full_name: Optional display name.
        is_active: Whether the user account is active.
        created_at: Timestamp when user was created (immutable).
        updated_at: Timestamp of last update.
    """

    email: Indexed(EmailStr, unique=True)  # type: ignore
    hashed_password: str
    full_name: Optional[str] = None
    is_active: bool = True
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    updated_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

    class Settings:
        name = "users"
        use_state_management = True

    def update_timestamp(self) -> None:
        """Update the updated_at timestamp."""
        self.updated_at = datetime.now(timezone.utc)
