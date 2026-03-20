"""
Task endpoints with horizontal authorization.

All operations are scoped to the authenticated user.
"""

from typing import Any, Dict, List, Optional

from fastapi import APIRouter, Query, status

from app.core.deps import CurrentUser
from app.models.task import TaskStatus
from app.schemas.task import (
    TaskCreate,
    TaskListResponse,
    TaskResponse,
    TaskTreeResponse,
    TaskUpdate,
)
from app.services.task_service import task_service

router = APIRouter(prefix="/tasks", tags=["Tasks"])


@router.post(
    "",
    response_model=TaskResponse,
    response_model_by_alias=True,
    status_code=status.HTTP_201_CREATED,
    summary="Create a new task",
    description="Create a new task. Optionally specify parent_id for nesting (max 25 levels).",
)
async def create_task(
    data: TaskCreate,
    current_user: CurrentUser,
) -> TaskResponse:
    """
    Create a new task.
    
    - Validates parent_id exists and belongs to user
    - Validates depth limit (max 25 levels)
    - Supports polymorphic due dates (none, exact, scoped, recurring)
    """
    print(f"🔵 [CREATE TASK] User: {current_user.email}, Data: {data.model_dump()}")
    result = await task_service.create_task(current_user, data)
    print(f"✅ [CREATE TASK RESPONSE] {result.model_dump(by_alias=True)}")
    return result


@router.get(
    "",
    response_model=TaskListResponse,
    response_model_by_alias=True,
    summary="List all tasks (flat)",
    description="Get a flat list of all tasks for the authenticated user.",
)
async def list_tasks(
    current_user: CurrentUser,
    status_filter: Optional[TaskStatus] = Query(
        None,
        alias="status",
        description="Filter by task status",
    ),
    tags: Optional[List[str]] = Query(
        None,
        description="Filter by tags (tasks containing any of the specified tags)",
    ),
) -> TaskListResponse:
    """
    List all tasks as a flat list.
    
    - Filtered by authenticated user (horizontal authorization)
    - Optional status filter
    - Optional tags filter
    """
    print(f"🔵 [LIST TASKS] User: {current_user.email}, Status: {status_filter}, Tags: {tags}")
    result = await task_service.list_tasks(
        current_user,
        status_filter=status_filter,
        tags_filter=tags,
    )
    print(f"✅ [LIST TASKS RESPONSE] Count: {result.total_count}")
    return result


@router.get(
    "/tree",
    response_model=TaskTreeResponse,
    response_model_by_alias=True,
    summary="Get task hierarchy tree",
    description="Get the full task hierarchy as a nested tree structure.",
)
async def get_task_tree(
    current_user: CurrentUser,
) -> TaskTreeResponse:
    """
    Get tasks as a hierarchical tree.
    
    - Uses flat query + app-level tree building
    - Returns root-level tasks with nested children
    - Includes depth level for each task
    """
    print(f"🔵 [GET TREE] User: {current_user.email}")
    result = await task_service.get_task_tree(current_user)
    print(f"✅ [GET TREE RESPONSE] Count: {result.total_count}, Root tasks: {len(result.tasks)}")
    return result


@router.get(
    "/{task_id}",
    response_model=TaskResponse,
    response_model_by_alias=True,
    summary="Get task by ID",
    description="Get a specific task by its ID.",
)
async def get_task(
    task_id: str,
    current_user: CurrentUser,
) -> TaskResponse:
    """
    Get a single task.
    
    - Validates task exists and belongs to user
    - Returns task with calculated depth
    """
    return await task_service.get_task(current_user, task_id)


@router.put(
    "/{task_id}",
    response_model=TaskResponse,
    response_model_by_alias=True,
    summary="Update task",
    description="Update an existing task. Can change parent to move in hierarchy.",
)
async def update_task(
    task_id: str,
    data: TaskUpdate,
    current_user: CurrentUser,
) -> TaskResponse:
    """
    Update a task.
    
    - Validates task exists and belongs to user
    - Can change parent_id to move task in hierarchy
    - Validates no circular references
    - Validates depth limit on parent change
    """
    return await task_service.update_task(current_user, task_id, data)


@router.delete(
    "/{task_id}",
    summary="Delete task",
    description="Delete a task. Children are promoted to the parent's level.",
)
async def delete_task(
    task_id: str,
    current_user: CurrentUser,
) -> Dict[str, Any]:
    """
    Delete a task with children promotion.
    
    - Validates task exists and belongs to user
    - Promotes all direct children to parent's level
    - Returns count of promoted children
    """
    return await task_service.delete_task(current_user, task_id)
