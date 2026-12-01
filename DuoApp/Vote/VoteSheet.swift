import LiveTiming
import SafariServices
import SwiftUI

extension View {
    /// F1's Driver of the Day page in an in-app Safari sheet, half height or full, while
    /// `vote.sheetShown`. The race plays on behind it. The page opens only from "Vote"; the app
    /// sends it nothing and reads nothing from it.
    func voteSheet(_ vote: VoteController) -> some View {
        sheet(isPresented: Binding(get: { vote.sheetShown }, set: { vote.sheetShown = $0 })) {
            VoteSheet(onDone: { vote.sheetShown = false })
                .ignoresSafeArea()
                .presentationDetents([.medium, .large])
        }
    }
}

/// `SFSafariViewController` on `DriverOfTheDay.url`, made only when the sheet opens. Its "Done"
/// closes the sheet.
struct VoteSheet: UIViewControllerRepresentable {
    let onDone: @MainActor @Sendable () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onDone: onDone)
    }

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let safari = SFSafariViewController(url: DriverOfTheDay.url)
        safari.delegate = context.coordinator
        return safari
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}

    /// "Done" closes the sheet. The delegate method is `nonisolated` and hops to the main actor,
    /// so it compiles with no warning whether or not the SDK's protocol is main-actor.
    final class Coordinator: NSObject, SFSafariViewControllerDelegate {
        let onDone: @MainActor @Sendable () -> Void

        init(onDone: @escaping @MainActor @Sendable () -> Void) {
            self.onDone = onDone
        }

        nonisolated func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
            let done = onDone
            Task { @MainActor in done() }
        }
    }
}
