"""
MongoDB async connection setup using Motor and Beanie ODM.
"""

from beanie import init_beanie
from motor.motor_asyncio import AsyncIOMotorClient

from app.core.config import settings
from app.models.task import Task
from app.models.user import User

# MongoDB client instance
client: AsyncIOMotorClient = None  # type: ignore


async def connect_db() -> None:
    """
    Initialize MongoDB connection and Beanie ODM.
    
    Called on application startup.
    """
    global client
    
    client = AsyncIOMotorClient(settings.mongodb_uri)
    
    # Initialize Beanie with document models
    await init_beanie(
        database=client[settings.mongodb_database],
        document_models=[
            User,
            Task,
        ],
    )
    
    print(f"✅ Connected to MongoDB: {settings.mongodb_database}")


async def close_db() -> None:
    """
    Close MongoDB connection.
    
    Called on application shutdown.
    """
    global client
    
    if client is not None:
        client.close()
        print("❌ Disconnected from MongoDB")


def get_database():
    """Get the database instance."""
    return client[settings.mongodb_database]
