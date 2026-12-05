//
//  MessageView.swift
//  iConnect
//
//  Created by Marcell Halmai on 03/12/2026.
//

import SwiftUI

struct MessageView: View {
    
    @Environment(AppData.self) private var appData
    @Binding var progress: AppData.Progress?
    @Binding var connectionType: AppData.ConnectionType
    
    @State private var tapped = false
    @State private var sendTapped = false
    @State private var draftMessage = ""
    @State private var isMatchTyping = false
    @State private var typingSenderName = ""
    @State private var pendingReplyTask: Task<Void, Never>?
    @FocusState private var isComposerFocused: Bool
    
    private let brandRed = Color(red: 0.65, green: 0.09, blue: 0.19)
    private let borderColor = Color(white: 0.85)
    private let labelColor = Color(white: 0.42)
    private let placeholderColor = Color(white: 0.45)
    
    private var messages: [AppData.ChatMessage] {
        appData.messages(for: connectionType)
    }
    
    private var currentUserDisplayName: String {
        let trimmed = appData.firstname?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "You" : trimmed
    }
    
    private var conversationTitle: String {
        switch connectionType {
        case .studentConnect:
            "John Doe"
        case .penPal:
            "John Doe"
        case .homeLink:
            "HomeLink Family"
        }
    }
    
    private var conversationSubtitle: String {
        switch connectionType {
        case .studentConnect:
            "Student connect · In-app chat"
        case .penPal:
            "Pen & pal · In-app chat"
        case .homeLink:
            "Dr Jane Doe, John Doe & Jane Doe"
        }
    }
    
    private var composerPlaceholder: String {
        switch connectionType {
        case .studentConnect, .penPal:
            "Message John..."
        case .homeLink:
            "Message your HomeLink family..."
        }
    }
    
    private var welcomeTitle: String {
        switch connectionType {
        case .studentConnect:
            "Say hello to John Doe"
        case .penPal:
            "Start your Pen & pal chat"
        case .homeLink:
            "Welcome to your HomeLink family"
        }
    }
    
    private var welcomeSubtitle: String {
        switch connectionType {
        case .studentConnect:
            "Arrange a meetup right here in iConnect — no personal phone numbers are shared."
        case .penPal:
            "Chat inside iConnect to coordinate your letter exchange without sharing your phone number."
        case .homeLink:
            "Coordinate group meetups with your staff host and fellow students privately in iConnect."
        }
    }
    
    private var quickStarters: [String] {
        switch connectionType {
        case .studentConnect:
            [
                "Hi John, we matched on iConnect! Would you like to meet at a café?",
                "Hey John! What course are you studying at Bristol?",
                "Hi! Are you free for a coffee near Senate House this week?"
            ]
        case .penPal:
            [
                "Hi John, we matched as pen pals on iConnect! Would you like to share your address so we can start exchanging letters?",
                "Hey John! Excited to be pen pals — would you like to practise \(appData.language) in our letters?",
                "Hi! Which accommodation are you in? I’d love to send the first letter."
            ]
        case .homeLink:
            [
                "Hi everyone! Really looking forward to meeting our HomeLink family.",
                "Hello Dr Doe and everyone, when are we thinking of meeting up?",
                "Hi all! Excited to practise \(appData.language) together soon."
            ]
        }
    }
    
    private var trimmedDraft: String {
        draftMessage.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private var canSend: Bool {
        !trimmedDraft.isEmpty
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Top UoB header + Back button
            HStack {
                MonthHeader()
                
                Button("Back") {
                    tapped.toggle()
                    isComposerFocused = false
                    progress = appData.messageReturnDestination
                }
                .padding(.trailing, 25)
                .buttonStyle(.glass)
                .controlSize(.large)
                .sensoryFeedback(.success, trigger: tapped)
            }
            
            // Conversation header bar
            conversationHeader
            
            Divider()
            
            // Messages scroll view
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 14) {
                        privacyBanner
                            .padding(.top, 14)
                        
                        if messages.isEmpty {
                            emptyConversationView
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(messages) { message in
                                    messageBubble(for: message)
                                        .id(message.id)
                                }
                                
                                if isMatchTyping {
                                    TypingIndicatorBubble(
                                        senderName: typingSenderName,
                                        showSenderName: connectionType == .homeLink,
                                        brandRed: brandRed,
                                        labelColor: labelColor
                                    )
                                    .id("typing-indicator")
                                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                                }
                            }
                        }
                        
                        Color.clear
                            .frame(height: 6)
                            .id("chat-bottom")
                    }
                    .padding(.horizontal, 20)
                }
                .scrollDismissesKeyboard(.interactively)
                .onAppear {
                    scrollToBottom(proxy: proxy, animated: false)
                }
                .onChange(of: messages.count) {
                    scrollToBottom(proxy: proxy, animated: true)
                }
                .onChange(of: isMatchTyping) {
                    scrollToBottom(proxy: proxy, animated: true)
                }
            }
            
            Divider()
            
            // Bottom composer bar
            composerBar
            
            if !isComposerFocused {
                CustomTabBar()
            }
        }
        .onDisappear {
            pendingReplyTask?.cancel()
            pendingReplyTask = nil
            isMatchTyping = false
        }
        .onChange(of: connectionType) {
            pendingReplyTask?.cancel()
            pendingReplyTask = nil
            isMatchTyping = false
            draftMessage = ""
        }
    }
    
    // MARK: - Subviews
    
    private var conversationHeader: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(brandRed.opacity(0.10))
                    .frame(width: 44, height: 44)
                    .overlay {
                        Image(systemName: connectionType.symbol)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(brandRed)
                    }
                
                Circle()
                    .fill(Color.green)
                    .frame(width: 11, height: 11)
                    .overlay {
                        Circle()
                            .stroke(Color(.systemBackground), lineWidth: 2)
                    }
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(conversationTitle)
                    .rockwellFont(18).bold()
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                
                Text(conversationSubtitle)
                    .rockwellFont(12)
                    .foregroundStyle(labelColor)
                    .lineLimit(1)
            }
            
            Spacer(minLength: 8)
            
            HStack(spacing: 4) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 10, weight: .semibold))
                Text("Private")
                    .rockwellFont(11).bold()
            }
            .foregroundStyle(brandRed)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(brandRed.opacity(0.08))
            )
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }
    
    private var privacyBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(brandRed)
            
            Text("iConnect Messages · Your phone number is never shared")
                .rockwellFont(12)
                .foregroundStyle(labelColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(brandRed.opacity(0.05))
        )
    }
    
    private var emptyConversationView: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(welcomeTitle)
                    .rockwellFont(19).bold()
                    .foregroundStyle(.primary)
                
                Text(welcomeSubtitle)
                    .rockwellFont(14)
                    .foregroundStyle(labelColor)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(brandRed.opacity(0.05))
            )
            
            VStack(alignment: .leading, spacing: 10) {
                Text("SUGGESTED STARTERS")
                    .rockwellFont(11).bold()
                    .tracking(0.8)
                    .foregroundStyle(labelColor)
                
                ForEach(quickStarters, id: \.self) { starter in
                    Button {
                        sendMessage(starter)
                    } label: {
                        HStack(alignment: .center, spacing: 10) {
                            Text(starter)
                                .rockwellFont(14)
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            
                            Spacer(minLength: 6)
                            
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(brandRed)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(.systemBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(brandRed.opacity(0.24), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, 4)
    }
    
    @ViewBuilder
    private func messageBubble(for message: AppData.ChatMessage) -> some View {
        HStack {
            if message.isFromCurrentUser {
                Spacer(minLength: 48)
            }
            
            VStack(alignment: message.isFromCurrentUser ? .trailing : .leading, spacing: 4) {
                if !message.isFromCurrentUser && connectionType == .homeLink {
                    Text(message.senderName)
                        .rockwellFont(11).bold()
                        .foregroundStyle(brandRed)
                        .padding(.leading, 4)
                }
                
                Text(message.text)
                    .rockwellFont(15)
                    .foregroundStyle(message.isFromCurrentUser ? .white : .primary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(message.isFromCurrentUser ? brandRed : brandRed.opacity(0.08))
                    )
                
                HStack(spacing: 4) {
                    Text(message.timestamp.formatted(date: .omitted, time: .shortened))
                        .rockwellFont(11)
                        .foregroundStyle(labelColor)
                    
                    if message.isFromCurrentUser {
                        Text("· Sent")
                            .rockwellFont(11)
                            .foregroundStyle(labelColor)
                    }
                }
                .padding(.horizontal, 4)
            }
            
            if !message.isFromCurrentUser {
                Spacer(minLength: 48)
            }
        }
    }
    
    private var composerBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField(composerPlaceholder, text: $draftMessage, axis: .vertical)
                .rockwellFont(15)
                .lineLimit(1...4)
                .focused($isComposerFocused)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color(.systemBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(borderColor, lineWidth: 1)
                )
            
            Button {
                sendMessage(draftMessage)
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(brandRed)
                    )
            }
            .buttonStyle(.plain)
            .saturation(canSend ? 1.0 : 0.0)
            .opacity(canSend ? 1.0 : 0.4)
            .disabled(!canSend)
            .animation(.easeInOut(duration: 0.15), value: canSend)
            .sensoryFeedback(.success, trigger: sendTapped)
            .accessibilityLabel("Send message")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
    
    // MARK: - Messaging Logic
    
    private func sendMessage(_ rawText: String) {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        let outgoing = AppData.ChatMessage(
            senderName: currentUserDisplayName,
            text: text,
            timestamp: Date(),
            isFromCurrentUser: true
        )
        
        let activeType = connectionType
        withAnimation(.easeOut(duration: 0.2)) {
            appData.appendMessage(outgoing, for: activeType)
        }
        draftMessage = ""
        sendTapped.toggle()
        
        scheduleSimulatedReply(for: activeType)
    }
    
    private func scheduleSimulatedReply(for targetType: AppData.ConnectionType) {
        pendingReplyTask?.cancel()
        
        let reply = nextSimulatedReply(for: targetType)
        typingSenderName = reply.sender
        
        pendingReplyTask = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                isMatchTyping = true
            }
            
            try? await Task.sleep(for: .milliseconds(1150))
            guard !Task.isCancelled else { return }
            
            let incoming = AppData.ChatMessage(
                senderName: reply.sender,
                text: reply.text,
                timestamp: Date(),
                isFromCurrentUser: false
            )
            withAnimation(.easeOut(duration: 0.2)) {
                isMatchTyping = false
                appData.appendMessage(incoming, for: targetType)
            }
        }
    }
    
    private func nextSimulatedReply(for targetType: AppData.ConnectionType) -> (sender: String, text: String) {
        let incomingCount = appData.messages(for: targetType).filter { !$0.isFromCurrentUser }.count
        let userGreeting: String
        if let first = appData.firstname?.trimmingCharacters(in: .whitespacesAndNewlines), !first.isEmpty {
            userGreeting = " \(first)"
        } else {
            userGreeting = ""
        }
        
        switch targetType {
        case .studentConnect:
            let replies = [
                "Hi\(userGreeting)! So nice to hear from you on iConnect. I’d love to grab a coffee sometime — how about Senate House Café?",
                "Thursday or Friday afternoon usually works well for me! We can also practise \(appData.language) while we catch up.",
                "Sounds great! Feel free to save our meetup details in the Connection overview tab whenever you’re ready.",
                "Looking forward to it! Message me here anytime if plans change."
            ]
            return ("John Doe", replies[min(incomingCount, replies.count - 1)])
            
        case .penPal:
            let replies = [
                "Hi\(userGreeting)! Really glad we matched as pen pals. I’d love to start exchanging letters — you can send mine to Wills Hall reception, c/o John Doe.",
                "I’m excited to write in \(appData.language) too! Share your accommodation or preferred post drop-off whenever you feel comfortable.",
                "I’ll write my first letter this weekend and drop you a message here once it’s in the post!",
                "Can’t wait to read your letter — happy writing!"
            ]
            return ("John Doe", replies[min(incomingCount, replies.count - 1)])
            
        case .homeLink:
            let replies: [(String, String)] = [
                ("Dr Jane Doe", "Welcome to the family\(userGreeting)! Lovely to have you with us. Let’s arrange our first group meetup soon."),
                ("John Doe", "Hey\(userGreeting)! Great to meet you — really looking forward to our first catch-up."),
                ("Jane Doe", "Hi\(userGreeting)! Senate House Café or the Students’ Union would be lovely for our first get-together."),
                ("Dr Jane Doe", "Once we agree on a time, feel free to save it in your Connection overview so everyone can keep track!")
            ]
            return replies[min(incomingCount, replies.count - 1)]
        }
    }
    
    private func scrollToBottom(proxy: ScrollViewProxy, animated: Bool) {
        if animated {
            withAnimation(.easeOut(duration: 0.25)) {
                proxy.scrollTo("chat-bottom", anchor: .bottom)
            }
        } else {
            proxy.scrollTo("chat-bottom", anchor: .bottom)
        }
    }
}

private struct TypingIndicatorBubble: View {
    let senderName: String
    let showSenderName: Bool
    let brandRed: Color
    let labelColor: Color
    
    @State private var activeDot = 0
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                if showSenderName && !senderName.isEmpty {
                    Text(senderName)
                        .rockwellFont(11).bold()
                        .foregroundStyle(brandRed)
                        .padding(.leading, 4)
                }
                
                HStack(spacing: 5) {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .fill(brandRed.opacity(activeDot == index ? 0.9 : 0.3))
                            .frame(width: 7, height: 7)
                            .scaleEffect(activeDot == index ? 1.15 : 0.9)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(brandRed.opacity(0.08))
                )
                
                Text("\(senderName.isEmpty ? "Match" : senderName) is typing...")
                    .rockwellFont(11)
                    .foregroundStyle(labelColor)
                    .padding(.leading, 4)
            }
            
            Spacer(minLength: 48)
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(320))
                withAnimation(.easeInOut(duration: 0.2)) {
                    activeDot = (activeDot + 1) % 3
                }
            }
        }
    }
}

#Preview("Student Connect") {
    MessageView(progress: .constant(.messageView), connectionType: .constant(.studentConnect))
        .environment(AppData())
}

#Preview("Pen & Pal") {
    MessageView(progress: .constant(.messageView), connectionType: .constant(.penPal))
        .environment(AppData())
}

#Preview("HomeLink") {
    MessageView(progress: .constant(.messageView), connectionType: .constant(.homeLink))
        .environment(AppData())
}
