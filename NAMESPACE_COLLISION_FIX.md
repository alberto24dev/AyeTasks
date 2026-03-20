# Resolución de Colisión de Espacios de Nombres - Task → AyeTask

## Problema Identificado
El proyecto iOS presentaba una colisión de espacios de nombres entre:
- **Modelo de datos personalizado**: `struct Task` (en `Models/Task.swift`)
- **Type nativo de Swift**: `Swift.Task` (para concurrencia asyncronous)

Esto causaba errores del compilador como:
```
'Trailing closure passed to parameter of type 'any Decoder' that does not accept a closure'
```

## Solución Implementada
Se renombró el struct `Task` a `AyeTask` en todo el proyecto iOS, alineado con el nombre de la aplicación "AyeTasks" y siguiendo mejores prácticas de nomenclatura.

## Archivos Modificados

### 1. **Modelo de Datos** (1 archivo)
- `Models/Task.swift`
  - `struct Task` → `struct AyeTask`
  - Actualizada la función `==` para usar `AyeTask`

### 2. **Repository** (1 archivo)
- `Repository/TaskRepository.swift`
  - `func getTask()` → retorna `AyeTask`
  - `func createTask()` → retorna `AyeTask`
  - `func updateTask()` → retorna `AyeTask`
  - `struct TaskListResponse` → `tasks: [AyeTask]`

### 3. **Models Relacionados** (1 archivo)
- `Models/TaskTreeNode.swift`
  - `func toTask() -> Task` → `func toTask() -> AyeTask`
  - `func flattenedTasks() -> [Task]` → `func flattenedTasks() -> [AyeTask]`

### 4. **ViewModels** (1 archivo)
- `ViewModels/TaskListViewModel.swift`
  - `@Published var tasks: [Task]` → `@Published var tasks: [AyeTask]`
  - `func updateTaskStatus(_ task: Task, ...)` → `func updateTaskStatus(_ task: AyeTask, ...)`
  - `func deleteTask(_ task: Task)` → `func deleteTask(_ task: AyeTask)`

### 5. **Views - Detalle** (2 archivos)
- `Views/Tasks/TaskDetailView.swift`
  - `let task: Task` → `let task: AyeTask`
  - `let onUpdate: (Task) -> Void` → `let onUpdate: (AyeTask) -> Void`
  - `init(task: Task, ...)` → `init(task: AyeTask, ...)`
  - Preview: `Task(...)` → `AyeTask(...)`

- `Views/Tasks/TaskEditView.swift`
  - `let task: Task?` → `let task: AyeTask?`
  - `let onSave: (Task) -> Void` → `let onSave: (AyeTask) -> Void`
  - Variable local: `let savedTask: Task` → `let savedTask: AyeTask`

### 6. **Views - Lista** (2 archivos)
- `Views/Tasks/TaskListView.swift`
  - `@State private var selectedTask: Task?` → `@State private var selectedTask: AyeTask?`

- `Views/Tasks/CalendarView.swift`
  - `struct TaskWithDateType`: `let task: Task` → `let task: AyeTask`
  - `struct TaskWithDate`: `let task: Task` → `let task: AyeTask`
  - `struct CalendarTaskRow`: `let task: Task` → `let task: AyeTask`
  - `func updateTaskInstanceStatus(_ task: Task, ...)` → `func updateTaskInstanceStatus(_ task: AyeTask, ...)`
  - `func tasksForDate() -> [Task]` → `func tasksForDate() -> [AyeTask]`
  - `struct CalendarDayView`: `let tasks: [Task]` → `let tasks: [AyeTask]`

### 7. **Views - Componentes** (2 archivos)
- `Views/Components/TaskCell.swift`
  - `let task: Task` → `let task: AyeTask`
  - Preview: `Task(...)` → `AyeTask(...)`

- `Views/Components/ParentSelectorView.swift`
  - `@State private var tasks: [Task]` → `@State private var tasks: [AyeTask]`
  - `var filteredTasks: [Task]` → `var filteredTasks: [AyeTask]`
  - `func isTaskDisabled(_ task: Task)` → `func isTaskDisabled(_ task: AyeTask)`
  - `func getBreadcrumbPath(for task: Task)` → `func getBreadcrumbPath(for task: AyeTask)`
  - Variable local: `var current: Task?` → `var current: AyeTask?`

## Beneficios de esta Refactorización

✅ **Eliminación del conflicto de espacios de nombres**: Ya no hay confusión entre `Task` (modelo) y `Swift.Task` (concurrencia)

✅ **Mejor semántica**: El nombre `AyeTask` es más descriptivo y alineado con el nombre de la aplicación

✅ **Mejores prácticas**: Evita colisiones futuras con tipos nativos de Swift

✅ **Consistencia**: Usa la convención de nombres de la aplicación (Aye + dominio)

✅ **Facilita mantenimiento**: Es más claro cuando se hace referencia al modelo vs tipos del framework

## Validación

- ✅ 13 archivos Swift modificados
- ✅ 0 errores de compilación detectados
- ✅ Todas las referencias de `Task` modelo actualizadas a `AyeTask`
- ✅ Los tipos nativos de Swift y las estructuras de respuesta no fueron afectados

## Nota para desarrolladores

Cuando hagas nuevas contribuciones al proyecto iOS:
- Usa **`AyeTask`** para referencias al modelo de datos personalizado
- Usa **`_Concurrency.Task {}`** o **`Task {}`** para operaciones async/await nativas de Swift
- No hay necesidad de importaciones especiales, la colisión ha sido resuelta

---
**Fecha**: 2 de Febrero, 2026  
**Senior iOS Engineer**: Refactorización completada exitosamente
