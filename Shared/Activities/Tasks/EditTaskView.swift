//
//  EditTaskView.swift
//  PomPadDoMac
//
//  Created by Andrey Mikhaylin on 18.02.2024.
//
// swiftlint:disable type_body_length

import SwiftUI
import SwiftData
import EventKit
import CloudStorage

struct EditTaskView: View {
    @Bindable var task: Todo
    @State private var dueDate = Date()
    @State private var showingDatePicker = false
    @CloudStorage("estimateFactor") private var estimateFactor: Double = UserDefaults.standard.value(forKey: "estimateFactor") as? Double ?? 1.7
    @State private var alertDate = Date()
    @State private var showingReminderDatePicker = false
    @State private var estimateExplanation = false
    @State private var addCalendarEvent = false
    @State private var eventStartDate = Date()
    @State private var eventEndDate = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
    @State private var showingDeadline = false
    @State private var deadlineDate = Date()
    
    var body: some View {
        Form {
            Section {
                TextField("Name", text: $task.name, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .accessibility(identifier: "EditTaskName")
            }
            
            Section("Due date") {
                if showingDatePicker {
                    Group {
                        DatePicker("Due Date",
                                   selection: $dueDate,
                                   displayedComponents: .date)
                        .onChange(of: dueDate, { _, newValue in
                            if showingDatePicker {
                                task.setDueDate(dueDate: newValue)
                            }
                        })
                        
                        Button {
                            task.setDueDate(dueDate: Calendar.current.startOfDay(for: Date()))
                        } label: {
                            Label("Today", systemImage: "calendar")
                        }
                        
                        Button {
                            task.setDueDate(dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: Date())))
                        } label: {
                            Label("Tomorrow", systemImage: "sunrise")
                        }
                        
                        Button {
                            task.nextWeek()
                        } label: {
                            Label("Next week", systemImage: "calendar.badge.clock")
                        }
                        
                        Button {
                            task.setDueDate(dueDate: nil)
                            showingDatePicker = false
                        } label: {
                            Label("Clear due date", systemImage: "clear")
                        }
                    }
                } else {
                    Button {
                        withAnimation {
                            showingDatePicker.toggle()
                            task.setDueDate(dueDate: Calendar.current.startOfDay(for: dueDate))
                        }
                    } label: {
                        Label("Set due Date", systemImage: "calendar")
                    }
                }
                
                if showingDeadline {
                    Group {
                        DatePicker("Deadline Date",
                                   selection: $deadlineDate,
                                   displayedComponents: .date)
                        .onChange(of: deadlineDate, { _, newValue in
                            if showingDeadline {
                                task.deadline = newValue
                            }
                        })
                        
                        Button {
                            task.deadline = nil
                            showingDeadline = false
                        } label: {
                            Label("Clear deadline", systemImage: "clear")
                        }
                    }
                } else {
                    Button {
                        withAnimation {
                            showingDeadline.toggle()
                            task.deadline = Calendar.current.startOfDay(for: deadlineDate)
                        }
                    } label: {
                        Label("Set Deadline", systemImage: "calendar.badge.exclamationmark")
                    }
                }
                
                Picker("Repeat", selection: $task.repeation) {
                    ForEach(RepeationMode.allCases, id: \.self) { mode in
                        Text(mode.localizedString()).tag(mode as RepeationMode?)
                    }
                }
                .accessibility(identifier: "EditTaskRepeation")
                
                if task.repeation == .custom {
                    HStack {
                        Picker("Repead every", selection: $task.customRepeatValue) {
                            ForEach(1...30, id: \.self) { units in
                                Text("\(units)")
                                    .tag(units)
                            }
                        }
                        Picker("", selection: $task.customRepeatType) {
                            ForEach(CustomRepeationType.allCases, id: \.self) { reptype in
                                Text(reptype.localizedString()).tag(reptype as CustomRepeationType?)
                            }
                        }
                    }
                }
                
                if task.repeation == .weekdays {
                    WeekdayPicker(selection: $task.selectedWeekdays)
                        .padding(.vertical, 4)
                }
            }
            
            Section("Reminder") {
                if showingReminderDatePicker {
                    Group {
                        DatePicker("Reminder",
                                   selection: $alertDate)
                        
                        if task.alertDate == nil {
                            Button {
                                NotificationManager.removeRequest(identifier: task.uid)
                                task.alertDate = alertDate
                                NotificationManager.setTaskNotification(task: task)
                            } label: {
                                Label("Apply reminder", systemImage: "checkmark.square")
                            }
                        } else {
                            Button {
                                task.alertDate = nil
                                NotificationManager.removeRequest(identifier: task.uid)
                                showingReminderDatePicker = false
                            } label: {
                                Label("Clear reminder", systemImage: "clear")
                            }
                        }
                    }
                } else {
                    Button {
                        withAnimation {
                            showingReminderDatePicker.toggle()
                            if let reminder = task.dueDate {
                                alertDate = reminder
                            } else {
                                alertDate = Date()
                            }
                        }
                    } label: {
                        Label("Set Reminder", systemImage: "bell")
                    }
                }
            }
            
            Section("Calendar") {
                if addCalendarEvent {
                    Group {
                        Text("Event Start Date")
                        DatePicker("", selection: $eventStartDate)
                        
                        Text("Event End Date")
                        DatePicker("", selection: $eventEndDate)
                        
                        Button {
                            CalendarManager.addToCalendar(title: task.name, eventStartDate: eventStartDate, eventEndDate: eventEndDate)
                        } label: {
                            Label("Apply event", systemImage: "checkmark.square")
                        }
                    }
                } else {
                    Button {
                        withAnimation {
                            addCalendarEvent.toggle()
                        }
                    } label: {
                        Label("Add to Calendar", systemImage: "calendar.badge.plus")
                    }
                }
            }
            
            Section {
                
                Picker("Priority", selection: $task.priority) {
                    ForEach(0...3, id: \.self) { priority in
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
                        .tag(priority as Int)
                    }
                }.pickerStyle(.segmented)
                
                if task.hasEstimate {
                    Picker("Clarity", selection: $task.clarity) {
                        ForEach(0...3, id: \.self) { clarity in
                            HStack {
                                switch clarity {
                                case 1:
                                    Text("Clear")
                                case 2:
                                    Text("Half clear")
                                case 3:
                                    Text("Not clear")
                                default:
                                    Text("None")
                                }
                            }
                            .tag(clarity as Int)
                        }
                    }.pickerStyle(.segmented)
                    
                    Picker("Base hours", selection: $task.baseTimeHours) {
                        ForEach(1...100, id: \.self) { hours in
                            Text("\(hours)")
                                .tag(hours)
                        }
                    }
                    
                    HStack {
                        Text("Estimate is \(task.sumEstimates(estimateFactor)) hours")
                        
                        Button {
                            task.hasEstimate = false
                        } label: {
                            Image(systemName: "xmark.square")
                        }
                    }
                    
                    Button {
                        estimateExplanation.toggle()
                    } label: {
                        Text(estimateExplanation ? "Hide explanation" : "Show explanation")
                    }
                    if estimateExplanation {
                        Text("""
                        The estimate is calculated using the formula:
                        (base hours * priority factor * clarity factor) * estimate factor

                        base hours - estimated number of hours
                        priority factor - high (1), medium (1.5), low (2)
                        clarity factor - clear (1), half clear (1.5), not clear (2)
                        estimate factor - 1.7 by default, can be changed in settings
                        """)
                        .font(.caption2)
                    }
                } else {
                    Button {
                        withAnimation {
                            task.hasEstimate = true
                        }
                    } label: {
                        Label("Estimate", systemImage: "hourglass")
                    }
                }
            }
             
            Section {
                HStack {
                    TextField("Link", text: $task.link)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.URL)
                    if let url = URL(string: task.link) {
                        Link(destination: url,
                             label: {
                            Image(systemName: "link")
                        })
                    }
                }
            }
            
            Section("Focus stats") {
                HStack {
                    Text("Focused for ")
                    Image("tomato")
                    Text("\(task.tomatoesCount)")
                    Image(systemName: "stopwatch")
                    Text(TimeInterval(task.focusStats).hoursMinutes)
                }
                
                HStack {
                    let totalFocused = task.getTotalFocus()
                    Text("Total focused ")
                    Image("tomato")
                    Text("\(totalFocused)")
                    Image(systemName: "stopwatch")
                    Text(task.getTotalFocusTime().hoursMinutes)
                }
            }
            
            Section("Note") {
                
                TextEditor(text: $task.note)
                    .background(Color.primary.colorInvert())
                    .clipShape(.rect(cornerRadius: 5))
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(.black, lineWidth: 1 / 3)
                            .opacity(0.3)
                    )
                    .frame(minHeight: 200)
            }
        }
        .onChange(of: task.dueDate) { _, _ in
            setPicker()
        }
        .onChange(of: task.deadline, { _, _ in
            setPicker()
        })
        .onChange(of: task.alertDate, { _, _ in
            setPicker()
        })
        .onAppear(perform: {
            setPicker()
        })
        .task {
            let hasAlert = await NotificationManager.checkTaskHasRequest(taskId: task.uid, hasAlertDate: task.alertDate != nil)
            if let reminder = task.alertDate, reminder < Date() && !hasAlert {
                task.alertDate = nil
                showingReminderDatePicker = false
            }
        }
    }
    
    func setPicker() {
        if let date = task.dueDate {
            dueDate = date
            showingDatePicker = true
        } else {
            dueDate = Date.now
            showingDatePicker = false
        }
        
        if let date = task.deadline {
            deadlineDate = date
            showingDeadline = true
        } else {
            deadlineDate = Date.now
            showingDeadline = false
        }
        
        if let date = task.alertDate {
            alertDate = date
            showingReminderDatePicker = true
        } else {
            alertDate = Date()
            showingReminderDatePicker = false
        }
    }
}

#Preview {
    let previewer = try? Previewer()
    
    EditTaskView(task: previewer!.task)
        .modelContainer(previewer!.container)
}

extension TimeInterval {
    var hoursMinutes: String {
        let totalMinutes = Int(self) / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        return "\(hours)h \(minutes)m "
    }
}

struct WeekdayPicker: View {
    @Binding var selection: [Int]

    private var orderedWeekdays: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { ((first - 1 + $0) % 7) + 1 }
    }

    var body: some View {
        let calendar = Calendar.current
        HStack(spacing: 6) {
            ForEach(orderedWeekdays, id: \.self) { weekday in
                let isOn = selection.contains(weekday)
                Button {
                    if isOn {
                        selection.removeAll { $0 == weekday }
                    } else {
                        selection.append(weekday)
                        selection.sort()
                    }
                } label: {
                    Text(calendar.veryShortWeekdaySymbols[weekday - 1])
                        .font(.caption.bold())
                        .frame(width: 32, height: 32)
                        .background(isOn ? Color.accentColor : Color.secondary.opacity(0.15))
                        .foregroundStyle(isOn ? Color.white : Color.primary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(calendar.weekdaySymbols[weekday - 1])
            }
        }
    }
}
// swiftlint:enable type_body_length
