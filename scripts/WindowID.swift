import Cocoa
import CoreGraphics

let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
var ids: [CGWindowID] = []
for w in info {
    let owner = w[kCGWindowOwnerName as String] as? String ?? ""
    guard owner == "BugShot" else { continue }
    if let n = w[kCGWindowNumber as String] as? NSNumber {
        ids.append(CGWindowID(n.uint32Value))
    }
}
guard let id = ids.first else {
    fputs("no BugShot window\n", stderr)
    exit(1)
}
print(id)
