import Synchronization
import Testing

@testable import Actions

/// Reads the option's name from this macOS, and sends nothing to it.
@Test(arguments: zip(MediaRemote.Command.allCases, [2, 4, 5] as [UInt32]))
func aMediaButtonForbidsMacOSToOpenAnApp(command: MediaRemote.Command, number: UInt32) throws {
    let sent = Mutex<[(UInt32, [String: Bool])]>([])
    let system = try #require(MediaRemote.system)
    let remote = MediaRemote(noAppLaunch: system.noAppLaunch) { command, options in
        sent.withLock { $0.append((command, options)) }
    }
    remote.send(command)
    let commands = sent.withLock { $0 }
    #expect(commands.count == 1)
    #expect(commands.first?.0 == number)
    #expect(commands.first?.1 == ["kMRMediaRemoteOptionDisableImplicitAppLaunchBehaviors": true])
}
