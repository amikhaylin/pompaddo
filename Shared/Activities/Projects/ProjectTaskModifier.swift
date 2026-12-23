//
//  ProjectTaskModifier.swift
//  PomPadDoiOS
//
//  Created by Andrey Mikhaylin on 11.06.2024.
//
// swiftlint:disable function_body_length
// swiftlint:disable cyclomatic_complexity
// swiftlint:disable type_body_length
// swiftlint:disable file_length

import SwiftUI
import SwiftData
import CloudStorage

struct ProjectTaskModifier: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @Environment(Refresher.self) var refresher
    @Environment(InspectorToggler.self) var showInspector
    @EnvironmentObject var selectedTasks: SelectedTasks
    @Environment(FocusTimer.self) var timer
    @Environment(FocusTask.self) var focusTask
    @Bindable var task: Todo
    @Binding var selectedTasksSet: Set<Todo>
    @Bindable var project: Project
    @Query var projects: [Project]
    @Query var groups: [ProjectGroup]
    @Binding var tasks: [Todo]
    @State private var showAddSubtask = false
    @State private var renameTask: Todo?
    @CloudStorage("timerSaveUnifinished") private var timerSaveUnfinished: Bool = false
    @CloudStorage("timerSaveStats") private var timerSaveStats: Bool = false
    
    func body(content: Content) -> some View {
        content
            .draggable(task)
            .dropDestination(for: Todo.self) { tasks, _ in
                // Attach dropped task as subtask
                for dropTask in tasks where dropTask != task {
                    dropTask.disconnectFromAll()
                    dropTask.project = nil
                    dropTask.status = nil
                    dropTask.parentTask = task
                    dropTask.reconnect()
                }
                return true
            }
            .contextMenu {
                Button {
                    if !task.completed {
                        if let focus = focusTask.task, task == focus {
                            timer.pause()
                            if timerSaveUnfinished && timer.mode == .work {
                                focus.tomatoesCount += 1
                            }
                            if timerSaveStats && timer.mode == .work {
                                focus.focusStats += timer.previousSessionPassed
                            }
                            timer.reset()
                            if timer.mode == .pause || timer.mode == .longbreak {
                                timer.skip()
                            }
                            focusTask.task = nil
                        }
                        task.complete(modelContext: modelContext)
                    } else {
                        task.reactivate()
                    }
                } label: {
                    Label(task.completed ? "Incomplete" : "Complete", systemImage: task.completed ? "square" : "checkmark.square.fill")
                }
                
                Button {
                    if selectedTasksSet.count > 0 {
                        for task in selectedTasksSet {
                            task.setDueDate(dueDate: nil)
                        }
                    } else {
                        task.setDueDate(dueDate: nil)
                    }
                } label: {
                    Image(systemName: "xmark.square")
                    Text("Clear due date")
                }
                
                Button {
                    if selectedTasksSet.count > 0 {
                        for task in selectedTasksSet {
                            task.setDueDate(dueDate: Calendar.current.startOfDay(for: Date()))
                        }
                    } else {
                        task.setDueDate(dueDate: Calendar.current.startOfDay(for: Date()))
                    }
                } label: {
                    Image(systemName: "calendar")
                    Text("Today")
                }
                
                Button {
                    if selectedTasksSet.count > 0 {
                        for task in selectedTasksSet {
                            task.setDueDate(dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: Date())))
                        }
                    } else {
                        task.setDueDate(dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: Date())))
                    }
                } label: {
                    Image(systemName: "sunrise")
                    Text("Tomorrow")
                }
                
                Button {
                    if selectedTasksSet.count > 0 {
                        for task in selectedTasksSet {
                            task.nextWeek()
                        }
                    } else {
                        task.nextWeek()
                    }
                } label: {
                    Image(systemName: "calendar.badge.clock")
                    Text("Next week")
                }
                
                if task.repeation != .none {
                    Button {
                        if selectedTasksSet.count > 0 {
                            for task in selectedTasksSet {
                                task.skip()
                            }
                        } else {
                            task.skip()
                        }
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                        Text("Skip")
                    }
                }
                Divider()
                
                if let focus = focusTask.task, focus == task {
                    Button {
                        timer.pause()
                        if timerSaveUnfinished && timer.mode == .work {
                            focus.tomatoesCount += 1
                        }
                        if timerSaveStats && timer.mode == .work {
                            focus.focusStats += timer.previousSessionPassed
                        }

                        timer.reset()
                        if timer.mode == .pause || timer.mode == .longbreak {
                            timer.skip()
                        }
                        focusTask.task = nil
                    } label: {
                        Image(systemName: "stop.fill")
                        Text("Stop focus")
                    }
                } else {
                    Button {
                        focusTask.task = task
                        if timer.state == .idle {
                            timer.reset()
                            timer.start()
                        } else if timer.state == .paused {
                            timer.resume()
                        }
                    } label: {
                        Image(systemName: "play.fill")
                        Text("Start focus")
                    }
                }
                
                Divider()
                
                Menu {
                    Button {
                        CalendarManager.addToCalendar(title: task.name, eventStartDate: Date.now, eventEndDate: Date.now, isAllDay: true)
                    } label: {
                        Image(systemName: "calendar.badge.plus")
                        Text("for Today")
                    }
                    
                    Button {
                        if let dueDate = task.dueDate {
                            CalendarManager.addToCalendar(title: task.name, eventStartDate: dueDate, eventEndDate: dueDate, isAllDay: true)
                        } else {
                            CalendarManager.addToCalendar(title: task.name, eventStartDate: Date.now, eventEndDate: Date.now, isAllDay: true)
                        }
                    } label: {
                        Image(systemName: "calendar.badge.plus")
                        Text("for Due Date")
                    }
                } label: {
                    Image(systemName: "calendar.badge.plus")
                    Text("Add to Calendar")
                }
                
                Divider()
                
                Menu {
                    ForEach(0...3, id: \.self) { priority in
                        Button {
                            if selectedTasksSet.count > 0 {
                                for task in selectedTasksSet {
                                    task.priority = priority
                                }
                            } else {
                                task.priority = priority
                            }
                        } label: {
                            HStack {
                                switch priority {
                                case 3:
                                    Text("High")
                                case 2:
                                    Text("Medium")
                                case 1:
                                    Text("Low")
                                default:
                                    Text("None")
                                }
                            }
                        }
                        .tag(priority as Int)
                    }
                } label: {
                    Image(systemName: "flag")
                    Text("Priority")
                }
                
                Divider()
                
                Button {
                    showAddSubtask.toggle()
                } label: {
                    Image(systemName: "plus")
                    Text("Add subtask")
                }
                
                NavigationLink {
                    SubtasksListView(list: .constant(.projects),
                                     title: task.name,
                                     mainTask: task)
                    .refreshable {
                        refresher.refresh.toggle()
                    }
                    .environment(showInspector)
                    .environmentObject(selectedTasks)
                } label: {
                    Image(systemName: "arrow.right")
                    Text("Open subtasks")
                }
                
                if task.parentTask != nil {
                    Button {
                        task.disconnectFromParentTask()
                        task.parentTask = nil
                    } label: {
                        Text("Extract subtask")
                    }
                }
                
                Divider()
                
                if let url = URL(string: task.link) {
                    Link(destination: url,
                         label: {
                        Image(systemName: "link")
                        Text("Open link")
                    })
                }
                
                Divider()
                
                Button {
                    if selectedTasksSet.count > 0 {
                        for task in selectedTasksSet {
                            task.disconnectFromAll()
                            task.project = nil
                            task.status = nil
                            if let index = tasks.firstIndex(of: task) {
                                tasks.remove(at: index)
                            }
                        }
                        
                        showInspector.show = false
                        selectedTasksSet.removeAll()
                    } else {
                        task.disconnectFromAll()
                        task.project = nil
                        task.status = nil
                        if let index = tasks.firstIndex(of: task) {
                            tasks.remove(at: index)
                        }
                    }
                } label: {
                    Image(systemName: "tray.fill")
                    Text("Move to Inbox")
                }
                
                Menu {
                    ForEach(projects.filter({ $0.group == nil }).sorted(by: ProjectsQuery.defaultSorting)) { project in
                        let assignProject: () -> Void = {
                            if selectedTasksSet.count > 0 {
                                for task in selectedTasksSet {
                                    task.project = project
                                    task.status = project.getDefaultStatus()
                                    project.tasks?.append(task)
                                    if project != self.project {
                                        if let index = tasks.firstIndex(of: task) {
                                            tasks.remove(at: index)
                                        }
                                    }
                                }
                                
                                showInspector.show = false
                                selectedTasksSet.removeAll()
                            } else {
                                task.project = project
                                task.status = project.getDefaultStatus()
                                project.tasks?.append(task)
                                if project != self.project {
                                    if let index = tasks.firstIndex(of: task) {
                                        tasks.remove(at: index)
                                    }
                                }
                            }
                        }
                        Button(action: assignProject) {
                            Text(project.name)
                        }
                    }
                    
                    ForEach(groups.filter({ $0.projects?.count ?? 0 > 0 }).sorted(by: { $0.order < $1.order })) { group in
                        Menu {
                            ForEach(projects.filter({ $0.group == group }).sorted(by: ProjectsQuery.defaultSorting)) { project in
                                let assignProject: () -> Void = {
                                    if selectedTasksSet.count > 0 {
                                        for task in selectedTasksSet {
                                            task.project = project
                                            task.status = project.getDefaultStatus()
                                            project.tasks?.append(task)
                                            if project != self.project {
                                                if let index = tasks.firstIndex(of: task) {
                                                    tasks.remove(at: index)
                                                }
                                            }
                                        }
                                        
                                        showInspector.show = false
                                        selectedTasksSet.removeAll()
                                    } else {
                                        task.project = project
                                        task.status = project.getDefaultStatus()
                                        project.tasks?.append(task)
                                        if project != self.project {
                                            if let index = tasks.firstIndex(of: task) {
                                                tasks.remove(at: index)
                                            }
                                        }
                                    }
                                }
                                Button(action: assignProject) {
                                    Text(project.name)
                                }
                            }
                        } label: {
                            Text(group.name)
                        }
                    }
                } label: {
                    Text("Move task to project")
                }
                
                if project.getStatuses().count > 0 {
                    Menu {
                        ForEach(project.getStatuses().sorted(by: { $0.order < $1.order })) { status in
                            Button {
                                if selectedTasksSet.count > 0 {
                                    for task in selectedTasksSet {
                                        task.moveToStatus(status: status,
                                                          project: project,
                                                          context: modelContext,
                                                          focusTask: focusTask,
                                                          timer: timer,
                                                          timerSaveUnfinished: timerSaveUnfinished,
                                                          timerSaveStats: timerSaveStats)
                                    }
                                } else {
                                    task.moveToStatus(status: status,
                                                      project: project,
                                                      context: modelContext,
                                                      focusTask: focusTask,
                                                      timer: timer,
                                                      timerSaveUnfinished: timerSaveUnfinished,
                                                      timerSaveStats: timerSaveStats)
                                }
                            } label: {
                                Text(status.name)
                            }
                            .accessibility(identifier: "\(status.name)ContextMenuButton")
                        }
                    } label: {
                        Text("Move to status")
                    }
                }
                
                Divider()
                
                Button {
                    renameTask = task
                } label: {
                    Text("Rename task")
                }
                
                Button {
                    let newTask = task.copy(modelContext: modelContext)
                    modelContext.insert(newTask)
                    newTask.reconnect()
                    
                    tasks.append(newTask)
                } label: {
                    Image(systemName: "doc.on.doc")
                    Text("Duplicate task")
                }
                
                Button {
                    if selectedTasksSet.count > 0 {
                        for task in selectedTasksSet {
                            if let focus = focusTask.task, task == focus {
                                focusTask.task = nil
                            }
                            
                            TasksQuery.deleteTask(task: task)
                            if let index = tasks.firstIndex(of: task) {
                                tasks.remove(at: index)
                            }
                        }
                        
                        showInspector.show = false
                        selectedTasksSet.removeAll()
                    } else {
                        if let focus = focusTask.task, task == focus {
                            focusTask.task = nil
                        }

                        TasksQuery.deleteTask(task: task)
                        if let index = tasks.firstIndex(of: task) {
                            tasks.remove(at: index)
                        }
                    }
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(Color.red)
                    Text("Delete task")
                }
            }
            #if os(macOS)
            .sheet(isPresented: $showAddSubtask) {
                NewTaskView(isVisible: self.$showAddSubtask, list: .inbox, project: nil, mainTask: task)
            }
            .sheet(item: $renameTask, onDismiss: {
                renameTask = nil
            }, content: { editTask in
                EditTaskNameView(task: editTask)
                    .presentationDetents([.height(200)])
            })
            #else
            .sheet(isPresented: $showAddSubtask, content: {
                NewTaskView(isVisible: self.$showAddSubtask, list: .inbox, project: nil, mainTask: task)
                    .presentationDetents([.height(220)])
                    .presentationDragIndicator(.visible)
            })
            .sheet(item: $renameTask, onDismiss: {
                renameTask = nil
            }, content: { editTask in
                EditTaskNameView(task: editTask)
                    .presentationDetents([.height(140)])
                    .presentationDragIndicator(.visible)
            })
            #endif
    }
}
// swiftlint:enable function_body_length
// swiftlint:enable cyclomatic_complexity
// swiftlint:enable type_body_length
// swiftlint:enable file_length
