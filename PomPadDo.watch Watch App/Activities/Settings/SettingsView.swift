//
//  SettingsView.swift
//  PomPadDo.watch Watch App
//
//  Created by Andrey Mikhaylin on 29.08.2025.
//

import SwiftUI
import CloudStorage

struct SettingsView: View {
    @CloudStorage("timerWorkSession") private var timerWorkSession: Double = UserDefaults.standard.value(forKey: "timerWorkSession") as? Double ?? 1500.0
    @CloudStorage("timerBreakSession") private var timerBreakSession: Double = UserDefaults.standard.value(forKey: "timerBreakSession") as? Double ?? 300.0
    @CloudStorage("timerLongBreakSession") private var timerLongBreakSession: Double = UserDefaults.standard.value(forKey: "timerLongBreakSession") as? Double ?? 1200.0
    @CloudStorage("timerWorkSessionsCount") private var timerWorkSessionsCount: Double = UserDefaults.standard.value(forKey: "timerWorkSessionsCount") as? Double ?? 4.0
    @CloudStorage("timerSaveUnifinished") private var timerSaveUnfinished: Bool = false
    @CloudStorage("timerSaveStats") private var timerSaveStats: Bool = false
    
    @AppStorage("showDeadlinesSection") var showDeadlinesSection: Bool = true
    @AppStorage("showAllSection") var showAllSection: Bool = true
    @AppStorage("showTomorrowSection") var showTomorrowSection: Bool = true
    @AppStorage("showTrashSection") var showTrashSection: Bool = true
    
    @CloudStorage("bujoCheckboxes") var bujoCheckboxes: Bool = false
    
    var body: some View {
        Form {
            Section("General") {
                Toggle("Show Deadlines section", isOn: $showDeadlinesSection)
                    .toggleStyle(.switch)
                Toggle("Show All list", isOn: $showAllSection)
                    .toggleStyle(.switch)
                Toggle("Show Tomorrow list", isOn: $showTomorrowSection)
                    .toggleStyle(.switch)
                Toggle("Show Trash list", isOn: $showTrashSection)
                    .toggleStyle(.switch)
                
                Toggle("BuJo style", isOn: $bujoCheckboxes)
                    .toggleStyle(.switch)
            }
            
            Section("Focus Timer") {
                Picker("Work session duration", selection: $timerWorkSession) {
                    ForEach(Array(stride(from: 60, through: 3600, by: 60)), id: \.self) { index in
                        Text(Common.formatSecondsToMinutes(Int(index)))
                            .tag(Double(index))
                    }
                }
                
                Picker("Break duration", selection: $timerBreakSession) {
                    ForEach(Array(stride(from: 60, through: 3600, by: 60)), id: \.self) { index in
                        Text(Common.formatSecondsToMinutes(Int(index)))
                            .tag(Double(index))
                    }
                }
                
                Picker("Long break duration", selection: $timerLongBreakSession) {
                    ForEach(Array(stride(from: 60, through: 3600, by: 60)), id: \.self) { index in
                        Text(Common.formatSecondsToMinutes(Int(index)))
                            .tag(Double(index))
                    }
                }
                
                Picker("Work sessions before long break", selection: $timerWorkSessionsCount) {
                    ForEach(1..<11) {
                        Text("\($0)")
                            .tag(Double($0))
                    }
                }
                
                Toggle("Save unfinished sessions to a task", isOn: $timerSaveUnfinished)
                    .toggleStyle(.switch)
                Toggle("Save timer stats to a task", isOn: $timerSaveStats)
                    .toggleStyle(.switch)
                
                Button {
                    timerWorkSession = 1500.0
                    timerBreakSession = 300.0
                    timerLongBreakSession = 1200.0
                    timerWorkSessionsCount = 4.0
                } label: {
                    Label("Restore defaults", systemImage: "arrow.circlepath")
                }
            }
        }
        .navigationBarTitle("Settings")
    }
}

#Preview {
    SettingsView()
}
