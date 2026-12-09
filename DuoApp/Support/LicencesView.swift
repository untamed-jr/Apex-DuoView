import SwiftUI

/// Settings › Credits and licences › "Licence texts": the full notices the MIT licence asks to ship
/// with every copy of the app, and the CC BY 4.0 attribution for F1DB. Kept word for word in step
/// with LICENSE and THIRD-PARTY-NOTICES.md at the repository's root.
struct LicencesView: View {
    private struct Notice: Identifiable {
        let id: String
        let copyright: String
        let body: String
    }

    private static let mit = """
        Permission is hereby granted, free of charge, to any person obtaining a copy of this \
        software and associated documentation files (the "Software"), to deal in the Software \
        without restriction, including without limitation the rights to use, copy, modify, merge, \
        publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons \
        to whom the Software is furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all copies or \
        substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, \
        INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR \
        PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE \
        FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR \
        OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER \
        DEALINGS IN THE SOFTWARE.
        """

    private static let notices: [Notice] = [
        Notice(
            id: "Apex DuoView",
            copyright: """
                Copyright (c) 2026 The Apexview contributors
                Copyright (c) 2026 untamed-jr and the Apex DuoView contributors
                """, body: mit),
        Notice(id: "Apexview", copyright: "Copyright (c) 2026 The Apexview contributors", body: mit),
        Notice(id: "eXhumer/f1tv-api", copyright: "Copyright © 2024-2026 eXhumer", body: mit),
        Notice(id: "eXhumer/eXViewer", copyright: "Copyright © 2026 eXhumer", body: mit),
        Notice(id: "FastF1", copyright: "Copyright (c) 2026 Philipp Schäfer", body: mit),
    ]

    var body: some View {
        List {
            ForEach(Self.notices) { notice in
                Section {
                    Text(notice.copyright)
                        .font(.footnote.weight(.semibold))
                    Text(notice.body)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                } header: {
                    Text("\(notice.id) · MIT licence").sectionLabel()
                }
                .listRowBackground(Theme.surface)
            }
            Section {
                Text(
                    """
                    Race history and circuit drawings: F1DB (github.com/f1db/f1db), licensed under \
                    the Creative Commons Attribution 4.0 International License \
                    (creativecommons.org/licenses/by/4.0). Changed: the app keeps a subset of the \
                    fields, and the circuit drawings are resampled to normalised points.
                    """
                )
                .font(.footnote)
            } header: {
                Text("F1DB · CC BY 4.0").sectionLabel()
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .themedBackground()
        .textSelection(.enabled)
        .navigationTitle("Licence texts")
        .navigationBarTitleDisplayMode(.inline)
    }
}
