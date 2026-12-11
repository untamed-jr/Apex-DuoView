import F1TV
import LiveTiming
import SwiftUI

/// Settings: account, multiview, the track map, team radio, the closed phone, the Calendar's
/// session reminders, the Kitchen Board, the Dynamic Island (with the widget extension), the Driver
/// of the Day reminder, haptics (only on a phone that can play them), Mirror Lap, Then and Now,
/// Predictions, a live fold readout, About (with the race history's credit), credits, Experiments
/// (one switch per experiment in the build, all off until turned on), and Debug
/// (the fold simulator, the screen's size in points for measuring the outer screen, "Show haptics
/// on screen", build 17's "Transcribe a test clip", build 28's "Test reminder in 1 minute", build
/// 29's "Pretend the next session is in 6 minutes", build 32's "Play the recap now" and build 33's
/// "Show the Driver of the Day note").
/// Shown in the system sheet on a narrow screen, and in the app's own `SettingsPanel` on a wide
/// one, so it closes through `onDone` rather than the environment's dismiss action.
struct SettingsView: View {
    let model: AppModel
    let fold: FoldState
    let onDone: () -> Void
    let onSignIn: () -> Void
    let onSignOut: () -> Void

    private var fake: FakeFoldProvider { FakeFoldProvider(state: fold) }
    /// Help: the welcome tour again, and the first-time tips.
    @State private var showTour = false
    @State private var tipsReset = false
    @AppStorage(AppTips.showKey) private var showTips = true
    @AppStorage(UpNextRow.showPicturesKey) private var showUpNextPictures = false
    /// "Clear watch history" asks first, then says it's done.
    @State private var confirmClearHistory = false
    @State private var historyCleared = false
    /// Then and Now's "Forget lights-out marks" was used this visit.
    @State private var marksForgotten = false
    /// "Predictions": `ShowpieceSettings` isn't observed, so the switch keeps a copy.
    @State private var predictionsOn: Bool
    /// "Clear my calls" asks first, then greys out for this visit.
    @State private var confirmClearCalls = false
    @State private var callsCleared = false
    /// "Show haptics on screen": `CompanionSettings` isn't observed, so the switch keeps a copy.
    @State private var showHaptics: Bool

    init(
        model: AppModel, fold: FoldState, onDone: @escaping () -> Void, onSignIn: @escaping () -> Void,
        onSignOut: @escaping () -> Void
    ) {
        self.model = model
        self.fold = fold
        self.onDone = onDone
        self.onSignIn = onSignIn
        self.onSignOut = onSignOut
        _showHaptics = State(initialValue: model.companion.showHapticsOnScreen)
        _predictionsOn = State(initialValue: model.showpieces.predictions)
    }

    var body: some View {
        NavigationStack {
            Form {
                accountSection.listRowBackground(Theme.surface)
                MultiviewSettingsSection(model: model).listRowBackground(Theme.surface)
                TimingSettingsSection(timing: model.timing).listRowBackground(Theme.surface)
                RadioSettingsSection(settings: model.companion).listRowBackground(Theme.surface)
                ClosedSettingsSection(settings: model.companion, recap: model.recap)
                    .listRowBackground(Theme.surface)
                CalendarSettingsSection(model: model).listRowBackground(Theme.surface)
                StandingSettingsSection(standing: model.standing).listRowBackground(Theme.surface)
                // Hidden without the widget extension, which holds the Live Activity's views.
                if model.island.available {
                    IslandSettingsSection(island: model.island).listRowBackground(Theme.surface)
                }
                voteSection.listRowBackground(Theme.surface)
                // Hidden on a phone without haptics (the simulator): Debug's label is the check there.
                if model.haptics.supported {
                    HapticsSettingsSection(settings: model.companion, haptics: model.haptics)
                        .listRowBackground(Theme.surface)
                }
                mirrorSection.listRowBackground(Theme.surface)
                thenAndNowSection.listRowBackground(Theme.surface)
                predictionsSection.listRowBackground(Theme.surface)
                foldSection.listRowBackground(Theme.surface)
                watchingSection.listRowBackground(Theme.surface)
                helpSection.listRowBackground(Theme.surface)
                aboutSection.listRowBackground(Theme.surface)
                creditsSection.listRowBackground(Theme.surface)
                FeaturesSettingsSection(gate: model.features).listRowBackground(Theme.surface)
                ExperimentsSettingsSection(gate: model.experiments).listRowBackground(Theme.surface)
                debugSection.listRowBackground(Theme.surface)
            }
            .scrollContentBackground(.hidden)
            .themedBackground()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDone)
                }
            }
        }
        .fullScreenCover(isPresented: $showTour) {
            WelcomeTourView { showTour = false }
        }
    }

    // MARK: Driver of the Day

    /// "Driver of the Day reminder" (`VoteText.setting`, on): off, no note near the end of a live
    /// Grand Prix, and a note showing goes. Through the vote controller, which keeps it ("Don't
    /// ask again" turns it off).
    private var voteSection: some View {
        Section {
            Toggle(
                VoteText.setting,
                isOn: Binding(
                    get: { model.vote.reminderOn },
                    set: { model.vote.setReminderOn($0) })
            )
            .tint(Theme.accent)
        } header: {
            Text(VoteText.title).sectionLabel()
        }
    }

    // MARK: Mirror Lap

    /// "Gap on the hinge" (on): off moves the gap's pill to the top of the right screen, with no
    /// strip down the fold. Through the Mirror Lap controller, which keeps it.
    private var mirrorSection: some View {
        Section {
            Toggle(
                MirrorText.gapOnHinge,
                isOn: Binding(
                    get: { model.mirrorLap.gapOnHinge },
                    set: { model.mirrorLap.gapOnHinge = $0 })
            )
            .tint(Theme.accent)
        } header: {
            Text(MirrorText.title).sectionLabel()
        }
    }

    // MARK: Then and Now

    /// "Forget lights-out marks": every classic's mark goes, so "Mark lights out" shows again.
    /// Once per visit (the button greys out after it).
    private var thenAndNowSection: some View {
        Section {
            Button(ClassicText.forgetMarks, role: .destructive) {
                model.thenAndNow.forgetMarks()
                marksForgotten = true
            }
            .disabled(marksForgotten)
        } header: {
            Text(ClassicText.title).sectionLabel()
        }
    }

    // MARK: Predictions

    /// "Predictions" (on): off, laptop's "Predictions" layout and the "Predictions" button go.
    /// "Your calls": the season totals and each race's card. "Clear my calls" asks first, then
    /// every card goes (through the controller, so this session's starts again empty).
    private var predictionsSection: some View {
        Section {
            Toggle(
                PredictionText.title,
                isOn: Binding(
                    get: { predictionsOn },
                    set: { on in
                        predictionsOn = on
                        model.showpieces.predictions = on
                    })
            )
            .tint(Theme.accent)
            NavigationLink(PredictionText.yourCalls) {
                YourCallsView(predictions: model.predictions)
            }
            Button(PredictionText.clear, role: .destructive) { confirmClearCalls = true }
                .disabled(callsCleared)
                .confirmationDialog(
                    "\(PredictionText.clear)?", isPresented: $confirmClearCalls,
                    titleVisibility: .visible
                ) {
                    Button("Clear", role: .destructive) {
                        model.predictions.clearCalls()
                        callsCleared = true
                    }
                }
        } header: {
            Text(PredictionText.title).sectionLabel()
        } footer: {
            Text(PredictionText.staysOnPhone)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    // MARK: Watching

    private static let watchingFooter: String =
        "With pictures in Up next off, races you haven't watched show a plain block: F1 TV's pictures can "
        + "show the winner or the podium. Titles stay spoiler-free either way. To remove one video from "
        + "Continue watching, touch and hold its tile."

    /// Owner request (FP1 night): Continue watching and the watched marks can be cleared.
    private var watchingSection: some View {
        Section {
            Toggle("Show pictures in Up next", isOn: $showUpNextPictures)
                .tint(Theme.accent)
            Button("Clear watch history", role: .destructive) { confirmClearHistory = true }
                .disabled(historyCleared)
                .confirmationDialog(
                    "Clear watch history?", isPresented: $confirmClearHistory, titleVisibility: .visible
                ) {
                    Button("Clear", role: .destructive) {
                        model.recents.removeAll()
                        model.history.removeAll()
                        historyCleared = true
                    }
                } message: {
                    Text("Continue watching and the watched marks are cleared. Your account and settings stay.")
                }
            if historyCleared {
                Text("Watch history cleared.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        } header: {
            Text("Watching").sectionLabel()
        } footer: {
            Text(Self.watchingFooter)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    // MARK: Help

    private var helpSection: some View {
        Section {
            Button("How to use") { showTour = true }
            Toggle("Show tips", isOn: $showTips)
                .tint(Theme.accent)
            Button("Reset tips") {
                UserDefaults.standard.set(true, forKey: AppTips.resetKey)
                tipsReset = true
            }
            .disabled(tipsReset)
            if tipsReset {
                Text("The tips come back the next time you open the app.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        } header: {
            Text("Help").sectionLabel()
        }
    }

    // MARK: Account

    private var accountSection: some View {
        Section {
            switch model.auth {
            case .signedIn(let account):
                LabeledContent("Signed in", value: account.tier)
                Button("Sign out", role: .destructive) {
                    onDone()
                    onSignOut()
                }
            case .signingIn:
                LabeledContent("Signing in") {
                    ProgressView()
                }
            case .signedOut:
                Button("Sign in", action: onSignIn)
            }
        } header: {
            Text("Account").sectionLabel()
        }
    }

    // MARK: Fold

    private var foldSection: some View {
        Section {
            LabeledContent("Posture", value: fold.posture.label)
            LabeledContent("Hinge", value: Self.hingeText(fold))
            LabeledContent("Hinge angle", value: Self.angleText(fold.hingeAngle))
            LabeledContent("Fold", value: Self.frameText(fold.foldFrame))
            LabeledContent("Screen", value: Self.sizeText(fold.rootSize))
            LabeledContent("Safe edges", value: Self.insetsText(fold.safeInsets))
            LabeledContent("Source", value: fold.source == .fake ? "Simulated" : "Device")
        } header: {
            Text("Fold").sectionLabel()
        } footer: {
            Text(
                "Hinge is what the device reports, even while simulating. Fold is the fold's "
                    + "frame in screen points from the top-left corner. With a vertical fold in "
                    + "portrait it should read y 0 and the screen's full height.")
        }
    }

    // MARK: About

    private var aboutSection: some View {
        Section {
            HStack(spacing: 14) {
                LogoTile(size: 44, glow: false)
                Text(versionText)
            }
            // The creator's credit; opens the GitHub profile in Safari when tapped.
            Link(destination: URL(string: "https://github.com/untamed-jr")!) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Created by untamed-jr")
                    Text("github.com/untamed-jr")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens in Safari")
            // The race history is F1DB's (CC BY 4.0), a file in the app; only this link opens F1DB,
            // in Safari, when tapped.
            Link(ClassicText.credit, destination: Self.f1dbURL)
                .accessibilityHint("Opens in Safari")
        } header: {
            Text("About").sectionLabel()
        }
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "?"
        let label = info["DuoBetaLabel"] as? String ?? ""
        let build = info["CFBundleVersion"] as? String ?? "?"
        let full = label.isEmpty ? version : "\(version)-\(label)"
        // The code the install script built from, so two builds with the same number can be told apart.
        let code = (info["DuoSourceCode"] as? String ?? "").trimmingCharacters(in: .whitespaces)
        return "Apex DuoView v\(full) (build \(build)\(code.isEmpty ? "" : " · \(code)"))"
    }

    // MARK: Credits

    private struct Credit: Identifiable, Sendable {
        let name: String
        let detail: String
        let url: URL
        var id: String { name }
    }

    /// F1DB, the source of the race history and the circuit drawings (CC BY 4.0).
    private static let f1dbURL = URL(string: "https://github.com/f1db/f1db")!

    // URLs match README.md's Credits section.
    private static let credits: [Credit] = [
        Credit(
            name: "Apexview", detail: "mikeyyy0 · MIT licence",
            url: URL(string: "https://github.com/mikeyyy0/apexview")!),
        Credit(
            name: "eXhumer/f1tv-api", detail: "MIT licence",
            url: URL(string: "https://github.com/eXhumer/f1tv-api")!),
        Credit(
            name: "eXhumer/eXViewer", detail: "MIT licence",
            url: URL(string: "https://github.com/eXhumer/eXViewer")!),
        Credit(
            name: "FastF1", detail: "MIT licence",
            url: URL(string: "https://github.com/theOehrly/Fast-F1")!),
        Credit(
            name: "MultiViewer", detail: "Public circuit data",
            url: URL(string: "https://multiviewer.app")!),
        Credit(
            name: "F1DB", detail: "CC BY 4.0 · race history and circuit drawings",
            url: SettingsView.f1dbURL),
    ]

    /// CC BY 4.0 asks for the licence and what was changed, with F1DB's credit (as the README).
    private static let f1dbLicence = Credit(
        name: "Creative Commons Attribution 4.0 International",
        detail: "F1DB, changed: a subset of the fields; circuit drawings resampled to normalised points",
        url: URL(string: "https://creativecommons.org/licenses/by/4.0/")!)

    private var creditsSection: some View {
        Section {
            ForEach(Self.credits + [Self.f1dbLicence]) { credit in
                Link(destination: credit.url) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(credit.name)
                        Text(credit.detail)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityHint("Opens in Safari")
            }
            // The full MIT notices, which must ship with every copy of the app.
            NavigationLink("Licence texts") { LicencesView() }
        } header: {
            Text("Credits and licences").sectionLabel()
        }
    }

    // MARK: Debug

    // Shown in every build during the betas so testers can simulate a fold; hidden at launch.
    private var debugSection: some View {
        Section {
            Toggle(
                "Simulate fold",
                isOn: Binding(
                    get: { fold.source == .fake },
                    set: { on in
                        if on { fake.start() } else { fake.stop() }
                    })
            )
            .tint(Theme.accent)
            Picker(
                "Posture",
                selection: Binding(
                    get: { fold.posture },
                    set: { fake.setPosture($0) })
            ) {
                ForEach(Posture.allCases, id: \.self) { posture in
                    Text(posture.label).tag(posture)
                }
            }
            .disabled(!fake.isActive)
            VStack(alignment: .leading) {
                LabeledContent("Hinge angle", value: Self.angleText(fold.hingeAngle))
                    .accessibilityHidden(true)
                Slider(
                    value: Binding(
                        get: { fold.hingeAngle ?? FakeFoldProvider.defaultAngle },
                        set: { fake.setAngle($0) }),
                    in: FakeFoldProvider.angleRange,
                    step: 1
                ) {
                    Text("Hinge angle")
                } minimumValueLabel: {
                    Text("0°").accessibilityHidden(true)
                } maximumValueLabel: {
                    Text("180°").accessibilityHidden(true)
                }
                .accessibilityValue(Self.angleText(fold.hingeAngle ?? FakeFoldProvider.defaultAngle))
                .tint(Theme.accent)
            }
            .disabled(!fake.isActive)
            // For measuring the outer screen (owner check T-B19): the screen's size in points.
            LabeledContent("Screen", value: Self.pointsText(fold.rootSize))
            // Draws "Haptic: Yellow flag" in the players when one plays, also without haptics.
            Toggle(
                HapticPatterns.showOnScreen,
                isOn: Binding(
                    get: { showHaptics },
                    set: { on in
                        showHaptics = on
                        model.companion.showHapticsOnScreen = on
                    })
            )
            .tint(Theme.accent)
            // Build 17's probe (owner check O4); removed before release.
            TranscribeProbeRows()
            // A made-up session's reminder through the reminders' own path, firing in a minute
            // (exit test step 1). It never asks for permission: turning on Calendar › Session
            // reminders does, and that section says when notifications are off.
            Button("Test reminder in 1 minute") {
                Task { await model.reminders.scheduleTest(now: Date()) }
            }
            // The lamp counts to a made-up start 6 minutes ahead, the next time it shows (exit
            // test step 3): the five lights come on one a minute and go out at the start.
            Button("Pretend the next session is in 6 minutes") {
                model.standing.pretendTarget = Date().addingTimeInterval(Countdown.pretendLead)
            }
            // The recap at once, past its gate (exit test step 5), never past the flag: nothing
            // unless a player's picture has reached the session's flag. It shows over the player
            // while the phone is closed, and doesn't count as the session's one recap.
            Button("Play the recap now") {
                model.recap.playNow()
            }
            // The Driver of the Day note with all its buttons, past its rules (the exit test checks
            // the note and the sheet here): it shows over the next player on screen and writes
            // nothing. "Vote" opens F1's page.
            Button("Show the Driver of the Day note") {
                model.vote.debugShow()
            }
        } header: {
            Text("Debug").sectionLabel()
        } footer: {
            Text(
                "Simulating replaces the device's fold readings until you turn it off. Transcribe a test "
                    + "clip turns the first team radio clip you played into text on this iPhone.")
        }
    }

    // MARK: Formatting

    private static func frameText(_ frame: CGRect?) -> String {
        guard let frame else { return "None" }
        return "x \(points(frame.minX)), y \(points(frame.minY)), "
            + "\(points(frame.width)) × \(points(frame.height))"
    }

    /// The device's own hinge report: not reported yet, no hinge, or status and angle.
    private static func hingeText(_ fold: FoldState) -> String {
        guard fold.hingeReported else { return "Not reported yet" }
        guard let hinge = fold.systemHinge else { return "None (this device has no hinge)" }
        return "\(hinge.status.label), \(angleText(hinge.angleDegrees))"
    }

    /// Top, left, bottom, right, in points.
    private static func insetsText(_ insets: ScreenInsets) -> String {
        "top \(points(insets.top)), left \(points(insets.leading)), "
            + "bottom \(points(insets.bottom)), right \(points(insets.trailing))"
    }

    private static func sizeText(_ size: CGSize) -> String {
        guard size.width > 0, size.height > 0 else { return "Not measured yet" }
        return "\(points(size.width)) × \(points(size.height))"
    }

    /// "466 × 678 pt".
    private static func pointsText(_ size: CGSize) -> String {
        guard size.width > 0, size.height > 0 else { return "Not measured yet" }
        return "\(points(size.width)) × \(points(size.height)) pt"
    }

    private static func angleText(_ degrees: Double?) -> String {
        guard let degrees else { return "None" }
        return "\(degrees.formatted(.number.precision(.fractionLength(0))))°"
    }

    private static func points(_ value: CGFloat) -> String {
        Double(value).formatted(.number.precision(.fractionLength(0)))
    }
}
