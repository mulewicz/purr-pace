import Cocoa
import FlutterMacOS
import XCTest

class RunnerTests: XCTestCase {

  func testAppDisplayName() {
    let info = Bundle.main.infoDictionary
    let name = info?["CFBundleDisplayName"] ?? info?["CFBundleName"]
    XCTAssertEqual(name as? String, "Purr & Pace")
  }

}
