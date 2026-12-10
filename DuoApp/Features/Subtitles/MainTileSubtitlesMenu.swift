import Multiview
import SwiftUI

/// B8-SUB: the main tile's subtitle menu, a small captions button at the tile's bottom-trailing
/// corner (the name pill is bottom-leading, the speaker top-trailing). Only while the main feed has
/// subtitles. The menu lists "Off" (when the group allows it) and each language, ticked as the
/// single-feed player's menu is, under "Subtitles on <feed>".
struct MainTileSubtitlesMenu: View {
    let subtitles: MultiviewSubtitlesController
    /// The main feed's name, for the menu's heading.
    let feedTitle: String

    var body: some View {
        if subtitles.shows {
            menu
        }
    }

    private var menu: some View {
        let selected = subtitles.selected
        return Menu {
            Section(SubtitlesText.heading(feed: feedTitle)) {
                if subtitles.canBeOff {
                    Button {
                        subtitles.select(nil)
                    } label: {
                        if selected == nil {
                            Label(SubtitlesText.off, systemImage: "checkmark")
                        } else {
                            Text(SubtitlesText.off)
                        }
                    }
                }
                ForEach(subtitles.options) { option in
                    Button {
                        subtitles.select(option.id)
                    } label: {
                        if option.id == selected {
                            Label(option.name, systemImage: "checkmark")
                        } else {
                            Text(option.name)
                        }
                    }
                }
            }
        } label: {
            Image(systemName: selected == nil ? "captions.bubble" : "captions.bubble.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .videoGlass(in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.borderless)
        .accessibilityLabel(SubtitlesText.accessibility(chosen: subtitles.chosenName))
    }
}
