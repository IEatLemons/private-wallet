import Cocoa
import Darwin
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  static func main() {
    #if DEBUG
    if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--synthetic-worker-fixture" {
      do {
        print(try MacWalletDatabase.workerTestFixture(CommandLine.arguments[2]))
      } catch {
        let code = (error as? WalletDatabaseError)?.code ?? "synthetic_worker_fixture_failed"
        fputs(code + "\n", stderr)
        exit(1)
      }
      return
    }
    #endif
    guard CommandLine.arguments.contains("--omni-background-worker") else {
      _ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
      return
    }
    let workerName = "Asterkeel Omni Service"
    let launchedProgram = URL(fileURLWithPath: CommandLine.arguments[0])
    if launchedProgram.lastPathComponent != workerName {
      // Keep the registered LaunchAgent unchanged during upgrades. Replace
      // its process before AppKit can register a second wallet application.
      let executable = Bundle.main.bundleURL
        .appendingPathComponent("Contents/Helpers/\(workerName).app/Contents/MacOS")
        .appendingPathComponent(workerName)
      var arguments = [strdup(executable.path), strdup("--omni-background-worker"), nil]
      _ = execv(executable.path, &arguments)
      perror("Cannot start the Omni background service")
      exit(1)
    }
    ProcessInfo.processInfo.processName = workerName
    let helperBundleURL = launchedProgram.deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
    let contents = helperBundleURL.deletingLastPathComponent().deletingLastPathComponent()
    guard let walletBundle = Bundle(url: contents.deletingLastPathComponent()),
          let dartBundle = Bundle(url: contents.appendingPathComponent("Frameworks/App.framework")) else {
      fputs("Cannot find the wallet's bundled Omni service resources\n", stderr)
      exit(1)
    }
    let project = FlutterDartProject(precompiledDartBundle: dartBundle)
    let engine = FlutterEngine(name: "omni-worker", project: project, allowHeadlessExecution: true)
    MacWalletDatabase.register(with: engine.binaryMessenger, backgroundWorker: true, appBundle: walletBundle)
    guard engine.run(withEntrypoint: "omniBackgroundMain") else { exit(1) }
    withExtendedLifetime(engine) { CFRunLoopRun() }
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
