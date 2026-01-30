import Foundation
import SwiftUI

enum ToastType {
    case success
    case error
    case warning
    case info

    var icon: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .error: return "xmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .info: return "info.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .success: return .green
        case .error: return .red
        case .warning: return .orange
        case .info: return .blue
        }
    }
}

struct Toast: Identifiable, Equatable {
    let id = UUID()
    let type: ToastType
    let title: String
    let message: String?
    let duration: TimeInterval

    init(type: ToastType, title: String, message: String? = nil, duration: TimeInterval = 3.0) {
        self.type = type
        self.title = title
        self.message = message
        self.duration = duration
    }

    static func == (lhs: Toast, rhs: Toast) -> Bool {
        lhs.id == rhs.id
    }
}

@MainActor
class ToastManager: ObservableObject {
    static let shared = ToastManager()

    @Published var currentToast: Toast?
    private var dismissTask: Task<Void, Never>?

    private init() {}

    func show(_ toast: Toast) {
        dismissTask?.cancel()
        currentToast = toast

        dismissTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(toast.duration * 1_000_000_000))
            if !Task.isCancelled {
                self.currentToast = nil
            }
        }
    }

    func showSuccess(_ title: String, message: String? = nil) {
        show(Toast(type: .success, title: title, message: message))
    }

    func showError(_ title: String, message: String? = nil) {
        show(Toast(type: .error, title: title, message: message, duration: 5.0))
    }

    func showError(_ error: AppError) {
        show(Toast(type: .error, title: error.title, message: error.message, duration: 5.0))
    }

    func showWarning(_ title: String, message: String? = nil) {
        show(Toast(type: .warning, title: title, message: message))
    }

    func showInfo(_ title: String, message: String? = nil) {
        show(Toast(type: .info, title: title, message: message))
    }

    func dismiss() {
        dismissTask?.cancel()
        currentToast = nil
    }
}