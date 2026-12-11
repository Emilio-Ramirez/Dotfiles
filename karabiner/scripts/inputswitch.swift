// inputswitch — cycles to the next selectable keyboard input source
// (e.g. ABC <-> Latin American), the same thing the globe/fn key does.
// Built offline with swiftc; no dependencies. Invoked by Karabiner on the End key.
import Carbon
import Foundation

func prop(_ src: TISInputSource, _ key: CFString) -> AnyObject? {
    guard let ptr = TISGetInputSourceProperty(src, key) else { return nil }
    return Unmanaged<AnyObject>.fromOpaque(ptr).takeUnretainedValue()
}

func sourceID(_ src: TISInputSource) -> String? {
    prop(src, kTISPropertyInputSourceID) as? String
}

// All keyboard input sources, then keep only the ones you can actually switch to.
let filter = [kTISPropertyInputSourceCategory as String:
              kTISCategoryKeyboardInputSource as String] as CFDictionary
guard let cfList = TISCreateInputSourceList(filter, false)?.takeRetainedValue() else {
    exit(1)
}

var sources: [TISInputSource] = []
for i in 0..<CFArrayGetCount(cfList) {
    let src = unsafeBitCast(CFArrayGetValueAtIndex(cfList, i), to: TISInputSource.self)
    let selectable = (prop(src, kTISPropertyInputSourceIsSelectCapable) as? Bool) ?? false
    let enabled    = (prop(src, kTISPropertyInputSourceIsEnabled) as? Bool) ?? false
    if selectable && enabled { sources.append(src) }
}

guard sources.count > 1 else { exit(0) }

let currentID: String? = {
    guard let cur = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
    return sourceID(cur)
}()

var idx = 0
if let cid = currentID, let i = sources.firstIndex(where: { sourceID($0) == cid }) {
    idx = i
}
let next = sources[(idx + 1) % sources.count]
TISSelectInputSource(next)
