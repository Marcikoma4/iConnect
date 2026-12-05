//
//  iConnectOverview.swift
//  iConnect
//
//  Created by Marcell Halmai on 22/11/2026.
//

import SwiftUI

struct iConnectOverview: View {
    
    @Environment(AppData.self) private var appData
    @Binding var progress: AppData.Progress?
    @Binding var connectionType: AppData.ConnectionType
    
    @State private var tapped = false
    @State private var savedTapped = false
    @State private var selectedDays: Set<String> = []
    @State private var meetupTime: String = ""
    @State private var meetupLocation: String = ""
    @State private var showingTimePicker = false
    @State private var pickerDate: Date = Self.defaultPickerDate()
    @State private var showSavedConfirmation = false
    @State private var showResetAlert = false
    
    private let brandRed = Color(red: 0.65, green: 0.09, blue: 0.19)
    private let borderColor = Color(white: 0.85)
    private let labelColor = Color(white: 0.42)
    private let placeholderColor = Color(white: 0.45)
    
    private let weekdays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    
    private var connectionTitle: String {
        connectionType.displayName
    }
    
    private var connectionSubtitle: String {
        switch connectionType {
        case .studentConnect: "Matched with John Doe"
        case .homeLink: "Hosted by Dr Jane Doe · 2 students"
        case .penPal: "Matched with John Doe"
        }
    }
    
    private var connectionSymbol: String {
        connectionType.symbol
    }
    
    private var availableConnectionsSubtitle: String {
        let names = appData.availableConnectionTypes.map(\.displayName)
        switch names.count {
        case 1:
            return "Try \(names[0])"
        case 2:
            return "Try \(names[0]) or \(names[1])"
        default:
            return "Explore more ways to connect"
        }
    }
    
    private var orderedSelectedDays: [String] {
        weekdays.filter { selectedDays.contains($0) }
    }
    
    private var hasUnsavedChanges: Bool {
        let saved = appData.meetupDetails(for: connectionType)
        let savedDays = Set(saved.days)
        let savedTime = saved.time ?? ""
        let savedLocation = saved.location ?? ""
        let currentLocation = meetupLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return selectedDays != savedDays ||
               meetupTime != savedTime ||
               currentLocation != savedLocation
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                MonthHeader()
                Button {
                    tapped.toggle()
                    progress = nil
                } label: {
                    Text("Home")
                }
                .padding(.trailing, 25)
                .buttonStyle(.glass)
                .controlSize(.large)
                .sensoryFeedback(.success, trigger: tapped)
            }
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Your iConnect")
                            .rockwellFont(12).bold()
                            .foregroundStyle(brandRed)
                        HStack {
                            Text("Connection overview")
                                .rockwellFont(26).bold()
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 8)
                            Button("Leave") {
                                tapped.toggle()
                                showResetAlert = true
                            }
                            .foregroundStyle(.red)
                            .buttonStyle(.glass)
                            .controlSize(.large)
                            .fixedSize()
                            .padding(.trailing, 5)
                            .sensoryFeedback(.success, trigger: tapped)
                            .alert("Are you sure you want to leave this connection?", isPresented: $showResetAlert) {
                                Button("Yes", role: .destructive) {
                                    if appData.activeConnections.count > 1 {
                                        leaveCurrentConnection()
                                    } else {
                                        resetApp()
                                    }
                                }
                                Button("Cancel", role: .cancel) {}
                            } message: {
                                if appData.activeConnections.count > 1 {
                                    Text("You will leave \(connectionTitle). Your other connections and profile will be kept.")
                                } else {
                                    Text("This will reset your iConnect profile and connection.")
                                }
                            }
                        }
                    }
                    .padding(.top, 14)
                    
                    if appData.activeConnections.count > 1 {
                        connectionSwitcher
                    }
                    
                    // Active connection summary card
                    Button {
                        tapped.toggle()
                        progress = .matchScreen
                    } label: {
                        ZStack {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("ACTIVE CONNECTION")
                                    .rockwellFont(11).bold()
                                    .tracking(0.8)
                                    .foregroundStyle(.white.opacity(0.85))
                                
                                Text(connectionTitle)
                                    .rockwellFont(22).bold()
                                    .foregroundStyle(.white)
                                
                                Text(connectionSubtitle)
                                    .rockwellFont(14)
                                    .foregroundStyle(.white.opacity(0.92))
                                    .multilineTextAlignment(.leading)
                                
                                Spacer(minLength: 4)
                                
                                HStack(spacing: 4) {
                                    Text("View match details")
                                        .rockwellFont(13).bold()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .bold))
                                }
                                .foregroundStyle(.white.opacity(0.95))
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .padding(.top, 18)
                            .padding(.bottom, 16)
                            .padding(.leading, 18)
                            .padding(.trailing, 112)
                            
                            VStack {
                                Spacer()
                                HStack {
                                    Spacer()
                                    Circle()
                                        .fill(.white)
                                        .frame(width: 82, height: 82)
                                        .overlay {
                                            Image(systemName: connectionSymbol)
                                                .font(.system(size: 30, weight: .regular))
                                                .foregroundStyle(brandRed)
                                                .offset(y: -3)
                                        }
                                        .offset(y: 14)
                                        .padding(.trailing, 16)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.bottom, -55)
                    }
                    .buttonStyle(.custom(variant: .regular))
                    .frame(height: 150)
                    .sensoryFeedback(.success, trigger: tapped)
                    
                    messagesButton
                    
                    if appData.canAddMoreConnections {
                        addConnectionButton
                    }
                    
                    if connectionType != .penPal {
                        meetupSection
                    } else {
                        penPalSection
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            
            if connectionType != .penPal {
                Button {
                    saveMeetupDetails()
                    savedTapped.toggle()
                } label: {
                    HStack {
                        Text("Save meetup details")
                            .rockwellFont(22)
                        Spacer()
                        Image(systemName: "checkmark")
                            .font(.system(size: 20, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, 20)
                }
                .buttonStyle(.custom(variant: .regular))
                .saturation(hasUnsavedChanges ? 1.0 : 0.0)
                .opacity(hasUnsavedChanges ? 1.0 : 0.45)
                .disabled(!hasUnsavedChanges)
                .animation(.easeInOut(duration: 0.2), value: hasUnsavedChanges)
                .frame(height: 115)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 6)
                .sensoryFeedback(.success, trigger: savedTapped)
            } else {
                Button {
                    tapped.toggle()
                    openInternalMessages()
                } label: {
                    HStack {
                        Text("Message John")
                            .rockwellFont(22)
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.system(size: 20, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, 20)
                }
                .buttonStyle(.custom(variant: .regular))
                .frame(height: 115)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 6)
                .sensoryFeedback(.success, trigger: tapped)
            }
            
            CustomTabBar()
        }
        .onAppear {
            appData.addConnection(connectionType)
            loadMeetupDetails()
        }
        .sheet(isPresented: $showingTimePicker) {
            MeetupTimePickerSheet(
                pickerDate: $pickerDate,
                meetupTime: $meetupTime,
                brandRed: brandRed
            )
            .presentationDetents([.height(310)])
            .presentationDragIndicator(.visible)
        }
    }
    
    // MARK: - Multiple Connections Controls
    
    private var connectionSwitcher: some View {
        HStack(spacing: 0) {
            ForEach(appData.activeConnections) { type in
                let isSelected = connectionType == type
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectActiveConnection(type)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: type.symbol)
                            .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                        Text(type.displayName)
                            .rockwellFont(12)
                            .fontWeight(isSelected ? .bold : .regular)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(isSelected ? .white : Color(white: 0.35))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 6)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(brandRed)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(brandRed.opacity(0.06))
        )
    }
    
    private var messagesTitle: String {
        switch connectionType {
        case .studentConnect, .penPal:
            "Message John Doe"
        case .homeLink:
            "HomeLink family chat"
        }
    }
    
    private var messagesSubtitle: String {
        if let latest = appData.latestMessage(for: connectionType) {
            let prefix = latest.isFromCurrentUser ? "You: " : "\(latest.senderName): "
            return prefix + latest.text
        }
        return "Chat privately in iConnect — no phone number shared"
    }
    
    private var messagesButton: some View {
        Button {
            tapped.toggle()
            openInternalMessages()
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(brandRed.opacity(0.10))
                    .frame(width: 38, height: 38)
                    .overlay {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(brandRed)
                    }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(messagesTitle)
                        .rockwellFont(15).bold()
                        .foregroundStyle(.primary)
                    Text(messagesSubtitle)
                        .rockwellFont(12)
                        .foregroundStyle(labelColor)
                        .lineLimit(1)
                }
                
                Spacer(minLength: 8)
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(brandRed)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(brandRed.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(brandRed.opacity(0.22), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: tapped)
    }
    
    private var addConnectionButton: some View {
        Button {
            tapped.toggle()
            progress = .connectionSelector
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(brandRed)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Add another connection")
                        .rockwellFont(15).bold()
                        .foregroundStyle(.primary)
                    Text(availableConnectionsSubtitle)
                        .rockwellFont(12)
                        .foregroundStyle(labelColor)
                }
                
                Spacer(minLength: 8)
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(brandRed)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(brandRed.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(brandRed.opacity(0.22), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: tapped)
    }
    
    // MARK: - Regular Meetup Section (Student Connect & HomeLink)
    
    private var meetupSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Regular meetup")
                    .rockwellFont(20).bold()
                
                Text("Keep track of the meetups you’ve arranged with your \(connectionType == .homeLink ? "HomeLink family" : "matched student").")
                    .rockwellFont(13)
                    .foregroundStyle(labelColor)
            }
            .padding(.top, 4)
            
            VStack(alignment: .leading, spacing: 16) {
                // Day(s) selector
                VStack(alignment: .leading, spacing: 8) {
                    Text("DAY(S)")
                        .rockwellFont(11).bold()
                        .tracking(0.8)
                        .foregroundStyle(labelColor)
                    
                    HStack(spacing: 6) {
                        ForEach(weekdays, id: \.self) { day in
                            let isSelected = selectedDays.contains(day)
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    if isSelected {
                                        selectedDays.remove(day)
                                    } else {
                                        selectedDays.insert(day)
                                    }
                                    showSavedConfirmation = false
                                }
                            } label: {
                                Text(day)
                                    .rockwellFont(12)
                                    .fontWeight(isSelected ? .bold : .regular)
                                    .foregroundStyle(isSelected ? .white : Color(white: 0.35))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 38)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(isSelected ? brandRed : Color(.systemBackground))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .stroke(isSelected ? brandRed : borderColor, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                
                // Time (xx:xx)
                VStack(alignment: .leading, spacing: 6) {
                    Text("TIME")
                        .rockwellFont(11).bold()
                        .tracking(0.8)
                        .foregroundStyle(labelColor)
                    
                    Button {
                        syncPickerDateFromTime()
                        showingTimePicker = true
                    } label: {
                        HStack {
                            Text(meetupTime.isEmpty ? "xx:xx" : meetupTime)
                                .rockwellFont(14)
                                .foregroundStyle(meetupTime.isEmpty ? placeholderColor : .primary)
                            Spacer()
                            Image(systemName: "clock")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Color(white: 0.35))
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 44)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color(.systemBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(borderColor, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
                
                // Location
                VStack(alignment: .leading, spacing: 6) {
                    Text("LOCATION")
                        .rockwellFont(11).bold()
                        .tracking(0.8)
                        .foregroundStyle(labelColor)
                    
                    TextField("e.g. Senate House Café", text: $meetupLocation)
                        .rockwellFont(14)
                        .textInputAutocapitalization(.words)
                        .onChange(of: meetupLocation) {
                            showSavedConfirmation = false
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color(.systemBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(borderColor, lineWidth: 1)
                        )
                }
                
                if showSavedConfirmation {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                        Text("Meetup details saved")
                            .rockwellFont(13).bold()
                    }
                    .foregroundStyle(brandRed)
                    .transition(.opacity)
                }
            }
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(brandRed.opacity(0.05))
            )
            .onChange(of: meetupTime) {
                showSavedConfirmation = false
            }
        }
    }
    
    // MARK: - Pen & Pal Info Section
    
    private var penPalSection: some View {
        HStack(alignment: .top, spacing: 14) {
            Circle()
                .fill(brandRed.opacity(0.10))
                .frame(width: 42, height: 42)
                .overlay {
                    Image(systemName: "envelope")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(brandRed)
                }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Pen & pal correspondence")
                    .rockwellFont(16).bold()
                    .foregroundStyle(.primary)
                
                Text("No in-person meetups needed — stay in touch with John Doe at your own pace and practise \(appData.language).")
                    .rockwellFont(14)
                    .foregroundStyle(labelColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(2)
            }
            
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(brandRed.opacity(0.05))
        )
    }
    
    // MARK: - Persistence Helpers
    
    private func openInternalMessages() {
        appData.messageReturnDestination = .overview
        progress = .messageView
    }
    
    private func selectActiveConnection(_ type: AppData.ConnectionType) {
        guard type != connectionType else { return }
        connectionType = type
        appData.selectedConnectionType = type
        showSavedConfirmation = false
        loadMeetupDetails()
    }
    
    private func loadMeetupDetails() {
        let saved = appData.meetupDetails(for: connectionType)
        selectedDays = Set(saved.days)
        meetupTime = saved.time ?? ""
        meetupLocation = saved.location ?? ""
        syncPickerDateFromTime()
    }
    
    private func saveMeetupDetails() {
        let trimmedLocation = meetupLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        meetupLocation = trimmedLocation
        appData.setMeetupDetails(
            AppData.MeetupDetails(
                days: orderedSelectedDays,
                time: meetupTime.isEmpty ? nil : meetupTime,
                location: trimmedLocation.isEmpty ? nil : trimmedLocation
            ),
            for: connectionType
        )
        
        withAnimation(.easeInOut(duration: 0.2)) {
            showSavedConfirmation = true
        }
    }
    
    private func syncPickerDateFromTime() {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        formatter.locale = Locale(identifier: "en_GB")
        if let parsed = formatter.date(from: meetupTime) {
            pickerDate = parsed
        } else {
            pickerDate = Self.defaultPickerDate()
        }
    }
    
    private static func defaultPickerDate() -> Date {
        Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date()) ?? Date()
    }
    
    private func leaveCurrentConnection() {
        appData.removeConnection(connectionType)
        if let nextConnection = appData.selectedConnectionType ?? appData.activeConnections.first {
            connectionType = nextConnection
            showSavedConfirmation = false
            loadMeetupDetails()
        } else {
            resetApp()
        }
    }
    
    private func resetApp() {
        appData.resetProfile()
        selectedDays = []
        meetupTime = ""
        meetupLocation = ""
        pickerDate = Self.defaultPickerDate()
        showingTimePicker = false
        showSavedConfirmation = false
        connectionType = .studentConnect
        progress = .home
    }
    
}

private struct MeetupTimePickerSheet: View {
    @Binding var pickerDate: Date
    @Binding var meetupTime: String
    let brandRed: Color
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    meetupTime = ""
                    dismiss()
                } label: {
                    Text("Clear")
                        .rockwellFont(15)
                        .foregroundStyle(Color(white: 0.42))
                }
                
                Spacer()
                
                Text("Select time")
                    .rockwellFont(18).bold()
                
                Spacer()
                
                Button {
                    meetupTime = Self.formatTime(pickerDate)
                    dismiss()
                } label: {
                    Text("Done")
                        .rockwellFont(15).bold()
                        .foregroundStyle(brandRed)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 8)
            
            DatePicker(
                "Meetup time",
                selection: $pickerDate,
                displayedComponents: .hourAndMinute
            )
            .datePickerStyle(.wheel)
            .labelsHidden()
            .environment(\.locale, Locale(identifier: "en_GB"))
            .padding(.horizontal, 20)
            
            Spacer(minLength: 0)
        }
    }
    
    private static func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        formatter.locale = Locale(identifier: "en_GB")
        return formatter.string(from: date)
    }
}

#Preview("Student Connect") {
    iConnectOverview(
        progress: .constant(.overview),
        connectionType: .constant(.studentConnect)
    )
    .environment(AppData())
}

#Preview("HomeLink") {
    iConnectOverview(
        progress: .constant(.overview),
        connectionType: .constant(.homeLink)
    )
    .environment(AppData())
}

#Preview("Pen & Pal") {
    iConnectOverview(
        progress: .constant(.overview),
        connectionType: .constant(.penPal)
    )
    .environment(AppData())
}
