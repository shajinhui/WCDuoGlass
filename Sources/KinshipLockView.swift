import SwiftUI

/// 作为应用入口伪装与密码锁的亲戚关系计算器。
struct KinshipLockView: View {
    let onUnlock: () -> Void

    @State private var userGender: UserGender = .male
    @State private var chain: [KinshipRelation] = []
    @State private var pendingConnector = false
    @State private var displayResult = "我"
    @State private var hasEvaluated = true
    @State private var isError = false
    @State private var isUnlocking = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                genderBar
                displayPanel
                Spacer(minLength: 8)
                keypad
            }
            .padding(16)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("关系计算器")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - 顶部性别切换

    private var genderBar: some View {
        HStack {
            Label("我的性别", systemImage: "person.fill")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Picker("我的性别", selection: $userGender) {
                ForEach(UserGender.allCases, id: \.self) { gender in
                    Text(gender.title).tag(gender)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 120)
            .onChange(of: userGender) { _, _ in
                if hasEvaluated && !chain.isEmpty {
                    evaluateCurrent(allowUnlock: false)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - 显示区

    private var displayPanel: some View {
        VStack(alignment: .trailing, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                Text(expressionText)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .defaultScrollAnchor(.trailing)

            Divider()

            Text(hasEvaluated ? displayResult : "…")
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .foregroundStyle(isError ? .red : .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .contentTransition(.numericText())
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("计算结果：\(hasEvaluated ? displayResult : "待计算")")
    }

    private var expressionText: String {
        if chain.isEmpty {
            return pendingConnector ? "我 的" : "我"
        }
        let base = chain.map(\.displayName).joined(separator: " 的 ")
        return pendingConnector ? "\(base) 的" : base
    }

    // MARK: - 按键区

    private var keypad: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: columns, spacing: 12) {
                relationButton(.father)
                relationButton(.mother)
                relationButton(.husband)
                relationButton(.wife)

                relationButton(.olderBrother)
                relationButton(.youngerBrother)
                relationButton(.olderSister)
                relationButton(.youngerSister)

                relationButton(.son)
                relationButton(.daughter)
                actionButton(title: "⌫", subtitle: "退格", role: .secondary) {
                    backspace()
                }
                actionButton(title: "C", subtitle: "清空", role: .destructive) {
                    clearAll()
                }
            }

            HStack(spacing: 12) {
                actionButton(title: "的", subtitle: "关系连接", role: .secondary) {
                    appendConnector()
                }
                actionButton(title: "=", subtitle: "计算", role: .primary) {
                    evaluateCurrent(allowUnlock: true)
                }
            }
        }
        .disabled(isUnlocking)
    }

    private func relationButton(_ relation: KinshipRelation) -> some View {
        Button {
            appendRelation(relation)
        } label: {
            VStack(spacing: 2) {
                Text(relation.buttonTitle)
                    .font(.title2.weight(.semibold))
                Text(relation.displayName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(relation.displayName)
    }

    private enum ButtonRole {
        case primary
        case secondary
        case destructive
    }

    private func actionButton(
        title: String,
        subtitle: String,
        role: ButtonRole,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(title)
                    .font(.title2.weight(.semibold))
                Text(subtitle)
                    .font(.caption2)
                    .opacity(role == .primary ? 0.85 : 0.65)
            }
            .foregroundStyle(foregroundColor(for: role))
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(backgroundColor(for: role), in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(subtitle)
    }

    private func foregroundColor(for role: ButtonRole) -> Color {
        switch role {
        case .primary: .white
        case .secondary: .primary
        case .destructive: .red
        }
    }

    private func backgroundColor(for role: ButtonRole) -> Color {
        switch role {
        case .primary: .accentColor
        case .secondary: Color(.tertiarySystemGroupedBackground)
        case .destructive: Color.red.opacity(0.12)
        }
    }

    // MARK: - 交互逻辑

    private func appendRelation(_ relation: KinshipRelation) {
        guard chain.count < 8 else { return }
        chain.append(relation)
        pendingConnector = false
        hasEvaluated = false
        isError = false
    }

    private func appendConnector() {
        guard !chain.isEmpty else { return }
        pendingConnector = true
        hasEvaluated = false
        isError = false
    }

    private func backspace() {
        if pendingConnector {
            pendingConnector = false
            return
        }
        if !chain.isEmpty {
            chain.removeLast()
        }
        if chain.isEmpty {
            displayResult = "我"
            hasEvaluated = true
            isError = false
        } else {
            hasEvaluated = false
            isError = false
        }
    }

    private func clearAll() {
        chain.removeAll()
        pendingConnector = false
        displayResult = "我"
        hasEvaluated = true
        isError = false
    }

    private func evaluateCurrent(allowUnlock: Bool) {
        pendingConnector = false
        let result = KinshipCalculator.evaluate(chain: chain, userGender: userGender)
        withAnimation(.easeOut(duration: 0.15)) {
            displayResult = result.title
            hasEvaluated = true
            isError = !result.isValid
        }

        if allowUnlock && result.isValid && result.isUnlockMatch {
            isUnlocking = true
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 350_000_000)
                onUnlock()
            }
        }
    }
}
