// Linked only into the test bundle. No AppDelegate, registration, timers or apply.
import AppKit
import ServiceManagement
import SwiftUI

private final class ApprovalFixture {
  var status: NetworkApprovalState = .unavailable
  var reuse = true
  var registrations = 0
  var removals = 0
  var optedIn = false
  var rejectRegistration = false
  var rejectRemoval = false

  var controls: NetworkApprovalControls {
    NetworkApprovalControls(
      read: { self.status },
      register: {
        self.registrations += 1
        if !self.rejectRegistration { self.status = .awaitingApproval }
        // macOS can also return an error when approval is still pending.
        throw NSError(domain: "ApprovalFixture", code: 1)
      },
      unregister: {
        self.removals += 1
        if self.rejectRemoval { throw NSError(domain: "ApprovalFixture", code: 2) }
        self.status = .perRequest
      },
      optIn: { enabled in
        self.optedIn = enabled
        if self.status == .active || self.status == .inactive { self.status = enabled ? .active : .inactive }
      },
      openSettings: { fatalError("Unexpected launch of System Settings") },
      readReuse: { self.reuse },
      setReuse: { self.reuse = $0 })
  }
}

private func verifyApproval() {
  precondition(NetworkApprovalState.resolve(.notRegistered, optedIn: true) == .perRequest)
  precondition(NetworkApprovalState.resolve(.requiresApproval, optedIn: true) == .awaitingApproval)
  precondition(NetworkApprovalState.resolve(.enabled, optedIn: true) == .active)
  precondition(NetworkApprovalState.resolve(.enabled, optedIn: false) == .inactive)
  precondition(NetworkApprovalState.resolve(.notFound, optedIn: false) == .missing)
  let fixture = ApprovalFixture()
  let controls = fixture.controls
  let model = Model()
  model.approvalControls = controls
  model.refreshApproval()
  precondition(model.reuseAuthorization && model.approvalState == .unavailable && fixture.registrations == 0)
  model.setAuthorizationReuse(false)
  precondition(!model.reuseAuthorization && !fixture.reuse)
  precondition(controls.change(enabled: true) == (.unavailable, false))
  precondition(fixture.registrations == 0 && !fixture.optedIn)
  fixture.status = .perRequest
  fixture.rejectRegistration = true
  precondition(controls.change(enabled: true) == (.perRequest, false))
  precondition(fixture.registrations == 1 && !fixture.optedIn)
  fixture.rejectRegistration = false
  precondition(controls.change(enabled: true) == (.awaitingApproval, true))
  precondition(controls.change(enabled: true) == (.awaitingApproval, true))
  precondition(fixture.registrations == 2 && fixture.optedIn)
  fixture.status = .active
  model.refreshApproval()
  model.setAuthorizationReuse(true)
  precondition(model.approvalState == .active && !fixture.reuse)
  fixture.rejectRemoval = true
  precondition(controls.change(enabled: false) == (.inactive, false))
  precondition(!fixture.optedIn && fixture.removals == 1)
  precondition(controls.change(enabled: true) == (.active, true))
  precondition(fixture.optedIn && fixture.registrations == 2)
  fixture.rejectRemoval = false
  model.recoveryPaused = true
  precondition(model.mayShowApproval)
  model.changeApproval(enabled: true)
  precondition(!model.changingApproval)
  model.changeApproval(enabled: false)
  precondition(model.changingApproval && !model.mayShowApproval)
  let limit = Date().addingTimeInterval(3)
  while model.changingApproval && Date() < limit {
    RunLoop.main.run(until: Date().addingTimeInterval(0.01))
  }
  precondition(!model.changingApproval && model.approvalIssue == nil && model.approvalState == .perRequest)
  precondition(!fixture.optedIn && fixture.removals == 2)
  model.recoveryPaused = false
  model.refreshApproval()
  model.setAuthorizationReuse(true)
  precondition(fixture.reuse && model.reuseAuthorization)
}

private func verifyEscape(_ model: Model, response: Response) {
  // Send Escape to the actual sheet in this test window only.
  let window = NSWindow(contentViewController: NSHostingController(rootView: MainView(model: model)))
  window.isReleasedWhenClosed = false
  window.setFrameOrigin(NSPoint(x: -5000, y: -5000))
  window.makeKeyAndOrderFront(nil)
  defer { window.close() }
  let draft = model.profiles
  model.presentPlan(response, for: draft[0])
  precondition(model.switchPreview?.hasNoVPNActions == true)
  let openLimit = Date().addingTimeInterval(3)
  while window.attachedSheet == nil && Date() < openLimit { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
  guard let sheet = window.attachedSheet else { fatalError("Preview did not open") }
  let escape = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
    windowNumber: sheet.windowNumber, context: nil, characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}",
    isARepeat: false, keyCode: 53)!
  sheet.sendEvent(escape)
  let closeLimit = Date().addingTimeInterval(3)
  while window.attachedSheet != nil && Date() < closeLimit { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
  precondition(window.attachedSheet == nil && model.canPreview && model.profiles == draft && !model.busy)
  precondition(model.status == L("已取消切换，未应用任何变更"))
  precondition(model.canRestoreLast && model.recovery?.scene == "上次切换")
  precondition(model.state?.vpns.first?.status == "Connected")
}

private func verifyStarters(_ profiles: [Profile]) -> [Profile] {
  let m = Model()
  m.startProfile(.office)
  precondition(!m.showingOfficeSetup)
  m.configurationLoaded = true
  m.profiles = profiles
  m.savedProfiles = profiles
  m.selectedID = profiles[0].id
  m.sessionRegistered = true
  m.networkAvailable = true
  m.startProfile(.office)
  precondition(m.showingOfficeSetup && !m.canPreview && m.officeDraft.issue != nil)
  m.officeTarget = " 192.0.2.10 "
  m.finishOfficeSetup()
  precondition(m.profiles == profiles && !m.dirty)
  m.showingOfficeSetup = false
  precondition(m.canPreview && ProfileStarter.office.title(m) == L("继续配置双网办公"))
  m.startProfile(.office)
  precondition(m.officeDraft.host == "192.0.2.10")
  for gateway in ["invalid", "192.0.2.10", "192.0.2.010", "192.0.2.1\u{0}0", "0.0.0.0",
                  "127.0.0.2", "239.1.2.3", "255.255.255.255"] {
    m.officeGateway = gateway
    m.finishOfficeSetup()
    precondition(m.officeDraft.issue != nil && m.showingOfficeSetup && !m.dirty, "Invalid gateway accepted")
  }
  m.officeGateway = "192.0.2.1 "
  m.officeTarget = "127.0.0.1"
  precondition(m.officeDraft.issue?.section == .wired)
  m.officeTarget = "192.0.2.10"
  m.busy = true
  m.finishOfficeSetup()
  precondition(m.showingOfficeSetup && !m.dirty)
  m.busy = false
  m.finishOfficeSetup()
  let office = m.profiles.last!
  precondition(!m.showingOfficeSetup && m.officeTarget.isEmpty && m.officeGateway.isEmpty && m.dirty)
  precondition(m.section == .wired && office.id == m.selectedID && office.issue == nil)
  precondition(office.wifiFirst && office.dedicated && office.gateway == "192.0.2.1" && office.host == "192.0.2.10")
  m.startProfile(.keepVPN)
  precondition(m.section == .vpn && m.profiles.last?.dedicated == false)
  m.startProfile(.checks)
  precondition(m.section == .checks && m.profiles.last?.wifiFirst == false)
  m.startProfile(.checks)
  precondition(m.profiles.count == profiles.count + 4 && m.savedProfiles == profiles)
  precondition(Set(m.profiles.map(\.id)).count == m.profiles.count)
  precondition(Set(m.profiles.map(\.name)).count == m.profiles.count)
  for draft in m.profiles.suffix(4) {
    precondition(draft.vpns.isEmpty && draft.vpnActionsByName == nil && !draft.usesVPNRoute)
    precondition(draft.proxy == "keep" && draft.tun == "keep" && draft.clashMode == "keep")
    precondition(draft.protectDNS == false && draft.checks == [:])
  }
  precondition(!m.busy && !m.showingPlan && m.probes.isEmpty)
  return Array(m.profiles.suffix(4))
}

func verifyAndRender() throws {
  let app = NSApplication.shared
  app.setActivationPolicy(.accessory)
  LanguageStore.shared.select(.simplified, persist: false)
  verifyApproval()
  precondition(AppLanguage.matching(["zh-HK"]) == .traditional)
  precondition(AppLanguage.matching(["zh-Hans-TW"]) == .simplified)
  precondition(AppLanguage.matching(["es-ES", "ja_JP"]) == .japanese)
  precondition(AppLanguage.matching(["de"]) == .english)
  precondition(L("{1} {0}", "90%", "{0}") == "{0} 90%")
  let priorLanguage = UserDefaults.standard.string(forKey: "LuoshuDisplayLanguage")
  LanguageStore.shared.select(.japanese)
  precondition(LanguageStore().choice == .japanese)
  UserDefaults.standard.set(priorLanguage, forKey: "LuoshuDisplayLanguage")
  LanguageStore.shared.select(.simplified, persist: false)
  let model = Model()
  model.approvalControls = ApprovalFixture().controls
  let directory = URL(fileURLWithPath: model.dataDirectory)
  precondition(directory.lastPathComponent == "isolated-test" && !FileManager.default.fileExists(atPath: directory.path))
  let assets = directory.deletingLastPathComponent().appendingPathComponent("screens")
  try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
  guard let profiles = try model.invoke("profiles").profiles else { fatalError("missing profiles") }
  precondition(profiles.count == 3 && profiles.allSatisfy { $0.issue == nil && $0.checks == [:] && $0.protectDNS == false })
  model.profiles = profiles
  model.savedProfiles = profiles
  model.configurationLoaded = true
  model.firstRun = true
  model.selectedID = profiles.first?.id
  model.create()
  let newScene = model.profiles.last!
  precondition(newScene.issue == nil && model.dirty)
  model.create(copy: newScene)
  precondition(model.profiles.count == 5 && model.profiles.last?.id != newScene.id)
  model.remove(newScene.id)
  model.revert()
  precondition(!model.dirty && model.profiles.count == 3)
  var invalid = newScene
  invalid.dedicated = true
  precondition(invalid.issue?.section == .wired)
  invalid.dedicated = false
  invalid.checks = ["测试": CheckConfig(url: "https://")]
  precondition(invalid.issue?.section == .checks)
  let data = try profiles.map { try model.dictionary($0) }
  _ = try model.invoke("save", payload: ["profiles": data])
  let loaded = try model.invoke("profiles")
  precondition(loaded.profiles == profiles && loaded.profilesMissing == false)
  model.sessionRegistered = true
  model.networkAvailable = true
  model.updatedAt = Date()
  model.status = "已读取当前状态"
  let off = ProxyEndpoint(enabled: false, server: "", port: 0, authenticated: false)
  let disabled = ProxySettings(http: off, https: off, socks: off, pac: PAC(enabled: false, url: ""), discovery: false, bypass: [])
  let vpn = VPNService(id: "office", name: "工作 VPN", status: "Connected")
  model.state = NetworkState(services: [NetworkService(name: "Wi-Fi", device: "en0", active: true)],
    proxies: ["Wi-Fi":disabled], vpns: [vpn], clash: nil, routes: "")
  let icon = Bundle.main.url(forResource: "AppIcon", withExtension: "icns")!
  app.applicationIconImage = NSImage(contentsOf: icon)
  let templateURL = Bundle.main.url(forResource: "MenuBar", withExtension: "svg")!
  precondition(NSImage(contentsOf: templateURL)?.isValid == true)
  let menuIcon = AppDelegate.menuBarIcon()!
  precondition(menuIcon.isTemplate && menuIcon.size == NSSize(width: 18, height: 18))
  // Reuse one offscreen window. Repeatedly ordering new windows on and off
  // screen can exhaust the worker queue before the asynchronous quit check.
  let window = NSWindow(contentRect: NSRect(x: -5000, y: -5000, width: 1030, height: 715),
    styleMask: [.titled, .resizable], backing: .buffered, defer: false)
  window.isReleasedWhenClosed = false
  window.animationBehavior = .none
  defer { window.close() }
  func snapshot<V: View>(_ root: V, _ key: String, _ width: Int = 1030, _ height: Int = 715, dark: Bool = false, switchTo: AppLanguage? = nil) throws {
    let size = NSSize(width: width, height: height)
    window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    let view = NSHostingView(rootView: root.environment(\.controlActiveState, .key))
    window.contentView = view
    window.setContentSize(size)
    window.setFrameOrigin(NSPoint(x: -5000, y: -5000))
    if !window.isVisible { window.makeKeyAndOrderFront(nil) }
    RunLoop.main.run(until: Date().addingTimeInterval(0.22))
    if let language = switchTo {
      LanguageStore.shared.select(language, persist: false)
      RunLoop.main.run(until: Date().addingTimeInterval(0.22))
    }
    view.layoutSubtreeIfNeeded()
    let rect = view.bounds
    precondition(rect.width <= size.width + 1 && rect.height <= size.height + 1, "layout overflow \(key) \(rect)")
    let bitmap = view.bitmapImageRepForCachingDisplay(in: rect)!
    view.cacheDisplay(in: rect, to: bitmap)
    try bitmap.representation(using: .png, properties: [:])!.write(to: assets.appendingPathComponent(key + ".png"))
    window.contentView = nil
  }
  try snapshot(MainView(model: model), "overview")
  model.firstRun = false
  model.profiles[0].name = "办公网络"
  model.profiles[0].vpns = ["office":"on"]
  model.profiles[0].vpnNames = ["office":vpn.name]
  model.profiles[0].dedicated = true
  model.profiles[0].gateway = "192.0.2.1"
  model.profiles[0].host = "192.0.2.10"
  model.profiles[0].checks = ["工作台":CheckConfig(url: "https://example.org", dependency: "company_vpn")]
  model.probes = [Probe(name: "工作台", url: "https://example.org", reachable: true, interface: "en0", gateway: "", detail: "收到 HTTP 200 响应")]
  for section in SceneSection.allCases {
    model.section = section
    try snapshot(MainView(model: model), "compact-\(section)", 842, 550, dark: true)
  }
  let wiredChange = "设置有线专网路由（所有端口）\n192.0.2.10 → 192.0.2.1"
  let changes = ["连接工作 VPN", wiredChange]
  let response = Response(ok: true, changes: changes, needsAdmin: true, planToken: "fixture")
  model.presentPlan(response, for: model.profiles[0])
  let first = model.switchPreview!
  precondition(first.profile.name == "办公网络" && !first.hasNoVPNActions)
  try snapshot(PlanView(model: model, preview: first), "plan", 586, 435)
  let draft = model.profiles
  model.recovery = Recovery(status: "applied", scene: "上次切换")
  model.dismissPlan()
  precondition(model.switchPreview == nil && model.canPreview && !model.busy)
  precondition(model.status == L("已取消切换，未应用任何变更") && model.profiles == draft && model.dirty)
  precondition(model.canRestoreLast && model.recovery?.scene == "上次切换" && model.probes.count == 1)
  model.presentPlan(Response(ok: true, changes: changes, planToken: "new"), for: model.profiles[0])
  let second = model.switchPreview!
  model.applyPlanned(first)
  precondition(!model.busy && model.switchPreview?.id == second.id)
  model.profiles[0].name = "编辑后的场景"
  model.applyPlanned(second)
  precondition(!model.busy && !model.showingPlan && model.error != nil)
  model.profiles[0].name = "办公网络"
  model.error = nil
  model.profiles[0].vpns["office"] = "keep"
  let keepVPN = Response(ok: true, changes: [wiredChange], needsAdmin: true, planToken: "route",
                         target: .init(managedVPNs: []))
  verifyEscape(model, response: keepVPN)
  model.profiles = draft
  model.recovery = nil
  model.status = "1 项证书待核验"
  model.probes = [Probe(name: "工作台", url: "https://example.org", reachable: true, interface: "en0", gateway: "", detail: "收到 TLS 证书，证书验证未通过。", status: "certificate")]
  try snapshot(MainView(model: model), "certificate", 842, 550)
  model.probes = []
  model.recoveryPending = true
  model.error = "上次接管未完成恢复。请打开恢复工具，核对恢复范围。"
  try snapshot(MainView(model: model), "pending", 842, 550)
  model.recoveryPending = false
  model.error = nil
  model.clientSettings.provider = "clash"
  try snapshot(ClientSettingsView(model: model, settings: model.clientSettings), "client", 570, 600)
  model.profiles = []
  try snapshot(MainView(model: model), "empty", 842, 550)
  func catalog(_ language: AppLanguage) throws -> [String: String] {
    let path = Bundle.main.resourceURL!.appendingPathComponent(language.rawValue + ".lproj/Localizable.strings")
    let source = try Data(contentsOf: path)
    return try PropertyListSerialization.propertyList(from: source, format: nil) as! [String: String]
  }
  func tryDecodeState(_ network: NetworkState) -> NetworkState {
    try! JSONDecoder().decode(NetworkState.self, from: JSONEncoder().encode(network))
  }
  let tunnel = VPNService(id: "external:192.0.2.3", name: "utun3 · 192.0.2.3", status: "Connected")
  let other = VPNService(id: "external:198.51.100.8", name: "utun6 · 198.51.100.8", status: "Connected")
  var external = profiles[0]
  external.bindVPN(tunnel.id, to: .primary)
  external.bindVPN(other.id, to: .secondary)
  precondition(external.vpns == profiles[0].vpns && external.vpnNames == profiles[0].vpnNames)
  precondition(external.externalPrimary && external.hasExternalBinding)
  let oldState = NetworkState(services: [], proxies: [:], vpns: [], clash: nil, routes: "")
  precondition(tryDecodeState(oldState).externalTunnels == nil)
  precondition(!VPNInventory(profile: external, state: nil).staleTunnel)
  precondition(VPNInventory(profile: external, state: oldState).staleTunnel)
  var current = oldState
  current.externalTunnels = [tunnel, other]
  let valid = VPNInventory(profile: external, state: tryDecodeState(current))
  precondition(valid.tunnels.count == 2 && !valid.staleTunnel && valid.actionIDs.isEmpty)
  precondition(valid.automaticID(.primary) == nil && valid.automaticID(.secondary) == nil)
  current.externalTunnels = [tunnel, tunnel, other, VPNService(id: "external:bad", name: "invalid", status: "Connected")]
  let ambiguous = VPNInventory(profile: external, state: current)
  precondition(ambiguous.tunnels.count == 1 && ambiguous.staleTunnel)
  current.vpns = [VPNService(id: "a123456", name: "VPN", status: "Connected"),
                  VPNService(id: "b456789", name: "VPN", status: "Connecting")]
  var systemProfile = profiles[0]
  let duplicate = VPNInventory(profile: systemProfile, state: current)
  precondition(duplicate.name("a123456") != duplicate.name("b456789"))
  precondition(duplicate.hasUnstableService && duplicate.automaticID(.primary) == nil)
  systemProfile.vpnNames = ["old-id":"VPN"]
  let retired = VPNInventory(profile: systemProfile, state: current)
  precondition(retired.automaticID(.primary) == "old-id" && retired.isMissing("old-id"))
  let observed = try JSONDecoder().decode(Response.self, from: Data(#"{"ok":true,"observedExternalTunnels":[{"id":"external:192.0.2.3","name":"utun3","status":"Connected","interface":"utun3"}]}"#.utf8))
  precondition(observed.observedExternalTunnels?.first?.id == tunnel.id)
  external.companyRoute = true
  external.companyHost = "198.51.100.10"
  precondition(external.issue == nil)
  func refreshRecovery(_ tool: RecoveryModel) {
    tool.loadStatus()
    precondition(tool.busy && !tool.canStartRecovery)
    let limit = Date().addingTimeInterval(10)
    while tool.busy && Date() < limit { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
    precondition(!tool.busy && tool.error == nil, "Could not read isolated recovery status")
  }
  let original = try catalog(.simplified)
  var starterDrafts: [Profile] = []
  for language in AppLanguage.allCases where language != .system {
    let strings = try catalog(language)
    precondition(!original.isEmpty && strings.keys == original.keys)
    for (key, value) in strings {
      precondition(!value.isEmpty)
      for token in ["{0}", "{1}", "{2}"] {
        precondition(key.components(separatedBy: token).count == value.components(separatedBy: token).count, "Missing placeholder in " + key)
      }
    }
    LanguageStore.shared.select(language, persist: false)
    let path = "i18n/\(language.rawValue)"
    try FileManager.default.createDirectory(at: assets.appendingPathComponent(path), withIntermediateDirectories: true)
    let m = Model()
    let approval = ApprovalFixture()
    m.approvalControls = approval.controls
    precondition(L("络枢") == ["zh-Hans": "络枢", "zh-Hant": "絡樞", "en": "LuoShift", "ja": "LuoShift"][language.rawValue])
    precondition(L("语言") == ["zh-Hans": "语言", "zh-Hant": "語言", "en": "Language", "ja": "言語"][language.rawValue])
    let reloaded = try m.invoke("profiles")
    precondition(reloaded.profiles == profiles, "Changing languages must preserve saved names and addresses")
    m.profiles = profiles
    m.profiles[0].name = L("办公网络")
    m.profiles[1].name = L("家庭网络")
    m.profiles[2].name = L("出差办公")
    m.profiles[0].vpns = ["office":"on"]
    m.profiles[0].vpnNames = ["office":L("工作 VPN")]
    m.profiles[0].bindVPN("office", to: .primary)
    m.profiles[0].dedicated = true
    m.profiles[0].wifiFirst = true
    m.profiles[0].gateway = "192.0.2.1"
    m.profiles[0].host = "192.0.2.10"
    m.profiles[0].checks = [L("协作平台"):CheckConfig(url: "https://portal.example.test", dependency: "company_vpn")]
    m.savedProfiles = m.profiles
    m.selectedID = m.profiles[0].id
    m.networkAvailable = true
    m.configurationLoaded = true
    m.sessionRegistered = true
    m.firstRun = false
    m.updatedAt = Calendar.current.date(bySettingHour: 9, minute: 41, second: 12, of: Date())
    m.status = L("已读取当前状态")
    m.state = NetworkState(services: [
      NetworkService(name: "Wi-Fi", device: "en0", active: true),
      NetworkService(name: "Ethernet", device: "en1", active: true)],
      proxies: ["Wi-Fi":disabled,"Ethernet":disabled],
      vpns: [VPNService(id: "office", name: L("工作 VPN"), status: "Disconnected")], clash: nil, routes: "")
    starterDrafts += verifyStarters(m.profiles)
    m.firstRun = true
    try snapshot(MainView(model: m), path + "/starters", 842, 550)
    m.officeTarget = "192.0.2.10"
    try snapshot(MainView(model: m), path + "/resume", 842, 550, dark: true)
    m.startProfile(.office)
    m.officeGateway = "192.0.2.10"
    try snapshot(OfficeSetupView(model: m), path + "/office-invalid", 500, 460, dark: true)
    m.officeGateway = "192.0.2.1"
    try snapshot(OfficeSetupView(model: m), path + "/office-ready", 500, 440)
    m.showingOfficeSetup = false
    m.officeTarget = ""
    m.officeGateway = ""
    m.firstRun = false
    try snapshot(MainView(model: m), path + "/overview", 1080, 660)
    m.recoveryPending = true
    m.status = L("存在待恢复的网络设置，请手动恢复。")
    try snapshot(MainView(model: m), path + "/pending", 842, 550)
    m.recoveryPending = false
    m.status = L("已读取当前状态")
    for section in SceneSection.allCases {
      m.section = section
      try snapshot(MainView(model: m), path + "/compact-\(section)", 842, 550, dark: true)
    }
    let route = L("设置有线专网路由（所有端口）")+"\n192.0.2.10 → 192.0.2.1"
    m.presentPlan(Response(ok: true, changes: [L("连接工作 VPN"), route], needsAdmin: true, planToken: "fixture",
                           target: .init(managedVPNs: ["office"])), for: m.profiles[0])
    let managed = m.switchPreview!
    precondition(!managed.hasNoVPNActions)
    try snapshot(PlanView(model: m, preview: managed), path + "/plan", 586, 435)
    let approvalPath = "authorization/" + language.rawValue
    try FileManager.default.createDirectory(at: assets.appendingPathComponent(approvalPath), withIntermediateDirectories: true)
    let modes: [(NetworkApprovalState, String)] = [
      (.unavailable, "local"), (.perRequest, "enable"), (.awaitingApproval, "pending"), (.active, "active")
    ]
    for (status, name) in modes {
      approval.status = status
      approval.reuse = status != .perRequest
      m.refreshApproval()
      try snapshot(NetworkApprovalView(model: m).background(Color(nsColor: .windowBackgroundColor)),
                   approvalPath + "/" + name, 550, 490, dark: status == .awaitingApproval)
    }
    try snapshot(PlanView(model: m, preview: managed), approvalPath + "/plan-active", 586, 435)
    m.dismissPlan()
    precondition(approval.registrations == 0 && approval.removals == 0)
    precondition(m.profiles == m.savedProfiles)
    m.profiles[0].vpns["office"] = "keep"
    m.state?.vpns[0].status = "Connected"
    var keep = try JSONDecoder().decode(Response.self, from: Data(
      #"{"ok":true,"target":{"vpns":{"office":true},"managedVPNs":[]},"needsAdmin":true,"planToken":"fixture"}"#.utf8))
    keep.changes = [L("Wi-Fi 优先") + "\nWi-Fi → Ethernet", route]
    m.presentPlan(keep, for: m.profiles[0])
    precondition(m.switchPreview!.hasNoVPNActions)
    try snapshot(PlanView(model: m, preview: m.switchPreview!), path + "/plan-keep", 586, 435, dark: true)
    m.status = L("独立恢复工具已接管，网络操作与维护已暂停。")
    m.dismissPlan()
    precondition(m.status == L("独立恢复工具已接管，网络操作与维护已暂停。"))
    m.presentPlan(Response(ok: true, changes: []), for: m.profiles[0])
    try snapshot(PlanView(model: m, preview: m.switchPreview!), path + "/plan-matched", 586, 230)
    m.dismissPlan()
    precondition(m.status == L("当前设置已符合场景") && m.canPreview)
    m.profiles = m.savedProfiles
    m.state?.vpns[0].status = "Disconnected"
    m.clientSettings.provider = "clash"
    try snapshot(ClientSettingsView(model: m, settings: m.clientSettings), path + "/proxy-client", 570, 600)
    let tool = RecoveryModel()
    precondition(tool.dataDirectory.path == directory.standardizedFileURL.path)
    let operation = directory.appendingPathComponent("operation.json")
    let pending = Data(#"{"systemWritePending":true,"token":"test-pending"}"#.utf8)
    try pending.write(to: operation, options: .withoutOverwriting)
    tool.canRetry = true
    refreshRecovery(tool)
    precondition(tool.authorizationToken == "test-pending")
    precondition(tool.message == L("上次网络修改的结果还没确认。请取消之前的授权请求，或等操作结束后再核验。"))
    for action in RecoveryAction.allCases {
      tool.action = action
      precondition(!tool.canStartRecovery, "Pending authorization must block every recovery mode")
    }
    tool.action = .original
    try snapshot(RecoveryView(model: tool).background(Color(nsColor: .windowBackgroundColor)), path + "/recovery-pending", 680, 520)
    let retained = try Data(contentsOf: operation)
    precondition(retained == pending)
    tool.applyAcknowledgement(["acknowledged": false, "needsAuthorizationConfirmation": true,
                               "pendingOperationToken": "test-pending"])
    precondition(!tool.canStartRecovery && tool.error != nil && tool.authorizationToken == "test-pending")
    try FileManager.default.removeItem(at: operation)
    if language == .simplified {
      tool.applyAcknowledgement(["acknowledged": true, "needsAuthorizationConfirmation": false])
      precondition(tool.canStartRecovery && tool.error == nil && tool.authorizationToken == nil)
      // A missing token must not turn a pending record into permission to retry.
      try Data(#"{"systemWritePending":true}"#.utf8).write(to: operation, options: .withoutOverwriting)
      refreshRecovery(tool)
      precondition(!tool.canStartRecovery && tool.authorizationToken == nil)
      try FileManager.default.removeItem(at: operation)
    }
    refreshRecovery(tool)
    precondition(tool.canStartRecovery && tool.authorizationToken == nil && tool.message == L("请选择恢复方式，确认后执行。"))
    precondition(!FileManager.default.fileExists(atPath: directory.appendingPathComponent("recovery-request.json").path))
    tool.canRetry = false
    tool.checks = [RecoveryCheck(name: L("网络恢复"), status: "not-tested", detail: "")]
    try snapshot(RecoveryView(model: tool).background(Color(nsColor: .windowBackgroundColor)), path + "/recovery", 680, 520)
    let example = Model()
    example.approvalControls = ApprovalFixture().controls
    var work = external
    work.name = L("办公网络")
    work.bindVPN("", to: .secondary)
    work.checks = m.profiles[0].checks
    example.profiles = [work]
    example.savedProfiles = example.profiles
    example.selectedID = work.id
    example.networkAvailable = true
    example.sessionRegistered = true
    example.configurationLoaded = true
    example.section = .vpn
    example.status = L("已读取当前状态")
    example.state = oldState
    example.state?.externalTunnels = [tunnel]
    try snapshot(MainView(model: example), path + "/vpn-external", 1080, 820)
    example.state?.externalTunnels = []
    try snapshot(MainView(model: example), path + "/vpn-unavailable", 1080, 880)
    example.profiles[0].bindVPN("00000000-0000-0000-0000-000000000001", to: .primary)
    example.profiles[0].vpnNames = ["00000000-0000-0000-0000-000000000001":L("工作 VPN")]
    example.profiles[0].vpns = ["00000000-0000-0000-0000-000000000001":"on"]
    example.state?.vpns = [VPNService(id: "00000000-0000-0000-0000-000000000002", name: L("工作 VPN"), status: "Disconnected")]
    try snapshot(MainView(model: example), path + "/vpn-rebind", 842, 550, dark: true)
    if language == .english {
      m.section = .checks
      m.profiles[0].name = "Office {0} 100%"
      m.officeTarget = "192.0.2.10"
      let unsaved = m.profiles
      try snapshot(MainView(model: m), "live-language-switch", 842, 550, switchTo: .japanese)
      precondition(m.profiles == unsaved && m.dirty && m.status == L("已更新界面语言"))
      precondition(m.officeTarget == "192.0.2.10" && m.officeDraft.name == L("双网办公"))
    }
  }
  let unchanged = try model.invoke("profiles")
  precondition(unchanged.profiles == profiles)
  _ = try model.invoke("save", payload: ["profiles": try starterDrafts.map { try model.dictionary($0) }])
  let savedStarters = try model.invoke("profiles")
  precondition(savedStarters.profiles == starterDrafts)
  _ = try model.invoke("save", payload: ["profiles": [try model.dictionary(external)]])
  let savedExternal = try model.invoke("profiles").profiles ?? []
  precondition(savedExternal == [external])
  external.bindVPN("", to: .primary)
  external.bindVPN("", to: .secondary)
  precondition(external.vpnBindings == nil && !external.externalPrimary && !external.hasExternalBinding)
  // "armed" is a pre-mutation journal. Exercise the real Swift -> Python
  // quit path without installing a guard or accessing any network service.
  let file = directory.appendingPathComponent("session.json")
  let journal: [String: Any] = ["id": UUID().uuidString, "status": "armed",
                                "managerPID": Int(ProcessInfo.processInfo.processIdentifier)]
  let originalSession = try JSONSerialization.data(withJSONObject: journal)
  try originalSession.write(to: file, options: .withoutOverwriting)
  LanguageStore.shared.select(.simplified, persist: false)
  let quitting = Model()
  quitting.approvalControls = ApprovalFixture().controls
  quitting.sessionRegistered = true
  quitting.terminating = true
  func attemptCleanup() -> Bool {
    var outcome: Bool?
    quitting.cleanupKeepingVPN { outcome = $0 }
    let deadline = Date().addingTimeInterval(10)
    while outcome == nil && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
    guard let outcome else { fatalError("Isolated cleanup did not finish within 10 seconds") }
    precondition(!quitting.busy && !quitting.refreshing)
    return outcome
  }

  // The saved profile still has both VPN bindings. Only the draft has removed them.
  quitting.savedProfiles = savedExternal
  quitting.profiles = [external]
  quitting.selectedID = external.id
  quitting.recoveryPending = true
  precondition(quitting.dirty)
  let operation = directory.appendingPathComponent("operation.json")
  let pending = Data(#"{"systemWritePending":true,"token":"quit-pending"}"#.utf8)
  try pending.write(to: operation, options: .withoutOverwriting)
  let firstCleanupSucceeded = attemptCleanup()
  precondition(!firstCleanupSucceeded && quitting.recoveryPending, "Pending authorization must block cleanup")
  precondition(quitting.status == L("操作未完成") && quitting.error?.contains("恢复工具") == true)
  precondition(quitting.dirty && quitting.profiles == [external] && quitting.selectedID == external.id)
  precondition(quitting.savedProfiles == savedExternal)
  let persisted = try quitting.invoke("profiles")
  precondition(persisted.profiles == savedExternal)
  let tool = RecoveryModel()
  refreshRecovery(tool)
  precondition(tool.authorizationToken == "quit-pending")
  let retainedSession = try Data(contentsOf: file)
  let retainedOperation = try Data(contentsOf: operation)
  precondition(retainedSession == originalSession && retainedOperation == pending)

  // Remove only the simulated blocker and retry on the same model.
  try FileManager.default.removeItem(at: operation)
  let retrySucceeded = attemptCleanup()
  precondition(retrySucceeded && quitting.error == nil && !quitting.recoveryPending, "Isolated cleanup failed")
  let cleaned = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as! [String: Any]
  precondition(cleaned["status"] as? String == "restored" && cleaned["cleanupRequestedAt"] != nil)
  let count = FileManager.default.enumerator(atPath: assets.path)!.allObjects.compactMap { $0 as? String }.filter { $0.hasSuffix(".png") }.count
  precondition(count >= 112)
  print("PASS preview cancellation and Escape, blocked quit with unsaved edits, isolated cleanup retry, VPN bindings, approval lifecycle, validation, save/reload and \(count) native UI snapshots in four languages")
}
