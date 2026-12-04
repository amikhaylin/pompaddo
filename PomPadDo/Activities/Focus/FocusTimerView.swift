//
//  FocusTimerView.swift
//  PomPadDoMac
//
//  Created by Andrey Mikhaylin on 30.04.2024.
//

import SwiftUI
import SwiftData
import CloudStorage

struct FocusTimerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(Refresher.self) var refresher
    @Environment(FocusTimer.self) var timer
    @Environment(FocusTask.self) var focusTask
    
    @CloudStorage("timerWorkSession") private var timerWorkSession: Double = UserDefaults.standard.value(forKey: "timerWorkSession") as? Double ?? 1500.0
    @CloudStorage("timerBreakSession") private var timerBreakSession: Double = UserDefaults.standard.value(forKey: "timerBreakSession") as? Double ?? 300.0
    @CloudStorage("timerLongBreakSession") private var timerLongBreakSession: Double = UserDefaults.standard.value(forKey: "timerLongBreakSession") as? Double ?? 1200.0
    @CloudStorage("timerWorkSessionsCount") private var timerWorkSessionsCount: Double = UserDefaults.standard.value(forKey: "timerWorkSessionsCount") as? Double ?? 4.0
    
    @Binding var timerCount: String
    @Binding var focusMode: FocusTimerMode
    
    @State private var viewMode = 0
    @State private var textToInbox = ""
    @State private var showingSaveSessionAlert: Bool = false
    
    var body: some View {
        VStack {
            TextField("Add task to Inbox", text: $textToInbox)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    let task = Todo(name: textToInbox)
                    modelContext.insert(task)
                    textToInbox = ""
                }
            
            HStack {
                Picker("", selection: $viewMode) {
                    ForEach(0...1, id: \.self) { mode in
                        HStack {
                            switch mode {
                            case 0:
                                Text("Today tasks")
                            case 1:
                                Text("Focus Timer")
                            default:
                                EmptyView()
                            }
                        }
                        .tag(mode as Int)
                    }
                }.pickerStyle(.segmented)
             
                Button {
                    refresher.refresh.toggle()
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                }
            }
                
            if viewMode == 0 {
                // MARK: Task list
                FocusTasksView(viewMode: $viewMode)
                    .id(refresher.refresh)
                    .environment(timer)
                    .environment(focusTask)
            } else {
                ZStack {
                    VStack {
                        // MARK: Focus timer
                        if let task = focusTask.task {
                            HStack {
                                TaskRowView(task: task)
                                    .modifier(FocusTaskRowModifier(task: task, viewMode: $viewMode))
                                
                                Button {
                                    focusTask.task = nil
                                } label: {
                                    Image(systemName: "xmark.square")
                                }
                            }
                        }
                        
                        Spacer()
                        
                        // start
                        if timer.state == .idle {
                            Button {
                                timer.start()
                            } label: {
                                Label("Start", systemImage: "play.fill")
                            }
                        }
                        // resume
                        if timer.state == .paused {
                            Button {
                                timer.resume()
                            } label: {
                                Label("Resume", systemImage: "play.fill")
                            }
                        }
                        // pause
                        if timer.state == .running {
                            Button {
                                timer.pause()
                            } label: {
                                Label("Pause", systemImage: "pause.fill")
                            }
                        }
                        // reset / stop
                        if timer.state == .running || timer.state == .paused {
                            if timer.mode == .pause || timer.mode == .longbreak {
                                Button {
                                    timer.reset()
                                    timer.skip()
                                    timer.start()
                                } label: {
                                    Label("Skip", systemImage: "forward.fill")
                                }
                            } else {
                                Button {
                                    if focusTask.task != nil {
                                        timer.pause()
                                        showingSaveSessionAlert.toggle()
                                    } else {
                                        timer.reset()
                                    }
                                } label: {
                                    Label("Stop", systemImage: "stop.fill")
                                }
                                .popover(isPresented: $showingSaveSessionAlert, attachmentAnchor: .point(.top)) {
                                    VStack {
                                        Text("Save the current session to a task")
                                        
                                        HStack {
                                            Button("No") {
                                                showingSaveSessionAlert.toggle()
                                                timer.reset()
                                            }
                                            
                                            Button("Yes") {
                                                showingSaveSessionAlert.toggle()
                                                if let task = focusTask.task {
                                                    task.tomatoesCount += 1
                                                    task.focusStats += timer.previousSessionPassed
                                                }
                                                timer.reset()
                                            }
                                        }
                                    }
                                    .padding(10)
                                    .presentationCompactAdaptation(.popover)
                                }
                            }
                        }
                    }
                    VStack {
                        Spacer()
                        ZStack {
                            CircularProgressView(progress: CGFloat(timer.fractionPassed),
                                                 color: timer.mode == .work ? .red : .green,
                                                 lineWidth: 5)
                            .frame(width: 200, height: 200)
                            
                            VStack {
                                Text("\(timer.secondsLeftString)")
                                    .font(.system(size: 50, weight: .semibold, design: .rounded))
                                
                                Text("\(timer.mode.title)")
                                    .font(.system(size: 24, weight: .light, design: .rounded))
                                    .foregroundStyle(timer.mode == .work ? Color.red : Color.green)
                            }
                        }
                        Spacer()
                    }
                }
            }
        }
        .onAppear {
            timer.setDurations(workInSeconds: timerWorkSession,
                               breakInSeconds: timerBreakSession,
                               longBreakInSeconds: timerLongBreakSession,
                               workSessionsCount: Int(timerWorkSessionsCount))
        }
        .onChange(of: timerWorkSession, { _, _ in
            timer.setDurations(workInSeconds: timerWorkSession,
                               breakInSeconds: timerBreakSession,
                               longBreakInSeconds: timerLongBreakSession,
                               workSessionsCount: Int(timerWorkSessionsCount))
        })
        .onChange(of: timerBreakSession, { _, _ in
            timer.setDurations(workInSeconds: timerWorkSession,
                               breakInSeconds: timerBreakSession,
                               longBreakInSeconds: timerLongBreakSession,
                               workSessionsCount: Int(timerWorkSessionsCount))
        })
        .onChange(of: timerLongBreakSession, { _, _ in
            timer.setDurations(workInSeconds: timerWorkSession,
                               breakInSeconds: timerBreakSession,
                               longBreakInSeconds: timerLongBreakSession,
                               workSessionsCount: Int(timerWorkSessionsCount))
        })
        .onChange(of: timerWorkSessionsCount, { _, _ in
            timer.setDurations(workInSeconds: timerWorkSession,
                               breakInSeconds: timerBreakSession,
                               longBreakInSeconds: timerLongBreakSession,
                               workSessionsCount: Int(timerWorkSessionsCount))
        })
        .padding()
        .frame(width: 400, height: 420)
    }
    
    @MainActor init(context: ModelContext,
                    timerCount: Binding<String>,
                    focusMode: Binding<FocusTimerMode>) {
        self._timerCount = timerCount
        self._focusMode = focusMode
    }
}

#Preview {
    @Previewable @State var focusMode: FocusTimerMode = .work
    @Previewable @State var timerString: String = "$$$$"
    @Previewable @State var timer = FocusTimer(workInSeconds: 1500,
                                                     breakInSeconds: 300,
                                                     longBreakInSeconds: 1200,
                                                     workSessionsCount: 4)
                              
    @Previewable @State var focusTask = FocusTask()
    let previewer = try? Previewer()
    
    FocusTimerView(context: previewer!.container.mainContext,
                          timerCount: $timerString,
                          focusMode: $focusMode)
        .environment(timer)
        .environment(focusTask)
        .modelContainer(previewer!.container)
}
