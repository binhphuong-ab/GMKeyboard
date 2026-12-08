import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)   // chỉ hiện trên menu bar, không có icon Dock
app.run()
