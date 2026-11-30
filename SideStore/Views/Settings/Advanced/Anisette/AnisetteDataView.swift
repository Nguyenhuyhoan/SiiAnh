
//
//  AnisetteDataView.swift
//  SideStore
//
//  Created by Magesh K on 31/7/26.
//  Copyright © 2026 SideStore. All rights reserved.
//

import SwiftUI
import UniformTypeIdentifiers

// MARK: - 🎨 STANDARD CSS THEME PALETTE (100% APP-WIDE SYNC & PURE BLACK HIGH-CONTRAST TEXT)
private enum AnisetteCSSTheme {
    static let white = Color.white
    static let pureBlack = Color.black                                               // #000000 (Pure black text for maximum contrast)
    static let inputBg = Color(red: 245/255, green: 248/255, blue: 255/255)          // #f5f8ff (Synced with innerRowBackground)
    static let border = Color(red: 220/255, green: 226/255, blue: 236/255)           // #dce2ec (System-wide standard border)
    static let inputBorder = Color(red: 222/255, green: 229/255, blue: 240/255)      // #dee5f0
    static let blue = Color(red: 0/255, green: 123/255, blue: 255/255)               // #007bff
    static let purple = Color(red: 111/255, green: 66/255, blue: 193/255)            // #6f42c1
    static let green = Color(red: 40/255, green: 167/255, blue: 69/255)              // #28a745
    static let danger = Color(red: 220/255, green: 53/255, blue: 69/255)             // #dc3545
    static let textPrimary = Color.black                                             // #000000
    static let textSecondary = Color.black                                           // #000000

    // Main Background Gradient (#f3e0ff -> #e0f7ff)
    static let bgGradientStart = Color(red: 243/255, green: 224/255, blue: 255/255)
    static let bgGradientEnd = Color(red: 224/255, green: 247/255, blue: 255/255)

    // Hero Banner Gradient (rgba(0,123,255,.95) -> rgba(111,66,193,.92))
    static let heroStart = Color(red: 0/255, green: 123/255, blue: 255/255).opacity(0.95)
    static let heroEnd = Color(red: 111/255, green: 66/255, blue: 193/255).opacity(0.92)

    static var accentUnderlineGradient: LinearGradient {
        LinearGradient(
            colors: [blue, purple],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static let cornerRadius: CGFloat = 18.0
    static let innerCornerRadius: CGFloat = 14.0
}

// MARK: - System-Wide Smooth Scale & Bounce Button Style
private struct AnisetteBounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .offset(x: configuration.isPressed ? 3 : 0, y: configuration.isPressed ? -1 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

@MainActor
class AnisetteDataViewModel: ObservableObject {
    @Published var clientInfo: String = ""
    @Published var userAgent: String = ""
    @Published var customDeviceID: String = ""
    @Published var customLocalUserID: String = ""
    @Published var customLocale: String = ""
    @Published var customTimeZone: String = ""
    @Published var customSerialNumber: String = ""
    @Published var customRoutingInfo: String = ""

    @Published var isLoading: Bool = false

    @Published var viewMode: Int = 0 // 0 = Interactive UI, 1 = Raw JSON
    @Published var rawEditableJSON: String = ""
    @Published var serverReturnedHeadersJSON: String = "{}"

    init() {
        Task {
            await loadData()
        }
    }

    func loadData() async {
        let config = await AnisetteConfigManager.shared.loadConfig()
        clientInfo = config.clientInfo
        userAgent = config.userAgent
        customDeviceID = config.customDeviceID ?? ""
        customLocalUserID = config.customLocalUserID ?? ""
        customLocale = config.customLocale ?? ""
        customTimeZone = config.customTimeZone ?? ""
        customSerialNumber = config.customSerialNumber ?? ""
        customRoutingInfo = config.customRoutingInfo ?? ""

        updateRawEditableJSON()

        let serverHeaders = await AnisetteConfigManager.shared.loadServerHeaders()
        if let data = try? JSONSerialization.data(withJSONObject: serverHeaders, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]),
           let str = String(data: data, encoding: .utf8) {
            serverReturnedHeadersJSON = str
        }
    }

    func updateRawEditableJSON() {
        var dict: [String: String] = [
            "clientInfo": clientInfo,
            "userAgent": userAgent
        ]
        if !customDeviceID.isEmpty { dict["customDeviceID"] = customDeviceID }
        if !customLocalUserID.isEmpty { dict["customLocalUserID"] = customLocalUserID }
        if !customLocale.isEmpty { dict["customLocale"] = customLocale }
        if !customTimeZone.isEmpty { dict["customTimeZone"] = customTimeZone }
        if !customSerialNumber.isEmpty { dict["customSerialNumber"] = customSerialNumber }
        if !customRoutingInfo.isEmpty { dict["customRoutingInfo"] = customRoutingInfo }

        if let data = try? JSONSerialization.data(withJSONObject: dict, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]),
           let str = String(data: data, encoding: .utf8) {
            rawEditableJSON = str
        }
    }

    func save() async {
        let currentConfig = await AnisetteConfigManager.shared.loadConfig()
        let config = AnisetteConfig(
            clientInfo: clientInfo,
            userAgent: userAgent,
            customDeviceID: customDeviceID.isEmpty ? nil : customDeviceID,
            customLocalUserID: customLocalUserID.isEmpty ? nil : customLocalUserID,
            customLocale: customLocale.isEmpty ? nil : customLocale,
            customTimeZone: customTimeZone.isEmpty ? nil : customTimeZone,
            customXcodeVersion: currentConfig.customXcodeVersion,
            customSerialNumber: customSerialNumber.isEmpty ? nil : customSerialNumber,
            customRoutingInfo: customRoutingInfo.isEmpty ? nil : customRoutingInfo
        )
        await AnisetteConfigManager.shared.saveConfig(config)
        updateRawEditableJSON()
        showToast(text: "Configuration saved successfully!")
    }

    func saveRawJSON() async {
        guard let data = rawEditableJSON.data(using: .utf8) else {
            showToast(text: "Data Encoding Error", detailText: "Failed to encode JSON string to UTF-8 format.")
            return
        }

        do {
            let config = try Foundation.JSONDecoder().decode(AnisetteConfig.self, from: data)

            clientInfo = config.clientInfo
            userAgent = config.userAgent
            customDeviceID = config.customDeviceID ?? ""
            customLocalUserID = config.customLocalUserID ?? ""
            customLocale = config.customLocale ?? ""
            customTimeZone = config.customTimeZone ?? ""
            customSerialNumber = config.customSerialNumber ?? ""
            customRoutingInfo = config.customRoutingInfo ?? ""

            await AnisetteConfigManager.shared.saveConfig(config)
            updateRawEditableJSON()
            showToast(text: "JSON configuration saved successfully!")
        } catch {
            showToast(text: "Invalid JSON structure", error: error)
        }
    }

    func reset() async {
        let config = await AnisetteConfigManager.shared.resetToDefaults()
        clientInfo = config.clientInfo
        userAgent = config.userAgent
        customDeviceID = ""
        customLocalUserID = ""
        customLocale = ""
        customTimeZone = ""
        customSerialNumber = ""
        customRoutingInfo = ""
        updateRawEditableJSON()
        await save()
        showToast(text: "Restored to default configuration.")
    }

    func importJSON(url: URL) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let gotAccess = url.startAccessingSecurityScopedResource()
            defer {
                if gotAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            let config = try await AnisetteConfigManager.shared.importFromFile(url: url)
            clientInfo = config.clientInfo
            userAgent = config.userAgent
            customDeviceID = config.customDeviceID ?? ""
            customLocalUserID = config.customLocalUserID ?? ""
            customLocale = config.customLocale ?? ""
            customTimeZone = config.customTimeZone ?? ""
            customSerialNumber = config.customSerialNumber ?? ""
            customRoutingInfo = config.customRoutingInfo ?? ""
            updateRawEditableJSON()
            showToast(text: "Configuration imported successfully!", detailText: url.lastPathComponent)
        } catch {
            showToast(text: "Failed to import configuration", error: error)
        }
    }

    func exportJSON() async -> URL? {
        guard let data = await AnisetteConfigManager.shared.exportConfigData() else { return nil }
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("anisette-config.json")
        do {
            try data.write(to: tempURL, options: .atomic)
            return tempURL
        } catch {
            showToast(text: "Failed to export configuration", error: error)
            return nil
        }
    }

    func fetchFreshFromServer() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let activeServer = UserDefaults.standard.menuAnisetteURL
            guard !activeServer.isEmpty, let url = URL(string: activeServer) else {
                throw NSError(domain: "AnisetteDataViewModel", code: -1, userInfo: [NSLocalizedDescriptionKey: "No active Anisette server URL is configured."])
            }

            let clientInfoURL = url.appendingPathComponent("v3").appendingPathComponent("client_info")
            var request = URLRequest(url: clientInfoURL)
            request.timeoutInterval = 10

            let (data, _) = try await URLSession.shared.data(for: request)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: String] else {
                throw NSError(domain: "AnisetteDataViewModel", code: -2, userInfo: [NSLocalizedDescriptionKey: "Server response is not in a valid JSON format."])
            }

            await AnisetteConfigManager.shared.saveServerHeaders(json)

            let serverHeaders = await AnisetteConfigManager.shared.loadServerHeaders()
            if let data = try? JSONSerialization.data(withJSONObject: serverHeaders, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]),
               let str = String(data: data, encoding: .utf8) {
                serverReturnedHeadersJSON = str
            }

            showToast(text: "Fetched configuration from server!", detailText: url.host)
        } catch {
            showToast(text: "Failed to fetch from server", error: error)
        }
    }

    func loadServerHeadersIntoOverrides() async {
        let serverHeaders = await AnisetteConfigManager.shared.loadServerHeaders()
        guard !serverHeaders.isEmpty else {
            showToast(text: "No server data available", detailText: "Please tap Fetch from server first.")
            return
        }

        func getValue(forKeys keys: [String]) -> String? {
            for key in keys {
                if let val = serverHeaders[key] {
                    return val
                }
            }
            return nil
        }

        if let val = getValue(forKeys: ["client_info", "clientInfo", "X-Mme-Client-Info"]) {
            clientInfo = val
        }
        if let val = getValue(forKeys: ["user_agent", "userAgent", "User-Agent"]) {
            userAgent = val
        }
        if let val = getValue(forKeys: ["custom_device_id", "customDeviceID", "X-Mme-Device-Id", "deviceUniqueIdentifier"]) {
            customDeviceID = val
        }
        if let val = getValue(forKeys: ["custom_local_user_id", "customLocalUserID", "X-Apple-I-MD-LU", "localUserID"]) {
            customLocalUserID = val
        }
        if let val = getValue(forKeys: ["custom_locale", "customLocale", "X-Apple-Locale", "locale"]) {
            customLocale = val
        }
        if let val = getValue(forKeys: ["custom_time_zone", "customTimeZone", "X-Apple-I-TimeZone", "timeZone"]) {
            customTimeZone = val
        }
        if let val = getValue(forKeys: ["custom_serial_number", "customSerialNumber", "X-Apple-I-SRL-NO", "serialNumber"]) {
            customSerialNumber = val
        }
        if let val = getValue(forKeys: ["custom_routing_info", "customRoutingInfo", "X-Apple-I-MD-RINFO", "routingInfo"]) {
            customRoutingInfo = val
        }

        await save()
        showToast(text: "Applied server data to configuration!")
    }

    func showToast(text: String, detailText: String? = nil, error: Error? = nil) {
        let toast: ToastView
        if let error = error {
            toast = ToastView(error: error, opensLog: true)
        } else {
            toast = ToastView(text: text, detailText: detailText)
        }

        if let presentingVC = UIApplication.shared.topViewController() {
            toast.show(in: presentingVC)
        }
    }
}

struct AnisetteDataView: View {
    @StateObject private var viewModel = AnisetteDataViewModel()
    @State private var showingResetAlert = false
    @State private var showingFileImporter = false
    @State private var showingServerHeaders = false
    @State private var isCopiedServer = false
    @State private var exportURL: URL? = nil
    @State private var animateHero = false

    var body: some View {
        ZStack {
            // Persistent app-wide synchronized background gradient
            LinearGradient(
                gradient: Gradient(colors: [AnisetteCSSTheme.bgGradientStart, AnisetteCSSTheme.bgGradientEnd]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // Top spacing for the floating circular Back button in SettingsViewController
                    Spacer().frame(height: 22)

                    // Hero Banner block synced with core UI
                    heroBanner

                    // View mode switcher (High-contrast Custom Segmented Control)
                    modeSwitcher

                    if viewModel.viewMode == 0 {
                        // SECTION 1: PRIMARY CLIENT INFORMATION
                        VStack(alignment: .leading, spacing: 10) {
                            sectionHeader("PRIMARY CLIENT INFORMATION", icon: "desktopcomputer")

                            cssCard {
                                headerFieldRow(
                                    title: "Client Info",
                                    headerKey: "X-Mme-Client-Info",
                                    text: $viewModel.clientInfo,
                                    placeholder: AppConstants.Anisette.defaultClientInfo,
                                    isMultiline: true
                                )

                                divider

                                headerFieldRow(
                                    title: "User Agent",
                                    headerKey: "User-Agent",
                                    text: $viewModel.userAgent,
                                    placeholder: AppConstants.Anisette.defaultUserAgent,
                                    isMultiline: true
                                )
                            }
                        }

                        // SECTION 2: DEVICE & IDENTITY
                        VStack(alignment: .leading, spacing: 10) {
                            sectionHeader("DEVICE & IDENTITY", icon: "iphone.gen3")

                            cssCard {
                                headerFieldRow(
                                    title: "Device UUID",
                                    headerKey: "X-Mme-Device-Id",
                                    text: $viewModel.customDeviceID,
                                    placeholder: "System-generated device UUID"
                                )

                                divider

                                headerFieldRow(
                                    title: "Local User ID",
                                    headerKey: "X-Apple-I-MD-LU",
                                    text: $viewModel.customLocalUserID,
                                    placeholder: "0"
                                )

                                divider

                                headerFieldRow(
                                    title: "Device Serial Number",
                                    headerKey: "X-Apple-I-SRL-NO",
                                    text: $viewModel.customSerialNumber,
                                    placeholder: AppConstants.Anisette.defaultDeviceSerialNumber
                                )

                                divider

                                headerFieldRow(
                                    title: "Routing Info",
                                    headerKey: "X-Apple-I-MD-RINFO",
                                    text: $viewModel.customRoutingInfo,
                                    placeholder: "17106176"
                                )
                            }
                        }

                        // SECTION 3: ENVIRONMENT & LOCALE
                        VStack(alignment: .leading, spacing: 10) {
                            sectionHeader("ENVIRONMENT & LOCALE", icon: "globe.asia.australia.fill")

                            cssCard {
                                headerFieldRow(
                                    title: "Language & Region (Locale)",
                                    headerKey: "X-Apple-Locale",
                                    text: $viewModel.customLocale,
                                    placeholder: "en_US"
                                )

                                divider

                                headerFieldRow(
                                    title: "System Time Zone",
                                    headerKey: "X-Apple-I-TimeZone",
                                    text: $viewModel.customTimeZone,
                                    placeholder: "e.g., UTC, America/New_York",
                                    autocapitalization: .allCharacters
                                )
                            }
                        }

                        // SECTION 4: DYNAMIC SECURITY TOKENS (READ-ONLY INFO)
                        VStack(alignment: .leading, spacing: 10) {
                            sectionHeader("DYNAMIC SECURITY TOKENS (AUTO-COMPUTED)", icon: "key.shield.fill")

                            cssCard {
                                infoTokenRow(
                                    title: "One-Time Password (OTP)",
                                    headerKey: "X-Apple-I-MD",
                                    subtitle: "HMAC hash dynamically computed per request by the ADI engine"
                                )

                                divider

                                infoTokenRow(
                                    title: "Machine ID",
                                    headerKey: "X-Apple-I-MD-M",
                                    subtitle: "Hardware identifier extracted from adi.pb and device profile"
                                )

                                divider

                                infoTokenRow(
                                    title: "Client Time",
                                    headerKey: "X-Apple-I-Client-Time",
                                    subtitle: "ISO8601 UTC timestamp synchronized with OTP generation"
                                )
                            }
                        }

                        // SAVE CUSTOM CONFIGURATION BUTTON
                        SwiftUI.Button {
                            Task {
                                await viewModel.save()
                            }
                        } label: {
                            HStack {
                                Spacer()
                                Label("Save Custom Configuration", systemImage: "checkmark.circle.fill")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.white)
                                Spacer()
                            }
                            .frame(height: 52)
                            .background(
                                LinearGradient(
                                    gradient: Gradient(colors: [AnisetteCSSTheme.blue, AnisetteCSSTheme.purple]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: AnisetteCSSTheme.cornerRadius, style: .continuous))
                            .shadow(color: AnisetteCSSTheme.blue.opacity(0.28), radius: 10, x: 0, y: 5)
                        }
                        .buttonStyle(AnisetteBounceButtonStyle())
                        .disabled(viewModel.clientInfo.isEmpty || viewModel.userAgent.isEmpty)
                        .opacity((viewModel.clientInfo.isEmpty || viewModel.userAgent.isEmpty) ? 0.5 : 1.0)

                    } else {
                        // RAW JSON VIEW MODE
                        VStack(alignment: .leading, spacing: 10) {
                            sectionHeader("RAW JSON CONFIGURATION DATA", icon: "curlybraces.square.fill")

                            cssCard {
                                VStack(spacing: 14) {
                                    customTextEditor(text: $viewModel.rawEditableJSON, minHeight: 310)

                                    SwiftUI.Button {
                                        Task {
                                            await viewModel.saveRawJSON()
                                        }
                                    } label: {
                                        HStack {
                                            Spacer()
                                            Label("Save Raw JSON", systemImage: "square.and.arrow.down.fill")
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(.white)
                                            Spacer()
                                        }
                                        .frame(height: 50)
                                        .background(
                                            LinearGradient(
                                                gradient: Gradient(colors: [AnisetteCSSTheme.blue, AnisetteCSSTheme.purple]),
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous))
                                        .shadow(color: AnisetteCSSTheme.blue.opacity(0.25), radius: 8, x: 0, y: 4)
                                    }
                                    .buttonStyle(AnisetteBounceButtonStyle())
                                    .disabled(viewModel.rawEditableJSON.isEmpty)
                                    .opacity(viewModel.rawEditableJSON.isEmpty ? 0.5 : 1.0)
                                }
                                .padding(16)
                            }
                        }
                    }

                    // REMOTE SERVER SYNC SECTION (VISIBLE ONLY WHEN ON-DEVICE ANISETTE IS DISABLED)
                    if !UserDefaults.standard.useOnDeviceAnisette {
                        VStack(alignment: .leading, spacing: 10) {
                            sectionHeader("SYNC FROM ANISETTE SERVER", icon: "server.rack")

                            cssCard {
                                DisclosureGroup(isExpanded: $showingServerHeaders) {
                                    VStack(alignment: .leading, spacing: 12) {
                                        divider.padding(.horizontal, -16)

                                        HStack {
                                            Text("Server: \(URL(string: UserDefaults.standard.menuAnisetteURL)?.host ?? "Active")")
                                                .font(.system(size: 13.5, weight: .bold))
                                                .foregroundColor(AnisetteCSSTheme.purple)
                                            Spacer()
                                            SwiftUI.Button {
                                                #if !os(tvOS)
                                                UIPasteboard.general.string = viewModel.serverReturnedHeadersJSON
                                                #endif
                                                withAnimation { isCopiedServer = true }
                                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                                    withAnimation { isCopiedServer = false }
                                                }
                                            } label: {
                                                HStack(spacing: 5) {
                                                    Image(systemName: isCopiedServer ? "checkmark" : "doc.on.doc")
                                                    Text(isCopiedServer ? "Copied" : "Copy")
                                                }
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundColor(isCopiedServer ? AnisetteCSSTheme.green : AnisetteCSSTheme.blue)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background((isCopiedServer ? AnisetteCSSTheme.green : AnisetteCSSTheme.blue).opacity(0.12))
                                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            }
                                            .buttonStyle(AnisetteBounceButtonStyle())
                                        }

                                        ScrollView(.horizontal, showsIndicators: true) {
                                            Text(viewModel.serverReturnedHeadersJSON)
                                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                                .foregroundColor(AnisetteCSSTheme.pureBlack)
                                                .padding(12)
                                                .background(AnisetteCSSTheme.inputBg)
                                                .clipShape(RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous)
                                                        .stroke(AnisetteCSSTheme.inputBorder, lineWidth: 1.1)
                                                )
                                        }

                                        SwiftUI.Button {
                                            Task {
                                                await viewModel.loadServerHeadersIntoOverrides()
                                            }
                                        } label: {
                                            HStack {
                                                Spacer()
                                                Label("Apply to Current Configuration", systemImage: "square.and.arrow.down.on.square")
                                                    .font(.system(size: 15, weight: .bold))
                                                    .foregroundColor(.white)
                                                Spacer()
                                            }
                                            .frame(height: 46)
                                            .background(AnisetteCSSTheme.blue)
                                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                        }
                                        .buttonStyle(AnisetteBounceButtonStyle())
                                        .disabled(viewModel.serverReturnedHeadersJSON == "{}" || viewModel.serverReturnedHeadersJSON.isEmpty)
                                    }
                                    .padding(.top, 10)
                                } label: {
                                    HStack {
                                        Label("Sync server configuration", systemImage: "network")
                                            .font(.system(size: 15.5, weight: .bold))
                                            .foregroundColor(AnisetteCSSTheme.pureBlack)
                                        Spacer()
                                        SwiftUI.Button {
                                            Task {
                                                await viewModel.fetchFreshFromServer()
                                                withAnimation { showingServerHeaders = true }
                                            }
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: "arrow.clockwise")
                                                Text("Fetch")
                                            }
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(AnisetteCSSTheme.blue)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .background(AnisetteCSSTheme.blue.opacity(0.12))
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .stroke(AnisetteCSSTheme.blue.opacity(0.3), lineWidth: 1)
                                            )
                                        }
                                        .buttonStyle(.borderless)
                                    }
                                }
                                .accentColor(AnisetteCSSTheme.blue)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                            }
                        }
                    }

                    // FILE OPERATIONS & RESET SECTION
                    VStack(alignment: .leading, spacing: 10) {
                        sectionHeader("CONFIGURATION MANAGEMENT & RESET", icon: "folder.fill.badge.gearshape")

                        cssCard {
                            SwiftUI.Button {
                                #if !os(tvOS)
                                showingFileImporter = true
                                #else
                                if let topVC = UIApplication.shared.topViewController() {
                                    TVWebFileTransferManager.shared.startImport(
                                        acceptedExtensions: ["json"],
                                        title: "Import Anisette Configuration JSON",
                                        presentingVC: topVC
                                    ) { fileURL in
                                        guard let fileURL = fileURL else { return }
                                        Task {
                                            await viewModel.importJSON(url: fileURL)
                                        }
                                    }
                                }
                                #endif
                            } label: {
                                HStack {
                                    Label("Import Configuration from JSON", systemImage: "square.and.arrow.down")
                                        .font(.system(size: 15.5, weight: .bold))
                                        .foregroundColor(AnisetteCSSTheme.pureBlack)
                                    Spacer()
                                    ZStack {
                                        Circle()
                                            .fill(AnisetteCSSTheme.blue.opacity(0.14))
                                            .frame(width: 30, height: 30)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(AnisetteCSSTheme.blue)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .frame(height: 52)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(AnisetteBounceButtonStyle())

                            divider

                            SwiftUI.Button {
                                Task {
                                    if let url = await viewModel.exportJSON() {
                                        exportURL = url
                                    }
                                }
                            } label: {
                                HStack {
                                    Label("Export Configuration to JSON", systemImage: "square.and.arrow.up")
                                        .font(.system(size: 15.5, weight: .bold))
                                        .foregroundColor(AnisetteCSSTheme.pureBlack)
                                    Spacer()
                                    ZStack {
                                        Circle()
                                            .fill(AnisetteCSSTheme.blue.opacity(0.14))
                                            .frame(width: 30, height: 30)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(AnisetteCSSTheme.blue)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .frame(height: 52)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(AnisetteBounceButtonStyle())

                            divider

                            SwiftUI.Button(role: .destructive) {
                                showingResetAlert = true
                            } label: {
                                HStack {
                                    Label("Reset to Defaults", systemImage: "arrow.circlepath")
                                        .font(.system(size: 15.5, weight: .bold))
                                        .foregroundColor(AnisetteCSSTheme.danger)
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .frame(height: 52)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(AnisetteBounceButtonStyle())
                            .alert("Reset to Defaults?", isPresented: $showingResetAlert) {
                                SwiftUI.Button("Reset", role: .destructive) {
                                    Task {
                                        await viewModel.reset()
                                    }
                                }
                                SwiftUI.Button("Cancel", role: .cancel) {}
                            } message: {
                                Text("This action will restore all Anisette Client configuration parameters back to their recommended initial defaults.")
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
            }
        }
        // Lock Light Mode environment for this View so TextField/TextEditor text stays crisp pure black
        .preferredColorScheme(.light)
        .environment(\.colorScheme, .light)
        .navigationTitle("")
        #if !os(tvOS)
        .navigationBarHidden(true)
        #endif
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                animateHero = true
            }
        }
        .overlay(
            Group {
                if viewModel.isLoading {
                    ProgressView("Processing...")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(AnisetteCSSTheme.blue)
                        .padding(22)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(AnisetteCSSTheme.white)
                                .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 4)
                        )
                }
            }
        )
        #if !os(tvOS)
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    Task {
                        await viewModel.importJSON(url: url)
                    }
                }
            case .failure(let error):
                viewModel.showToast(text: "Failed to select file", error: error)
            }
        }
        #endif
        .sheet(isPresented: Binding<Bool>(
            get: { exportURL != nil },
            set: { if !$0 { exportURL = nil } }
        )) {
            if let url = exportURL {
                ActivityViewController(activityItems: [url])
            }
        }
    }

    // MARK: - 💎 CSS THEME SYNCHRONIZED UI COMPONENTS (HIGH CONTRAST)

    private var heroBanner: some View {
        ZStack(alignment: .topTrailing) {
            Circle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 110, height: 110)
                .offset(x: 32, y: -42)

            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 30, height: 30)
                        Image(systemName: "person.badge.shield.checkmark.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }

                    Text("Anisette Configuration")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .shadow(color: Color.black.opacity(0.28), radius: 4, x: 0, y: 2)
                }

                Text("Customize device identity & synchronize Apple ID authentication parameters")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.96))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 16)
        }
        .background(
            LinearGradient(
                gradient: Gradient(colors: [AnisetteCSSTheme.heroStart, AnisetteCSSTheme.heroEnd]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: AnisetteCSSTheme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AnisetteCSSTheme.cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.32), lineWidth: 1.2)
        )
        .shadow(color: AnisetteCSSTheme.blue.opacity(0.26), radius: 14, x: 0, y: 7)
        .opacity(animateHero ? 1.0 : 0.0)
        .offset(y: animateHero ? 0 : -10)
    }

    /// Custom-built Interactive / Raw JSON view mode switcher ensuring maximum readability and contrast
    private var modeSwitcher: some View {
        HStack(spacing: 8) {
            modeTabButton(title: "Interactive UI", icon: "slider.horizontal.3", tag: 0)
            modeTabButton(title: "Raw JSON", icon: "curlybraces", tag: 1)
        }
        .padding(6)
        .background(AnisetteCSSTheme.white)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AnisetteCSSTheme.border, lineWidth: 1.1)
        )
        .shadow(color: AnisetteCSSTheme.blue.opacity(0.08), radius: 10, x: 0, y: 4)
    }

    private func modeTabButton(title: String, icon: String, tag: Int) -> some View {
        let isSelected = viewModel.viewMode == tag
        return SwiftUI.Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                viewModel.viewMode = tag
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                Text(title)
                    .font(.system(size: 14, weight: .bold))
            }
            .foregroundColor(isSelected ? .white : AnisetteCSSTheme.pureBlack)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(
                Group {
                    if isSelected {
                        LinearGradient(
                            gradient: Gradient(colors: [AnisetteCSSTheme.blue, AnisetteCSSTheme.purple]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    } else {
                        AnisetteCSSTheme.inputBg
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? Color.clear : AnisetteCSSTheme.inputBorder, lineWidth: 1)
            )
        }
        .buttonStyle(AnisetteBounceButtonStyle())
    }

    private func sectionHeader(_ title: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                        .fill(AnisetteCSSTheme.blue.opacity(0.14))
                        .frame(width: 22, height: 22)
                    Image(systemName: icon)
                        .font(.system(size: 11.5, weight: .heavy))
                        .foregroundColor(AnisetteCSSTheme.blue)
                }

                Text(title)
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundColor(AnisetteCSSTheme.blue)
            }

            RoundedRectangle(cornerRadius: 1.75)
                .fill(AnisetteCSSTheme.accentUnderlineGradient)
                .frame(width: 38, height: 3.5)
        }
        .padding(.horizontal, 4)
    }

    private func cssCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(AnisetteCSSTheme.white)
        .clipShape(RoundedRectangle(cornerRadius: AnisetteCSSTheme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AnisetteCSSTheme.cornerRadius, style: .continuous)
                .stroke(AnisetteCSSTheme.border, lineWidth: 1.1)
        )
        .shadow(color: AnisetteCSSTheme.blue.opacity(0.09), radius: 14, x: 0, y: 6)
    }

    @ViewBuilder
    private func customTextEditor(text: Binding<String>, minHeight: CGFloat) -> some View {
        #if !os(tvOS)
        if #available(iOS 16.0, *) {
            TextEditor(text: text)
                .scrollContentBackground(.hidden)
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundColor(AnisetteCSSTheme.pureBlack)
                .frame(minHeight: minHeight)
                .padding(10)
                .background(AnisetteCSSTheme.inputBg)
                .clipShape(RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous)
                        .stroke(AnisetteCSSTheme.inputBorder, lineWidth: 1.1)
                )
        } else {
            TextEditor(text: text)
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundColor(AnisetteCSSTheme.pureBlack)
                .frame(minHeight: minHeight)
                .padding(10)
                .background(AnisetteCSSTheme.inputBg)
                .clipShape(RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous)
                        .stroke(AnisetteCSSTheme.inputBorder, lineWidth: 1.1)
                )
        }
        #else
        TextField("", text: text)
            .font(.system(size: 14, weight: .semibold, design: .monospaced))
            .foregroundColor(AnisetteCSSTheme.pureBlack)
            .padding(10)
            .background(AnisetteCSSTheme.inputBg)
            .clipShape(RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous))
        #endif
    }

    private func headerFieldRow(
        title: String,
        headerKey: String,
        text: Binding<String>,
        placeholder: String,
        isMultiline: Bool = false,
        autocapitalization: UITextAutocapitalizationType = .none
    ) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 8) {
                Text(title)
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundColor(AnisetteCSSTheme.pureBlack)
                Spacer()
                Text(headerKey)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(AnisetteCSSTheme.purple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AnisetteCSSTheme.purple.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }

            if isMultiline {
                customTextEditor(text: text, minHeight: 72)
            } else {
                TextField(placeholder, text: text)
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundColor(AnisetteCSSTheme.pureBlack)
                    .autocapitalization(autocapitalization)
                    .disableAutocorrection(true)
                    .padding(12)
                    .background(AnisetteCSSTheme.inputBg)
                    .clipShape(RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: AnisetteCSSTheme.innerCornerRadius, style: .continuous)
                            .stroke(AnisetteCSSTheme.inputBorder, lineWidth: 1.1)
                    )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func infoTokenRow(title: String, headerKey: String, subtitle: String) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .center, spacing: 8) {
                    Text(title)
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(AnisetteCSSTheme.pureBlack)
                    Spacer()
                    Text(headerKey)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(AnisetteCSSTheme.blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AnisetteCSSTheme.blue.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                Text(subtitle)
                    .font(.system(size: 12.8, weight: .medium))
                    .foregroundColor(AnisetteCSSTheme.pureBlack)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var divider: some View {
        Rectangle()
            .fill(AnisetteCSSTheme.border)
            .frame(height: 1.0)
            .padding(.horizontal, 16)
    }
}
