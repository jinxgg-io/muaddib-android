import Foundation

@main
struct AudioTests {
    static func main() async throws {
        let hashes = ["CCE_1":"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"]
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let clip = Data("abc".utf8)
        let online = AudioStore(hashes: hashes, folder: folder) { _ in clip }
        let offline = AudioStore(hashes: hashes, folder: folder) { _ in throw URLError(.notConnectedToInternet) }
        let bad = AudioStore(hashes: hashes, folder: folder) { _ in Data("bad".utf8) }
        _ = try await online.load("CCE_1")
        let empty = await offline.available()
        precondition(empty.isEmpty)
        _ = try await online.load("CCE_1",save: true)
        let first = try await offline.load("CCE_1")
        precondition(first == clip)
        try Data("damaged".utf8).write(to: folder.appendingPathComponent("CCE_1.mp3"))
        let invalid = await offline.available()
        precondition(invalid.isEmpty)
        let corrupt = try? await bad.load("CCE_1",save: true)
        precondition(corrupt == nil)
        _ = try await online.load("CCE_1",save: true)
        let good = try await offline.load("CCE_1")
        precondition(good == clip)
        try await online.remove()
        let removed = try? await offline.load("CCE_1")
        precondition(removed == nil)
        for id in ["CCE_21","../CCE_1","CCE_0","//example.com","G_ne","GROUP_ROYALTYADR_18","SC14_../_DUNE2_1"] {
            precondition((try? AudioStore.source(id)) == nil)
        }
        let battle = try AudioStore.source("GROUP_ROYALTYADR_17")
        let scene = try AudioStore.source("SC80_GROUP_DUNE2_1")
        let misc = try AudioStore.source("MISC_GROUP_DUNE2_28")
        precondition(battle.path == "/work/dune/audio/GROUP_ROYALTYADR_17.mp3")
        precondition(scene.path == "/work/dune-part-two/walla/audio/SC80_GROUP_DUNE2_1.mp3")
        precondition(misc.path == "/work/dune-part-two/walla/audio/MISC_GROUP_DUNE2_28.mp3")
        let numbered = try AudioStore.source("FREMEN2_DUNE_43")
        precondition(numbered.path.hasSuffix("/dune/audio/FREMEN2_DUNE_43.mp3"))
        let phrase = try AudioStore.source("CCE_1")
        let partOne = try AudioStore.source("STILGAR_DUNE_2")
        let partTwo = try AudioStore.source("ALIA_DUNE2_161")
        precondition(phrase.path == "/work/dune-part-two/misc/audio/CCE_1.mp3")
        precondition(partOne.path == "/work/dune/audio/STILGAR_DUNE_2.mp3")
        precondition(partTwo.path == "/work/dune-part-two/audio/ALIA_DUNE2_161.mp3")
        print("Offline pack and audio source checks passed")
    }
}
