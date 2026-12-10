import Foundation
import GroupActivities
import Multiview

/// B8-SP: the SharePlay activity. It carries the plan alone (the content id and whether it is a
/// multiview); its identifier is GroupActivities' default, made from the app's own bundle at run
/// time, so none is written here. FaceTime shows a fixed title (`WatchTogetherText.activityTitle`):
/// no session name, no picture and no link leave the phone.
struct WatchTogetherActivity: GroupActivity, Sendable {
    let plan: WatchTogetherPlan

    var metadata: GroupActivityMetadata {
        var metadata = GroupActivityMetadata()
        metadata.type = .watchTogether
        metadata.title = WatchTogetherText.activityTitle
        return metadata
    }
}
