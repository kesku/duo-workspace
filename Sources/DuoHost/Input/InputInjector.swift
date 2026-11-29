import Foundation
import AppKit
import CoreGraphics
import DuoCore

@MainActor
public final class InputInjector {
    public var displayID:CGDirectDisplayID=CGMainDisplayID()
    public var routesKeyboardToRemoteWindow=false
    var nativeTouchActive = false
    var usesRelativePointer = false
    public private(set) var keyboardTargetPID:pid_t?
    private let keyboardDelivery = KeyboardDeliveryQueue()
    private var held=Set<UInt16>()
    private var globalModifiers=Set<UInt16>()
    private var mouseDown=false
    private var pointerX=0.5, pointerY=0.5
    public init() {}

    func noteNativeTouch(_ contact: NativeTouchContact, selectTarget: Bool) {
        guard contact.isValid else { return }
        pointerX = contact.x; pointerY = contact.y
        if selectTarget { selectKeyboardTarget(at: pointer) }
    }

    private var pointer:CGPoint {
        if usesRelativePointer, let current = CGEvent(source: nil)?.location { return current }
        return RemotePointerLocation.point(x: pointerX, y: pointerY, in: CGDisplayBounds(displayID))
    }
    private var flags:CGEventFlags {
        MacKeyEvents.flags(for: held)
    }
    public func apply(_ input:InputEvent) {
        guard input.isValid,AXIsProcessTrusted() else{return}
        if [.move,.leftDown,.leftUp,.rightClick].contains(input.kind) {pointerX=input.x!;pointerY=input.y!}
        switch input.kind {
        case .relativeMove:
            guard usesRelativePointer else { return }
            var count: UInt32 = 0
            guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return }
            var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
            guard CGGetActiveDisplayList(count, &displays, &count) == .success else { return }
            let target = RelativePointerLocation.moved(from: pointer, dx: input.x!, dy: input.y!,
                                                       displays: displays.prefix(Int(count)).map(CGDisplayBounds))
            mouse(mouseDown ? .leftMouseDragged : .mouseMoved, point: target, button: .left)
        case .move:mouse(mouseDown ? .leftMouseDragged:.mouseMoved,point:pointer,button:.left)
        case .leftDown:selectKeyboardTarget(at:pointer);mouseDown=true;mouse(.leftMouseDown,point:pointer,button:.left,count:input.clickCount ?? 1)
        case .leftUp:mouseDown=false;mouse(.leftMouseUp,point:pointer,button:.left,count:input.clickCount ?? 1)
        case .rightClick:
            selectKeyboardTarget(at:pointer)
            mouse(.rightMouseDown,point:pointer,button:.right);mouse(.rightMouseUp,point:pointer,button:.right)
        case .scroll:
            if let event=CGEvent(scrollWheelEvent2Source:nil,units:.pixel,wheelCount:2,wheel1:Int32(input.y!),wheel2:Int32(input.x!),wheel3:0) {
                event.location=pointer;event.flags=flags
                mouse(.mouseMoved,point:pointer,button:.left)
                event.post(tap:.cghidEventTap)
            }
        case .keyDown:held.insert(input.keyCode!);key(input.keyCode!,down:true)
        case .keyUp:held.remove(input.keyCode!);key(input.keyCode!,down:false)
        case .text:
            for scalar in input.text!.unicodeScalars {
                let chunk=Array(String(scalar).utf16)
                for down in [true,false] {
                    if let event=CGEvent(keyboardEventSource:nil,virtualKey:0,keyDown:down) {
                        chunk.withUnsafeBufferPointer {event.keyboardSetUnicodeString(stringLength:chunk.count,unicodeString:$0.baseAddress!)}
                        event.flags=flags;postKeyboard(event)
                    }
                }
            }
        case .releaseAll:releaseAll()
        }
    }
    public func reset() {releaseAll();usesRelativePointer=false;keyboardTargetPID=nil;pointerX=0.5;pointerY=0.5}
    func prepareForReplay(_ event: InputEvent) async throws {
        if [.releaseAll, .leftDown, .rightClick].contains(event.kind) {
            try await waitForKeyboardDelivery()
        }
    }

    func waitForKeyboardDelivery() async throws {
        try await keyboardDelivery.waitForDelivery()
    }
    public func releaseAll() {
        keyboardDelivery.cancel()
        let keys=held;held.removeAll()
        for code in keys {
            guard let event=MacKeyEvents.make(code, down: false, held: held) else{continue}
            // Releases must not activate another app or remain in a delay queue.
            if globalModifiers.contains(code) { event.post(tap:.cghidEventTap) }
            else if let pid=keyboardTargetPID {event.postToPid(pid)} else {event.post(tap:.cghidEventTap)}
        }
        globalModifiers.removeAll()
        if mouseDown {mouse(.leftMouseUp,point:pointer,button:.left)}
        mouseDown=false
    }
    private func key(_ code:UInt16,down:Bool) {if let event=MacKeyEvents.make(code, down: down, held: held) {postKeyboard(event)}}
    private func mouse(_ type:CGEventType,point:CGPoint,button:CGMouseButton,count:Int=1) {
        let event=CGEvent(mouseEventSource:nil,mouseType:type,mouseCursorPosition:point,mouseButton:button)
        event?.flags=flags;event?.setIntegerValueField(.mouseEventClickState,value:Int64(count));event?.post(tap:.cghidEventTap)
    }
    private func selectKeyboardTarget(at point:CGPoint) {
        guard routesKeyboardToRemoteWindow else{keyboardTargetPID=nil;return}
        let windows=CGWindowListCopyWindowInfo(.optionOnScreenOnly,kCGNullWindowID) as? [[String:Any]] ?? []
        let target=windows.first(where: {item in
            guard (item[kCGWindowLayer as String] as? Int)==0,
                  let bounds=item[kCGWindowBounds as String] as? [String:Any],
                  let rect=CGRect(dictionaryRepresentation:bounds as CFDictionary) else{return false}
            return rect.contains(point)
        })
        keyboardTargetPID=target?[kCGWindowOwnerPID as String] as? pid_t
    }
    private func postKeyboard(_ event:CGEvent) {
        let code = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        if MacKeyEvents.modifierCodes.contains(code), nativeTouchActive || globalModifiers.contains(code) {
            if held.contains(code) { globalModifiers.insert(code) } else { globalModifiers.remove(code) }
            event.post(tap:.cghidEventTap)
            return
        }
        guard routesKeyboardToRemoteWindow else{event.post(tap:.cghidEventTap);return}
        // Virtual-display keys need a target process to avoid typing into the host's active app.
        guard let pid=keyboardTargetPID,let app=NSRunningApplication(processIdentifier:pid),!app.isTerminated else{return}
        if app.isActive && !keyboardDelivery.isPending {event.postToPid(pid);return}
        keyboardDelivery.enqueue(event, activate: { app.activate(options: []) }) { events in
            for event in events { event.postToPid(pid) }
        }
    }
}
