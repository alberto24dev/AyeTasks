# AyeTasks iOS App

> Native iOS client for the AyeTasks task management system.

## Status

✅ **In Development** — Core features implemented and functional.

## Tech Stack

- **Language**: Swift 5.9+
- **UI Framework**: SwiftUI
- **Minimum iOS**: iOS 17.0
- **Architecture**: MVVM + Repository pattern
- **Auth persistence**: Keychain (`KeychainService`)
- **Networking**: `URLSession` + `async/await` (`NetworkService`)

## Project Structure

```
AyeTasks/
├── AyeTasksApp.swift          # App entry point, auth state routing
├── ContentView.swift
├── Models/
│   ├── Task.swift
│   ├── TaskStatus.swift
│   ├── TaskTreeNode.swift
│   ├── DueDate.swift
│   └── User.swift
├── ViewModels/
│   ├── AuthViewModel.swift
│   ├── TaskListViewModel.swift
│   └── TaskTreeViewModel.swift
├── Views/
│   ├── Auth/
│   │   └── LoginView.swift
│   ├── Tasks/
│   │   ├── TaskListView.swift
│   │   ├── TaskTreeView.swift
│   │   ├── TaskDetailView.swift
│   │   ├── TaskEditView.swift
│   │   └── CalendarView.swift
│   └── Components/
│       ├── TaskCell.swift
│       ├── TaskTreeNodeView.swift
│       ├── CalendarDayCell.swift
│       ├── CalendarTaskRow.swift
│       ├── DueDatePicker.swift
│       ├── FilterView.swift
│       └── ParentSelectorView.swift
├── Repository/
│   ├── AuthRepository.swift
│   └── TaskRepository.swift
├── Services/
│   ├── NetworkService.swift
│   ├── KeychainService.swift
│   └── RecurringTaskInstanceService.swift
└── Utilities/
    ├── Color+Extensions.swift
    └── DateUtils.swift
```

## Features Implemented

- JWT authentication with Keychain persistence
- Task list and tree hierarchy views
- Task detail, create, and edit flows
- Calendar view with task scheduling
- Due date picker (exact date, scoped periods, recurring)
- Parent task selector
- Filter view
- Recurring task instance handling

## Getting Started

1. Open `AyeTasks/AyeTasks.xcodeproj` in Xcode
2. Ensure the backend is running (`docker-compose up -d` from the repo root)
3. Set the API base URL in `NetworkService.swift`
4. Build and run on simulator or device (iOS 17.0+)
