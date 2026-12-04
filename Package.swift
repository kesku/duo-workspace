// swift-tools-version: 6.0
import PackageDescription

let bridgeWarningFlags = [
    "-Werror=return-type",
    "-Wuninitialized",
    "-Wconditional-uninitialized",
    "-Wimplicit-fallthrough",
    "-Wshorten-64-to-32",
    "-Werror=implicit-function-declaration",
]

let package = Package(
    name: "DuoWorkspace",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "DuoCore", targets: ["DuoCore"]),
        .library(name: "DuoHost", targets: ["DuoHost"]),
        .executable(name: "duo-probe", targets: ["DuoProbe"])
    ],
    targets: [
        .target(name: "DuoCore"),
        .target(name: "VirtualDisplayBridge", publicHeadersPath: "include",
                cSettings: [.unsafeFlags(["-fobjc-arc"] + bridgeWarningFlags)],
                linkerSettings: [.linkedFramework("Foundation"), .linkedFramework("CoreGraphics")]),
        .target(name: "DuoMicrophoneBridge", publicHeadersPath: "include",
                cSettings: [.unsafeFlags(bridgeWarningFlags)],
                linkerSettings: [.linkedFramework("CoreAudio"), .linkedFramework("CoreFoundation")]),
        .target(name: "DuoHost", dependencies: ["DuoCore", "VirtualDisplayBridge", "DuoMicrophoneBridge"]),
        .executableTarget(name: "DuoProbe", dependencies: ["DuoHost", "DuoCore", "VirtualDisplayBridge"]),
        .testTarget(name: "DuoCoreTests", dependencies: ["DuoCore"]),
        .testTarget(name: "DuoMediaTests", dependencies: ["DuoCore", "DuoHost", "DuoMicrophoneBridge"])
    ],
    swiftLanguageModes: [.v5]
)
