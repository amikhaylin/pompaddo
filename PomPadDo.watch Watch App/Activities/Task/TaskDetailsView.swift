//
//  TaskDetailsView.swift
//  PomPadDoWatch Watch App
//
//  Created by Andrey Mikhaylin on 25.06.2024.
//
// swiftlint:disable type_body_length

import SwiftUI
import SwiftData
import WidgetKit
import CloudStorage

struct TaskDetailsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.presentationMode) var presentationMode
    @Environment(Refresher.self) var refresher
    @Environment(FocusTimer.self) var timer
    @Environment(FocusTask.self) var focusTask
    @Bindable var task: Todo
    @Binding var list: SideBarItem?
    @CloudStorage("timerSaveUnifinished") private var timerSaveUnfinished: Bool = false
    @CloudStorage("timerSaveStats") private var timerSaveStats: Bool = false
    
    var body: some View {
        ScrollView(.vertical) {
            Text(task.name)
            
            if let project = task.project {
                if let status = task.status, project.showStatus {
                    Text("\(project.name)→\(status.name)")
                        .foregroundStyle(Color.gray)
                        .font(.caption)
                } else {
                    Text("\(project.name)")
                        .foregroundStyle(Color.gray)
                        .font(.caption)
                }
            }
            
            if let deadlineDate = task.deadline {
                HStack {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .foregroundStyle(Color.gray)
                    if Calendar.current.isDateInToday(deadlineDate) {
                        Text("Today")
                            .foregroundStyle(Color.yellow)
                            .font(.caption)
                    } else if Calendar.current.isDateInTomorrow(deadlineDate) {
                        Text("Tomorrow")
                            .foregroundStyle(Color.yellow)
                            .font(.caption)
                    } else if Calendar.current.isDateInYesterday(deadlineDate) {
                        Text("Yesterday")
                            .foregroundStyle(Color.red)
                            .font(.caption)
                    } else {
                        Text(deadlineDate, style: .date)
                            .foregroundStyle(deadlineDate < Calendar.current.startOfDay(for: Date()) ? Color.red : Color.green)
                            .font(.caption)
                    }
                }
            }
            
            if let deletionDate = task.deletionDate {
                HStack {
                    Image(systemName: "trash")
                        .foregroundStyle(Color.gray)
                    Text(deletionDate, style: .date)
                }
            }
            
            HStack {
                if let subtasksCount = task.subtasks?.filter({ $0.deletionDate == nil }).count,
                   subtasksCount > 0,
                   let finished = task.subtasks?.filter({ $0.deletionDate == nil && $0.completed }) {
                    
                    CircularProgressView(progress: CGFloat(subtasksCount == finished.count ? 1.0 : 1.0 / Double(subtasksCount) * Double(finished.count)),
                                         color: .gray,
                                         lineWidth: 2)
                    .frame(width: 15, height: 15)
                    
                    Text("\(subtasksCount == finished.count ? 100 : (100 / subtasksCount) * finished.count) %")
                        .foregroundStyle(Color.gray)
                        .font(.caption)
                }

                if !task.link.isEmpty {
                    if URL(string: task.link) != nil {
                        Image(systemName: "link.circle.fill")
                    }
                }
                
                if task.tomatoesCount > 0 {
                    Image("tomato")
                        .foregroundStyle(Color.gray)
                    Text("\(task.tomatoesCount)")
                        .foregroundStyle(Color.gray)
                        .font(.caption)
                }
                
                if let dueDate = task.dueDate {
                    HStack {
                        if task.repeation != .none {
                            Image(systemName: "repeat")
                                .foregroundStyle(Color.gray)
                        }
                        if Calendar.current.isDateInToday(dueDate) {
                            Text("Today")
                                .foregroundStyle(Color.blue)
                                .font(.caption)
                        } else if Calendar.current.isDateInTomorrow(dueDate) {
                            Text("Tomorrow")
                                .foregroundStyle(Color.blue)
                                .font(.caption)
                        } else if Calendar.current.isDateInYesterday(dueDate) {
                            Text("Yesterday")
                                .foregroundStyle(Color.red)
                                .font(.caption)
                        } else {
                            Text(dueDate, style: .date)
                                .foregroundStyle(dueDate < Calendar.current.startOfDay(for: Date()) ? Color.red : Color.blue)
                                .font(.caption)
                        }
                    }
                }
            }
            
            if let completionDate = task.completionDate {
                HStack {
                    Text("/")
                    if Calendar.current.isDateInToday(completionDate) {
                        Text("Today")
                    } else if Calendar.current.isDateInTomorrow(completionDate) {
                        Text("Tomorrow")
                    } else if Calendar.current.isDateInYesterday(completionDate) {
                        Text("Yesterday")
                    } else {
                        HStack {
                            Text(completionDate, style: .date)
                        }
                    }
                }
                .foregroundStyle(Color.gray)
                .font(.caption)
            }
            
            if let list = list, list == .trash {
                Button {
                    TasksQuery.restoreTask(task: task)
                    WidgetCenter.shared.reloadAllTimelines()
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    Label("Undo delete", systemImage: "arrow.uturn.backward")
                }
            } else {
                Button {
                    if !task.completed {
                        if let focus = focusTask.task, task == focus {
                            focusTask.task = nil
                        }
                        
                        task.complete(modelContext: modelContext)
                    } else {
                        task.reactivate()
                    }
                    WidgetCenter.shared.reloadAllTimelines()
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    Label("Complete", systemImage: "checkmark.square")
                }
                
                if let focusedTask = focusTask.task, focusedTask == task {
                    Button {
                        timer.pause()
                        if timerSaveUnfinished && timer.mode == .work {
                            focusedTask.tomatoesCount += 1
                        }
                        if timerSaveStats && timer.mode == .work {
                            focusedTask.focusStats += timer.previousSessionPassed
                        }
                        timer.reset()
                        if timer.mode == .pause || timer.mode == .longbreak {
                            timer.skip()
                        }
                        focusTask.task = nil
                        presentationMode.wrappedValue.dismiss()
                        list = .focus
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
                        presentationMode.wrappedValue.dismiss()
                        list = .focus
                    } label: {
                        Image(systemName: "play.fill")
                        Text("Start focus")
                    }
                }
                
                Button {
                    task.setDueDate(dueDate: Calendar.current.startOfDay(for: Date()))
                    if let list = list, list == .tomorrow {
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    Label("Today", systemImage: "calendar")
                }
                
                Button {
                    task.setDueDate(dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: Date())))
                    if let list = list, list == .today {
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    Label("Tomorrow", systemImage: "sunrise")
                }
                
                Button {
                    task.nextWeek()
                    if let list = list, list == .today || list == .tomorrow {
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    HStack {
                        Image(systemName: "calendar.badge.clock")
                        Text("Next week")
                    }
                }
                
                Button {
                    task.setDueDate(dueDate: nil)
                    if let list = list, list == .today || list == .tomorrow {
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    Label("Clear due date", systemImage: "clear")
                }
                
                if task.repeation != .none {
                    Button {
                        task.skip()
                        
                        WidgetCenter.shared.reloadAllTimelines()
                        presentationMode.wrappedValue.dismiss()
                    } label: {
                        Label("Skip", systemImage: "arrow.uturn.forward")
                    }
                }
                
                NavigationLink {
                    SubtasksListView(list: $list,
                                     title: task.name,
                                     mainTask: task)
                } label: {
                    Label("Open subtasks", systemImage: "arrow.right")
                }
                
                if let parentTask = task.parentTask {
                    NavigationLink {
                        SubtasksListView(list: $list,
                                         title: parentTask.name,
                                         mainTask: parentTask)
                    } label: {
                        Label("Open parent task", systemImage: "arrow.left")
                    }
                }
            }
                
            Button {
                if let focus = focusTask.task, task == focus {
                    focusTask.task = nil
                }
                
                if let list = list, list == .trash {
                    TasksQuery.eraseTask(context: modelContext, task: task)
                } else {
                    TasksQuery.deleteTask(task: task)
                }
                WidgetCenter.shared.reloadAllTimelines()
                presentationMode.wrappedValue.dismiss()
            } label: {
                Label("Delete task", systemImage: "trash")
                    .foregroundStyle(Color.red)
            }
        }
    }
}

#Preview {
    @Previewable @State var refresher = Refresher()
    let previewer = try? Previewer()
    
    TaskDetailsView(task: previewer!.task, list: .constant(.today))
        .environment(refresher)
        .modelContainer(previewer!.container)
}
// swiftlint:enable type_body_length
