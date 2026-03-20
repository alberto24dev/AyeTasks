"""
Task service layer for business logic and data operations.

Implements:
- Horizontal authorization (all operations filter by user_id)
- Flat query + app-level tree building strategy
- Depth validation (max 25 levels)
- Children promotion on delete
- Cycle detection in parent chains
"""

from typing import Any, Dict, List, Optional, Set

from beanie import PydanticObjectId
from fastapi import HTTPException, status

from app.core.config import settings
from app.models.task import Task, TaskStatus
from app.models.user import User
from app.schemas.task import (
    TaskCreate,
    TaskListResponse,
    TaskResponse,
    TaskTreeNode,
    TaskTreeResponse,
    TaskUpdate,
)


class TaskService:
    """Service class for task operations with horizontal authorization."""

    @staticmethod
    def _get_user_id(user_ref: Any) -> str:
        """
        Safely extract user ID from Link or resolved User object.
        
        Handles both resolved User instances and unresolved Link objects.
        """
        if user_ref is None:
            return ""
        
        # If it's a resolved User object with an 'id' attribute
        if hasattr(user_ref, 'id') and not hasattr(user_ref, 'ref'):
            return str(user_ref.id)
        
        # If it's an unresolved Link object with a 'ref' attribute
        if hasattr(user_ref, 'ref') and hasattr(user_ref.ref, 'id'):
            return str(user_ref.ref.id)
        
        return ""

    @staticmethod
    def _task_to_response(task: Task, depth: int = 0) -> TaskResponse:
        """Convert a Task document to TaskResponse schema."""
        return TaskResponse(
            id=str(task.id),
            user_id=TaskService._get_user_id(task.user_id),
            parent_id=str(task.parent_id) if task.parent_id else None,
            title=task.title,
            description=task.description,
            color=task.color,
            tags=task.tags,
            status=task.status,
            created_at=task.created_at,
            start_date=task.start_date,
            due_date=task.due_date,
            updated_at=task.updated_at,
            depth=depth,
        )

    @staticmethod
    def _task_to_tree_node(task: Task, depth: int = 0) -> TaskTreeNode:
        """Convert a Task document to TaskTreeNode schema."""
        return TaskTreeNode(
            id=str(task.id),
            user_id=TaskService._get_user_id(task.user_id),
            parent_id=str(task.parent_id) if task.parent_id else None,
            title=task.title,
            description=task.description,
            color=task.color,
            tags=task.tags,
            status=task.status,
            created_at=task.created_at,
            start_date=task.start_date,
            due_date=task.due_date,
            updated_at=task.updated_at,
            depth=depth,
            children=[],
        )

    @staticmethod
    async def _get_all_user_tasks(user: User) -> List[Task]:
        """
        Fetch all tasks for a user in a single flat query.
        
        This is the core of the flat query strategy - we fetch everything
        once and build structures in application code.
        """
        return await Task.find(Task.user_id.id == user.id).to_list()

    @staticmethod
    async def _calculate_depth(
        task_id: Optional[PydanticObjectId],
        user: User,
        visited: Optional[Set[str]] = None,
    ) -> int:
        """
        Calculate the depth of a task by traversing up the parent chain.
        
        Also performs cycle detection to prevent infinite loops.
        
        Args:
            task_id: The task ID to calculate depth for.
            user: The user (for authorization).
            visited: Set of visited IDs for cycle detection.
            
        Returns:
            Depth level (0 = root).
            
        Raises:
            HTTPException: 400 if cycle detected or depth exceeds limit.
        """
        if task_id is None:
            return 0

        if visited is None:
            visited = set()

        depth = 0
        current_id = task_id

        while current_id is not None:
            str_id = str(current_id)

            # Cycle detection
            if str_id in visited:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Circular reference detected in task hierarchy",
                )
            visited.add(str_id)

            # Fetch parent task
            parent_task = await Task.find_one(
                Task.id == current_id,
                Task.user_id.id == user.id,
            )

            if parent_task is None:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail=f"Parent task {current_id} not found",
                )

            depth += 1
            current_id = parent_task.parent_id

            # Depth limit check
            if depth > settings.max_task_depth:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Maximum task depth of {settings.max_task_depth} levels exceeded",
                )

        return depth

    @staticmethod
    def _build_tree(tasks: List[Task]) -> List[TaskTreeNode]:
        """
        Build a tree structure from a flat list of tasks.
        
        Uses dict lookup for O(n) performance.
        
        Args:
            tasks: Flat list of all tasks.
            
        Returns:
            List of root-level TaskTreeNode with nested children.
        """
        # Create lookup dict and depth calculation
        task_lookup: Dict[str, TaskTreeNode] = {}
        parent_lookup: Dict[str, str] = {}

        # First pass: create all nodes and build parent lookup
        for task in tasks:
            task_id = str(task.id)
            parent_id = str(task.parent_id) if task.parent_id else None
            
            task_lookup[task_id] = TaskService._task_to_tree_node(task)
            parent_lookup[task_id] = parent_id

        # Calculate depths
        def get_depth(task_id: str, cache: Dict[str, int]) -> int:
            if task_id in cache:
                return cache[task_id]
            
            parent_id = parent_lookup.get(task_id)
            if parent_id is None or parent_id not in task_lookup:
                cache[task_id] = 0
                return 0
            
            depth = get_depth(parent_id, cache) + 1
            cache[task_id] = depth
            return depth

        depth_cache: Dict[str, int] = {}
        for task_id in task_lookup:
            task_lookup[task_id].depth = get_depth(task_id, depth_cache)

        # Second pass: build tree by assigning children to parents
        root_nodes: List[TaskTreeNode] = []

        for task_id, node in task_lookup.items():
            parent_id = parent_lookup.get(task_id)
            
            if parent_id is None or parent_id not in task_lookup:
                # Root level task
                root_nodes.append(node)
            else:
                # Add to parent's children
                task_lookup[parent_id].children.append(node)

        # Sort root nodes and children by created_at
        def sort_nodes(nodes: List[TaskTreeNode]) -> None:
            nodes.sort(key=lambda n: n.created_at)
            for node in nodes:
                sort_nodes(node.children)

        sort_nodes(root_nodes)

        return root_nodes

    # ==================== CRUD Operations ====================

    async def create_task(self, user: User, data: TaskCreate) -> TaskResponse:
        """
        Create a new task for a user.
        
        Validates parent exists (if specified) and depth limit.
        """
        parent_id = None
        depth = 0

        if data.parent_id:
            parent_id = PydanticObjectId(data.parent_id)
            
            # Validate parent exists and belongs to user
            parent_task = await Task.find_one(
                Task.id == parent_id,
                Task.user_id.id == user.id,
            )
            
            if parent_task is None:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail="Parent task not found",
                )
            
            # Calculate depth and validate limit
            depth = await self._calculate_depth(parent_id, user) + 1
            
            if depth > settings.max_task_depth:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Maximum task depth of {settings.max_task_depth} levels exceeded",
                )

        # Create task document
        task = Task(
            user_id=user,
            parent_id=parent_id,
            title=data.title,
            description=data.description,
            color=data.color,
            tags=data.tags,
            status=data.status,
            start_date=data.start_date,
            due_date=data.due_date.model_dump(),
        )

        await task.insert()

        return self._task_to_response(task, depth)

    async def get_task(self, user: User, task_id: str) -> TaskResponse:
        """Get a single task by ID (with horizontal authorization)."""
        task = await Task.find_one(
            Task.id == PydanticObjectId(task_id),
            Task.user_id.id == user.id,
        )

        if task is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Task not found",
            )

        # Calculate depth for response
        depth = await self._calculate_depth(task.parent_id, user) + (1 if task.parent_id else 0)

        return self._task_to_response(task, depth)

    async def list_tasks(
        self,
        user: User,
        status_filter: Optional[TaskStatus] = None,
        tags_filter: Optional[List[str]] = None,
    ) -> TaskListResponse:
        """
        List all tasks for a user (flat list).
        
        Optionally filter by status and/or tags.
        """
        query_conditions = [Task.user_id.id == user.id]

        if status_filter:
            query_conditions.append(Task.status == status_filter)

        if tags_filter:
            # Tasks containing any of the specified tags
            query_conditions.append(Task.tags.in_(tags_filter))

        tasks = await Task.find(*query_conditions).to_list()

        # Calculate depths
        all_tasks = await self._get_all_user_tasks(user)
        depth_map = self._calculate_depths_from_list(all_tasks)

        responses = [
            self._task_to_response(task, depth_map.get(str(task.id), 0))
            for task in tasks
        ]

        return TaskListResponse(tasks=responses, total_count=len(responses))

    @staticmethod
    def _calculate_depths_from_list(tasks: List[Task]) -> Dict[str, int]:
        """Calculate depths for all tasks from a flat list."""
        parent_lookup: Dict[str, Optional[str]] = {}
        for task in tasks:
            parent_lookup[str(task.id)] = str(task.parent_id) if task.parent_id else None

        depth_cache: Dict[str, int] = {}

        def get_depth(task_id: str) -> int:
            if task_id in depth_cache:
                return depth_cache[task_id]
            
            parent_id = parent_lookup.get(task_id)
            if parent_id is None:
                depth_cache[task_id] = 0
                return 0
            
            depth = get_depth(parent_id) + 1
            depth_cache[task_id] = depth
            return depth

        for task_id in parent_lookup:
            get_depth(task_id)

        return depth_cache

    async def get_task_tree(self, user: User) -> TaskTreeResponse:
        """
        Get the full task hierarchy tree for a user.
        
        Uses flat query + app-level tree building strategy.
        """
        tasks = await self._get_all_user_tasks(user)
        tree = self._build_tree(tasks)

        return TaskTreeResponse(tasks=tree, total_count=len(tasks))

    async def update_task(
        self,
        user: User,
        task_id: str,
        data: TaskUpdate,
    ) -> TaskResponse:
        """
        Update an existing task.
        
        Validates new parent (if changing) and depth limit.
        """
        task = await Task.find_one(
            Task.id == PydanticObjectId(task_id),
            Task.user_id.id == user.id,
        )

        if task is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Task not found",
            )

        # Handle parent change
        if data.parent_id is not None:
            if data.parent_id == "":
                # Move to root level
                task.parent_id = None
            else:
                new_parent_id = PydanticObjectId(data.parent_id)
                
                # Prevent setting self as parent
                if new_parent_id == task.id:
                    raise HTTPException(
                        status_code=status.HTTP_400_BAD_REQUEST,
                        detail="A task cannot be its own parent",
                    )
                
                # Validate new parent exists
                parent_task = await Task.find_one(
                    Task.id == new_parent_id,
                    Task.user_id.id == user.id,
                )
                
                if parent_task is None:
                    raise HTTPException(
                        status_code=status.HTTP_404_NOT_FOUND,
                        detail="New parent task not found",
                    )
                
                # Check for circular reference (new parent is descendant of this task)
                await self._check_circular_reference(task.id, new_parent_id, user)
                
                # Validate depth limit
                new_depth = await self._calculate_depth(new_parent_id, user) + 1
                subtree_depth = await self._get_subtree_max_depth(task.id, user)
                
                if new_depth + subtree_depth > settings.max_task_depth:
                    raise HTTPException(
                        status_code=status.HTTP_400_BAD_REQUEST,
                        detail=f"Maximum task depth of {settings.max_task_depth} levels exceeded",
                    )
                
                task.parent_id = new_parent_id

        # Update other fields
        if data.title is not None:
            task.title = data.title
        if data.description is not None:
            task.description = data.description
        if data.color is not None:
            task.color = data.color
        if data.tags is not None:
            task.tags = data.tags
        if data.status is not None:
            task.status = data.status
        if data.start_date is not None:
            task.start_date = data.start_date
        if data.due_date is not None:
            task.due_date = data.due_date.model_dump()

        task.update_timestamp()
        await task.save()

        depth = await self._calculate_depth(task.parent_id, user) + (1 if task.parent_id else 0)
        return self._task_to_response(task, depth)

    async def _check_circular_reference(
        self,
        task_id: PydanticObjectId,
        new_parent_id: PydanticObjectId,
        user: User,
    ) -> None:
        """
        Check if setting new_parent_id would create a circular reference.
        
        A circular reference occurs if new_parent_id is a descendant of task_id.
        """
        # Get all descendants of task_id
        descendants = await self._get_all_descendants(task_id, user)
        
        if str(new_parent_id) in descendants:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Cannot move task under its own descendant (circular reference)",
            )

    async def _get_all_descendants(
        self,
        task_id: PydanticObjectId,
        user: User,
    ) -> Set[str]:
        """Get all descendant task IDs."""
        descendants: Set[str] = set()
        
        children = await Task.find(
            Task.parent_id == task_id,
            Task.user_id.id == user.id,
        ).to_list()
        
        for child in children:
            descendants.add(str(child.id))
            child_descendants = await self._get_all_descendants(child.id, user)
            descendants.update(child_descendants)
        
        return descendants

    async def _get_subtree_max_depth(
        self,
        task_id: PydanticObjectId,
        user: User,
    ) -> int:
        """Get the maximum depth of the subtree rooted at task_id."""
        descendants = await self._get_all_descendants(task_id, user)
        
        if not descendants:
            return 0
        
        # Fetch all descendants
        all_tasks = await self._get_all_user_tasks(user)
        
        # Build parent lookup for descendants only
        parent_lookup: Dict[str, Optional[str]] = {str(task_id): None}
        for task in all_tasks:
            if str(task.id) in descendants:
                parent_lookup[str(task.id)] = str(task.parent_id) if task.parent_id else None
        
        # Calculate relative depths from task_id
        max_depth = 0
        
        def get_relative_depth(tid: str) -> int:
            if tid == str(task_id):
                return 0
            parent = parent_lookup.get(tid)
            if parent is None or parent not in parent_lookup:
                return 0
            return get_relative_depth(parent) + 1
        
        for descendant_id in descendants:
            depth = get_relative_depth(descendant_id)
            max_depth = max(max_depth, depth)
        
        return max_depth

    async def delete_task(self, user: User, task_id: str) -> Dict[str, Any]:
        """
        Delete a task and promote its children to the parent level.
        
        Children's parent_id is set to the deleted task's parent_id,
        effectively moving them up one level in the hierarchy.
        """
        task = await Task.find_one(
            Task.id == PydanticObjectId(task_id),
            Task.user_id.id == user.id,
        )

        if task is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Task not found",
            )

        # Find all direct children
        children = await Task.find(
            Task.parent_id == task.id,
            Task.user_id.id == user.id,
        ).to_list()

        # Promote children to parent's level
        promoted_count = 0
        for child in children:
            child.parent_id = task.parent_id  # Could be None (root level)
            child.update_timestamp()
            await child.save()
            promoted_count += 1

        # Delete the task
        await task.delete()

        return {
            "message": "Task deleted successfully",
            "deleted_task_id": task_id,
            "promoted_children_count": promoted_count,
        }


# Export singleton instance
task_service = TaskService()
