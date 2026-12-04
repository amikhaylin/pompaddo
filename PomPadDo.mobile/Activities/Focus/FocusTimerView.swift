//
//  FocusTimerView.swift
//  PomPadDoMac
//
//  Created by Andrey Mikhaylin on 30.04.2024.
//

import SwiftUI
import SwiftData

struct FocusTimerView: View {
    @Binding var focusMode: FocusTimerMode
    @Environment(FocusTimer.self) var timer
    @Environment(FocusTask.self) var focusTask
    
    @Query(filter: TasksQuery.predicateTodayActive()) var tasksTodayActive: [Todo]
    
    @AppStorage("focus-timer-tab") private var viewMode = 0
    @State private var showingSaveSessionAlert: Bool = false
    
    var body: some View {
        VStack {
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
            
            if viewMode == 0 {
                // MARK: Task list
                FocusTasksView(viewMode: $viewMode)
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
                            .padding(10)
                        }
                        
                        Spacer()
                        
                        // start
                        if timer.state == .idle {
                            Button {
                                timer.start()
                            } label: {
                                Label("Start", systemImage: "play.fill")
                            }
                            .padding()
                            .accessibility(identifier: "StartTimerButton")
                            .buttonStyle(.glass)
                        }
                        // resume
                        if timer.state == .paused {
                            Button {
                                timer.resume()
                            } label: {
                                Label("Resume", systemImage: "play.fill")
                            }
                            .padding()
                            .accessibility(identifier: "ResumeTimerButton")
                            .buttonStyle(.glass)
                        }
                        // pause
                        if timer.state == .running {
                            Button {
                                timer.pause()
                            } label: {
                                Label("Pause", systemImage: "pause.fill")
                            }
                            .padding()
                            .accessibility(identifier: "PauseTimerButton")
                            .buttonStyle(.glass)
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
                                .padding()
                                .accessibility(identifier: "SkipTimerButton")
                                .buttonStyle(.glass)
                            } else {
                                Button {
                                    if focusTask.task != nil {
                                        timer.pause()
                                        showingSaveSessionAlert.toggle()
                                    } else {
                                        timer.reset()
                                        if timer.mode == .pause || timer.mode == .longbreak {
                                            timer.skip()
                                        }
                                    }
                                } label: {
                                    Label("Stop", systemImage: "stop.fill")
                                }
                                .padding()
                                .accessibility(identifier: "StopTimerButton")
                                .buttonStyle(.glass)
                                .popover(isPresented: $showingSaveSessionAlert, attachmentAnchor: .point(.top)) {
                                    VStack {
                                        Text("Save the current session to a task")
                                        
                                        HStack {
                                            Button("No") {
                                                showingSaveSessionAlert.toggle()
                                                timer.reset()
                                                if timer.mode == .pause || timer.mode == .longbreak {
                                                    timer.skip()
                                                }
                                            }
                                            .buttonStyle(.glass)
                                            
                                            Button("Yes") {
                                                showingSaveSessionAlert.toggle()
                                                if let task = focusTask.task {
                                                    task.tomatoesCount += 1
                                                    task.focusStats += timer.previousSessionPassed
                                                }
                                                timer.reset()
                                                if timer.mode == .pause || timer.mode == .longbreak {
                                                    timer.skip()
                                                }
                                            }
                                            .buttonStyle(.glass)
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
    }
}

#Preview {
    @Previewable @State var focusMode: FocusTimerMode = .work
    @Previewable @State var timer = FocusTimer(workInSeconds: 1500,
                                                     breakInSeconds: 300,
                                                     longBreakInSeconds: 1200,
                                                     workSessionsCount: 4)
    @Previewable @State var focusTask = FocusTask()
    let previewer = try? Previewer()
    
    FocusTimerView(focusMode: $focusMode)
        .environment(timer)
        .environment(focusTask)
        .modelContainer(previewer!.container)
}
