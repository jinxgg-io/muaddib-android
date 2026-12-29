// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "MuadDib",
    platforms: [.iOS("16.0")],
    products: [
        .iOSApplication(
            name: "MuadDib",
            targets: ["AppModule"],
            bundleIdentifier: "io.jinxgg.study",
            displayVersion: "0.1.2",
            bundleVersion: "3",
            appIcon: .placeholder(icon: .pencil),
            accentColor: .presetColor(.orange),
            supportedDeviceFamilies: [.pad, .phone],
            supportedInterfaceOrientations: [
                .portrait, .landscapeLeft, .landscapeRight,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ]
        )
    ],
    targets: [.executableTarget(name: "AppModule", path: ".", resources: [.process("Resources")])]
)
