
//
//  UserCustomizationsView.swift
//  SideStore
//
//  Created by Magesh K on 8/2/26.
//  Copyright © 2026 SideStore. All rights reserved.
//

import SwiftUI
import Minimuxer

// MARK: - 🎨 STANDARD CSS THEME PALETTE (100% SYNCED ACROSS THE ENTIRE APP & PURE BLACK TEXT)
private enum CustomizationsCSSTheme {
    static let white = Color.white
    static let pureBlack = Color.black                                               // #000000 (Pure black text for absolute contrast)
    static let light = Color(red: 245/255, green: 248/255, blue: 255/255)            // #f5f8ff (Synced with innerRowBackground)
    static let border = Color(red: 220/255, green: 226/255, blue: 236/255)           // #dce2ec (System-wide standard border)
    static let innerBorder = Color(red: 222/255, green: 229/255, blue: 240/255)      // #dee5f0
    static let blue = Color(red: 0/255, green: 123/255, blue: 255/255)               // #007bff
    static let purple = Color(red: 111/255, green: 66/255, blue: 193/255)            // #6f42c1
    static let green = Color(red: 40/255, green: 167/255, blue: 69/255)              // #28a745
    static let magenta = Color(red: 255/255, green: 0/255, blue: 255/255)            // #ff00ff
    static let red = Color(red: 220/255, green: 53/255, blue: 69/255)                // #dc3545
    static let darkText = Color.black                                                // #000000
    static let secondaryText = Color.black                                           // #000000

    // Gradient Background (#f3e0ff -> #e0f7ff) identical to CSSGradientBackgroundView
    static let bgGradientStart = Color(red: 243/255, green: 224/255, blue: 255/255)
    static let bgGradientEnd = Color(red: 224/255, green: 247/255, blue: 255/255)

    static var pageBackgroundGradient: LinearGradient {
        LinearGradient(
            colors: [bgGradientStart, bgGradientEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // Hero Banner Gradient (rgba(0,123,255,.95) -> rgba(111,66,193,.92))
    static let heroStart = Color(red: 0/255, green: 123/255, blue: 255/255).opacity(0.95)
    static let heroEnd = Color(red: 111/255, green: 66/255, blue: 193/255).opacity(0.92)

    static var heroGradient: LinearGradient {
        LinearGradient(
            colors: [heroStart, heroEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var accentUnderlineGradient: LinearGradient {
        LinearGradient(
            colors: [blue, purple],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static let cornerRadius: CGFloat = 18.0
    static let innerCornerRadius: CGFloat = 14.0
    static let cardShadow = Color(red: 0/255, green: 123/255, blue: 255/255).opacity(0.09)
}

// MARK: - Smooth system-wide press-shrink bounce button style
private struct CustomizationsBounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .offset(x: configuration.isPressed ? 3 : 0, y: configuration.isPressed ? -1 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

struct UserCustomizationsView: View {
    @State private var selectedBackend: GatewayBackend = selectedGatewayBackendCache
    @State private var useOnDeviceAnisette: Bool = UserDefaults.standard.useOnDeviceAnisette
    @State private var showAnisetteRestartConfirmation: Bool = false
    @State private var customizeInfoPlist: Bool = UserDefaults.standard.customizeInfoPlist
    @State private var customizeAppId: Bool = UserDefaults.standard.customizeAppId
    @State private var customizeAppIcon: Bool = UserDefaults.standard.customizeAppIcon
    @State private var customizeAppExtensions: AppExtensionCustomization = UserDefaults.standard.customizeAppExtensions
    @State private var appImportSourceMode: AppImportSourceMode = UserDefaults.standard.appImportSourceMode
    @State private var isInstallConfirmationEnabled: Bool = UserDefaults.standard.isInstallConfirmationEnabled
    @State private var isClearCustomizationsOnUninstallEnabled: Bool = UserDefaults.standard.isClearCustomizationsOnUninstallEnabled
    @State private var isAutoLaunchAppAfterInstallEnabled: Bool = UserDefaults.standard.isAutoLaunchAppAfterInstallEnabled
    @State private var autoFixAppGroupIDs: Bool = UserDefaults.standard.autoFixAppGroupIDs
    @State private var pendingBackendOption: GatewayBackend? = nil
    @State private var showBackendRestartConfirmation: Bool = false
    @State private var appVerificationDisabled: Bool = UserDefaults.standard.appVerificationDisabled
    @State private var isBundleIDVerificationEnabled: Bool = UserDefaults.standard.isBundleIDVerificationEnabled
    @State private var isiOSVersionVerificationEnabled: Bool = UserDefaults.standard.isiOSVersionVerificationEnabled
    @State private var isAppVersionVerificationEnabled: Bool = UserDefaults.standard.isAppVersionVerificationEnabled
    @State private var permissionCheckingDisabled: Bool = UserDefaults.standard.permissionCheckingDisabled
    @State private var isCellularRefreshEnabled: Bool = UserDefaults.standard.isCellularRefreshEnabled
    @State private var turnOnDataShortcutName: String = UserDefaults.standard.turnOnDataShortcutName
    @State private var turnOffDataShortcutName: String = UserDefaults.standard.turnOffDataShortcutName

    @State private var isFreeAccount: Bool = false
    @State private var animateHero: Bool = false

    struct EditDialogState: Identifiable {
        let id = UUID()
        let title: String
        let message: String
        let placeholder: String
        let keyboardType: UIKeyboardType
        let onSave: (String) -> Void
    }

    @State private var editDialog: EditDialogState? = nil
    @State private var editingValueText: String = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Hero Banner synced with the Settings Tab
                heroBannerView

                // Section 1: ANISETTE PROVISIONING DATA
                VStack(alignment: .leading, spacing: 10) {
                    sectionHeader(title: "ANISETTE PROVISIONING DATA", icon: "person.badge.shield.checkmark.fill")
                    
                    sectionCard {
                        toggleRow(
                            title: "On-Device Anisette",
                            subtitle: "Run the provisioning emulator directly on-device instead of using a remote server",
                            isOn: Binding(
                                get: { useOnDeviceAnisette },
                                set: { newValue in
                                    useOnDeviceAnisette = newValue
                                    showAnisetteRestartConfirmation = true
                                }
                            )
                        )
                        
                        divider
                        
                        NavigationLink(destination: AnisetteDataView()) {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Anisette Client Configuration")
                                        .font(.system(size: 15.5, weight: .bold))
                                        .foregroundColor(CustomizationsCSSTheme.pureBlack)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text("View and manage device identity headers and Anisette provisioning data")
                                        .font(.system(size: 12.2, weight: .medium))
                                        .foregroundColor(CustomizationsCSSTheme.pureBlack)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer()
                                ZStack {
                                    Circle()
                                        .fill(CustomizationsCSSTheme.blue.opacity(0.14))
                                        .frame(width: 34, height: 34)
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(CustomizationsCSSTheme.blue)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(minHeight: 54)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(CustomizationsBounceButtonStyle())
                        
                        divider
                        
                        SwiftUI.Button(role: .destructive) {
                            presentResetAdiDialog()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Reset adi.pb Data")
                                        .font(.system(size: 15.5, weight: .bold))
                                        .foregroundColor(CustomizationsCSSTheme.magenta)
                                    Text("Remove local Anisette provisioning data from the Keychain")
                                        .font(.system(size: 12.2, weight: .medium))
                                        .foregroundColor(CustomizationsCSSTheme.pureBlack)
                                }
                                Spacer()
                                ZStack {
                                    Circle()
                                        .fill(CustomizationsCSSTheme.magenta.opacity(0.14))
                                        .frame(width: 34, height: 34)
                                    Image(systemName: "trash.fill")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(CustomizationsCSSTheme.magenta)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(minHeight: 54)
                        }
                        .buttonStyle(CustomizationsBounceButtonStyle())
                    }
                }

                // Section 2: GENERAL SETTINGS
                generalSection

                // Section 3: APP VERIFICATION
                VStack(alignment: .leading, spacing: 10) {
                    sectionHeader(title: "APP VERIFICATION", icon: "checkmark.shield.fill")
                    
                    sectionCard {
                        toggleRow(title: "Disable All Verifications", isOn: Binding(
                            get: { appVerificationDisabled },
                            set: { newValue in
                                appVerificationDisabled = newValue
                                UserDefaults.standard.appVerificationDisabled = newValue
                            }
                        ))
                        
                        divider
                        
                        Group {
                            toggleRow(title: "Verify Bundle Identifier (App ID)", isOn: Binding(
                                get: { isBundleIDVerificationEnabled },
                                set: { newValue in
                                    isBundleIDVerificationEnabled = newValue
                                    UserDefaults.standard.isBundleIDVerificationEnabled = newValue
                                }
                            ))
                            
                            divider
                            
                            toggleRow(title: "Verify iOS Version", isOn: Binding(
                                get: { isiOSVersionVerificationEnabled },
                                set: { newValue in
                                    isiOSVersionVerificationEnabled = newValue
                                    UserDefaults.standard.isiOSVersionVerificationEnabled = newValue
                                }
                            ))
                            
                            divider
                            
                            toggleRow(title: "Verify App Version", isOn: Binding(
                                get: { isAppVersionVerificationEnabled },
                                set: { newValue in
                                    isAppVersionVerificationEnabled = newValue
                                    UserDefaults.standard.isAppVersionVerificationEnabled = newValue
                                }
                            ))
                            
                            divider
                            
                            toggleRow(title: "Verify App Permissions", isOn: Binding(
                                get: { !permissionCheckingDisabled },
                                set: { newValue in
                                    permissionCheckingDisabled = !newValue
                                    UserDefaults.standard.permissionCheckingDisabled = !newValue
                                }
                            ))
                        }
                        .disabled(appVerificationDisabled)
                        .opacity(appVerificationDisabled ? 0.45 : 1.0)
                    }
                }

                // Section 4: CELLULAR REFRESH (4G/5G)
                cellularRefreshShortcutsSection

                // Section 5: MINIMUXER GATEWAY BACKEND
                VStack(alignment: .leading, spacing: 10) {
                    sectionHeader(title: "MINIMUXER GATEWAY BACKEND", icon: "cpu.fill")
                    
                    sectionCard {
                        ForEach(GatewayBackend.allCases, id: \.self) { backend in
                            SwiftUI.Button(action: {
                                if selectedBackend != backend {
                                    if UserDefaults.standard.isMinimuxerBackendHotswapEnabled {
                                        applyBackendChange(backend, restartRequired: false)
                                    } else {
                                        pendingBackendOption = backend
                                        showBackendRestartConfirmation = true
                                    }
                                }
                            }) {
                                HStack {
                                    Text(localizedBackendTitle(backend.rawValue))
                                        .font(.system(size: 15.5, weight: .bold))
                                        .foregroundColor(CustomizationsCSSTheme.pureBlack)
                                    Spacer()
                                    if selectedBackend == backend {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 19, weight: .bold))
                                            .foregroundColor(CustomizationsCSSTheme.blue)
                                    } else {
                                        Image(systemName: "circle")
                                            .font(.system(size: 19, weight: .semibold))
                                            .foregroundColor(CustomizationsCSSTheme.border)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(CustomizationsBounceButtonStyle())
                            
                            if backend != GatewayBackend.allCases.last {
                                divider
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 50)
        }
        .preferredColorScheme(.light)
        .background(CustomizationsCSSTheme.pageBackgroundGradient.ignoresSafeArea())
        .navigationTitle("")
        #if !os(tvOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                animateHero = true
            }
        }
        .alert("Restart Required", isPresented: $showAnisetteRestartConfirmation) {
            SwiftUI.Button("Restart Now", role: .destructive) {
                Task {
                    await AuthManager.shared.signOut(keepCertificate: true, keepAnisetteData: false)
                    UserDefaults.standard.useOnDeviceAnisette = useOnDeviceAnisette
                    exit(0)
                }
            }
            SwiftUI.Button("Cancel", role: .cancel) {
                useOnDeviceAnisette = UserDefaults.standard.useOnDeviceAnisette
            }
        } message: {
            Text("Changing your Anisette configuration will invalidate your current Anisette data and sign you out of your account.\n\nThis action requires restarting the app. Do you want to continue?")
        }
        .alert("Restart Required", isPresented: $showBackendRestartConfirmation) {
            SwiftUI.Button("Restart Now", role: .destructive) {
                if let newBackend = pendingBackendOption {
                    applyBackendChange(newBackend, restartRequired: true)
                }
            }
            SwiftUI.Button("Cancel", role: .cancel) {
                pendingBackendOption = nil
            }
        } message: {
            Text("Changing the Minimuxer gateway backend requires restarting SideStore. If you tap Cancel, your change will not be saved.")
        }
        .alert(
            editDialog?.title ?? "",
            isPresented: Binding<Bool>(
                get: { editDialog != nil },
                set: { if !$0 { editDialog = nil } }
            )
        ) {
            TextField(editDialog?.placeholder ?? "", text: $editingValueText)
                #if !os(tvOS)
                .keyboardType(editDialog?.keyboardType ?? .default)
                #endif
            SwiftUI.Button("Save") {
                if let dialog = editDialog {
                    dialog.onSave(editingValueText)
                }
                editDialog = nil
            }
            SwiftUI.Button("Cancel", role: .cancel) {
                editDialog = nil
            }
        } message: {
            Text(editDialog?.message ?? "")
        }
        .task {
            isFreeAccount = (try? await AuthManager.shared.getAuthenticatedTeam())?.type == .free
        }
    }

    // MARK: - 🌈 HERO BANNER MATCHING SETTINGS TAB (SYNCED FROSTED GLASS & DECORATIVE CIRCLE)
    private var heroBannerView: some View {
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
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundColor(.white)
                    }

                    Text("User Customizations")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(CustomizationsCSSTheme.white)
                        .multilineTextAlignment(.center)
                        .shadow(color: Color.black.opacity(0.28), radius: 4, x: 0, y: 2)
                }

                Text("Advanced configuration for app installation, verification, and refresh workflows")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(CustomizationsCSSTheme.white.opacity(0.96))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
        }
        .background(CustomizationsCSSTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: CustomizationsCSSTheme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: CustomizationsCSSTheme.cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.32), lineWidth: 1.2)
        )
        .shadow(color: CustomizationsCSSTheme.blue.opacity(0.26), radius: 14, x: 0, y: 7)
        .opacity(animateHero ? 1.0 : 0.0)
        .offset(y: animateHero ? 0 : -10)
    }

    // MARK: - 🧩 STANDARD CSS UI COMPONENTS MATCHING SETTINGS TAB (SYNCED ICON BOX & 38x3.5PT GRADIENT UNDERLINE)

    private func sectionHeader(title: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                        .fill(CustomizationsCSSTheme.blue.opacity(0.14))
                        .frame(width: 22, height: 22)
                    Image(systemName: icon)
                        .font(.system(size: 11.5, weight: .heavy))
                        .foregroundColor(CustomizationsCSSTheme.blue)
                }

                Text(title)
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundColor(CustomizationsCSSTheme.blue)
            }

            RoundedRectangle(cornerRadius: 1.75)
                .fill(CustomizationsCSSTheme.accentUnderlineGradient)
                .frame(width: 38, height: 3.5)
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    private func sectionCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(CustomizationsCSSTheme.white)
        .clipShape(RoundedRectangle(cornerRadius: CustomizationsCSSTheme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: CustomizationsCSSTheme.cornerRadius, style: .continuous)
                .stroke(CustomizationsCSSTheme.border, lineWidth: 1.1)
        )
        .shadow(color: CustomizationsCSSTheme.cardShadow, radius: 14, x: 0, y: 6)
    }

    private func toggleRow(title: String, subtitle: String? = nil, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundColor(CustomizationsCSSTheme.pureBlack)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 12.2, weight: .medium))
                        .foregroundColor(CustomizationsCSSTheme.pureBlack)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(CustomizationsCSSTheme.blue)
                .shadow(color: CustomizationsCSSTheme.blue.opacity(0.28), radius: 6, x: 0, y: 3)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .frame(minHeight: 52)
    }

    // MARK: - 📶 CELLULAR REFRESH (4G/5G)
    @ViewBuilder
    private var cellularRefreshShortcutsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(title: "CELLULAR REFRESH (4G/5G)", icon: "antenna.radiowaves.left.and.right")

            sectionCard {
                toggleRow(
                    title: "Cellular Refresh (4G/5G)",
                    subtitle: "Automatically toggle cellular data via the Shortcuts app during refresh",
                    isOn: Binding(
                        get: { isCellularRefreshEnabled },
                        set: { newValue in
                            isCellularRefreshEnabled = newValue
                            CellularRefreshManager.shared.setEnabled(newValue)
                        }
                    )
                )

                divider

                VStack(alignment: .leading, spacing: 10) {
                    Text("2 required shortcuts for refreshing apps over cellular:")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(CustomizationsCSSTheme.pureBlack)

                    HStack(spacing: 10) {
                        shortcutBadgeButton(
                            label: "Turn On Data",
                            shortcutName: turnOnDataShortcutName.isEmpty ? AppConstants.Shortcuts.defaultTurnOnDataShortcutName : turnOnDataShortcutName,
                            icon: "antenna.radiowaves.left.and.right",
                            action: openTurnOnShortcutDialog
                        )

                        shortcutBadgeButton(
                            label: "Turn Off Data",
                            shortcutName: turnOffDataShortcutName.isEmpty ? AppConstants.Shortcuts.defaultTurnOffDataShortcutName : turnOffDataShortcutName,
                            icon: "antenna.radiowaves.left.and.right.slash",
                            action: openTurnOffShortcutDialog
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
    }

    private func shortcutBadgeButton(
        label: String,
        shortcutName: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        SwiftUI.Button(action: action) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(CustomizationsCSSTheme.blue.opacity(0.14))
                        .frame(width: 26, height: 26)
                    Image(systemName: icon)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(CustomizationsCSSTheme.blue)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(CustomizationsCSSTheme.pureBlack)
                        .lineLimit(1)

                    Text(shortcutName)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(CustomizationsCSSTheme.blue)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Spacer(minLength: 2)

                Image(systemName: "pencil")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(CustomizationsCSSTheme.purple)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CustomizationsCSSTheme.light)
            .clipShape(RoundedRectangle(cornerRadius: CustomizationsCSSTheme.innerCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: CustomizationsCSSTheme.innerCornerRadius, style: .continuous)
                    .stroke(CustomizationsCSSTheme.innerBorder, lineWidth: 1.1)
            )
            .shadow(color: CustomizationsCSSTheme.purple.opacity(0.08), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(CustomizationsBounceButtonStyle())
    }

    private func openTurnOnShortcutDialog() {
        editingValueText = turnOnDataShortcutName
        editDialog = EditDialogState(
            title: "Turn On Cellular Shortcut Name",
            message: "Enter the exact name of the Turn On Cellular Data shortcut in the Shortcuts app (default: TurnOnData)",
            placeholder: AppConstants.Shortcuts.defaultTurnOnDataShortcutName,
            keyboardType: .default,
            onSave: { newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                let resolved = trimmed.isEmpty ? AppConstants.Shortcuts.defaultTurnOnDataShortcutName : trimmed
                let sanitized = CellularRefreshManager.sanitizeShortcutName(resolved, fallback: AppConstants.Shortcuts.defaultTurnOnDataShortcutName)
                turnOnDataShortcutName = sanitized
                CellularRefreshManager.shared.setTurnOnDataShortcutName(sanitized)
            }
        )
    }

    private func openTurnOffShortcutDialog() {
        editingValueText = turnOffDataShortcutName
        editDialog = EditDialogState(
            title: "Turn Off Cellular Shortcut Name",
            message: "Enter the exact name of the Turn Off Cellular Data shortcut in the Shortcuts app (default: TurnOffData)",
            placeholder: AppConstants.Shortcuts.defaultTurnOffDataShortcutName,
            keyboardType: .default,
            onSave: { newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                let resolved = trimmed.isEmpty ? AppConstants.Shortcuts.defaultTurnOffDataShortcutName : trimmed
                let sanitized = CellularRefreshManager.sanitizeShortcutName(resolved, fallback: AppConstants.Shortcuts.defaultTurnOffDataShortcutName)
                turnOffDataShortcutName = sanitized
                CellularRefreshManager.shared.setTurnOffDataShortcutName(sanitized)
            }
        )
    }

    // MARK: - ⚙️ GENERAL SETTINGS
    @ViewBuilder
    private var generalSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(title: "GENERAL SETTINGS", icon: "gearshape.2.fill")
            
            sectionCard {
                toggleRow(title: "Customize Info.plist", isOn: Binding(
                    get: { customizeInfoPlist },
                    set: { newValue in
                        customizeInfoPlist = newValue
                        UserDefaults.standard.customizeInfoPlist = newValue
                    }
                ))
                
                divider
                
                /* [HIDDEN UI: CUSTOMIZE APP IDENTIFIER (ID) & CUSTOMIZE APP EXTENSIONS]
                toggleRow(title: "Customize App Identifier (ID)", isOn: Binding(
                    get: { customizeInfoPlist ? true : customizeAppId },
                    set: { newValue in
                        customizeAppId = newValue
                        UserDefaults.standard.customizeAppId = newValue
                    }
                ))
                .disabled(customizeInfoPlist)
                .opacity(customizeInfoPlist ? 0.45 : 1.0)
                
                divider
                
                // Auto-expanding Capsule selector button for App Extensions on a single line
                HStack(spacing: 10) {
                    Text("Customize App Extensions")
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(CustomizationsCSSTheme.pureBlack)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 6)

                    Menu {
                        ForEach(AppExtensionCustomization.allCases) { option in
                            SwiftUI.Button {
                                customizeAppExtensions = option
                                UserDefaults.standard.customizeAppExtensions = option
                            } label: {
                                HStack {
                                    Text(localizedOptionTitle(option.displayName))
                                    if customizeAppExtensions == option {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        capsuleMenuButtonLabel(text: localizedOptionTitle(customizeAppExtensions.displayName))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 54)
                
                divider
                */
                
                // Auto-expanding Capsule selector button for Default App Import Mode on a single line
                HStack(spacing: 10) {
                    Text("Default App Import Mode")
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(CustomizationsCSSTheme.pureBlack)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 6)

                    Menu {
                        ForEach(AppImportSourceMode.allCases) { option in
                            SwiftUI.Button {
                                appImportSourceMode = option
                                UserDefaults.standard.appImportSourceMode = option
                            } label: {
                                HStack {
                                    Text(localizedOptionTitle(option.displayName))
                                    if appImportSourceMode == option {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        capsuleMenuButtonLabel(text: localizedOptionTitle(appImportSourceMode.displayName))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 54)
                
                divider

                toggleRow(
                    title: "Confirm Before Installing Apps",
                    subtitle: "Display a confirmation dialog before installing or importing app files",
                    isOn: Binding(
                        get: { isInstallConfirmationEnabled },
                        set: { newValue in
                            isInstallConfirmationEnabled = newValue
                            UserDefaults.standard.isInstallConfirmationEnabled = newValue
                        }
                    )
                )
                
                divider

                toggleRow(
                    title: "Clear Customizations on Uninstall",
                    subtitle: "Reset provisioning profiles, custom certificates, and auxiliary data when removing an app",
                    isOn: Binding(
                        get: { isClearCustomizationsOnUninstallEnabled },
                        set: { newValue in
                            isClearCustomizationsOnUninstallEnabled = newValue
                            UserDefaults.standard.isClearCustomizationsOnUninstallEnabled = newValue
                        }
                    )
                )
                
                divider

                toggleRow(
                    title: "Auto-Launch App After Install",
                    subtitle: "Automatically launch the app as soon as installation completes",
                    isOn: Binding(
                        get: { isAutoLaunchAppAfterInstallEnabled },
                        set: { newValue in
                            isAutoLaunchAppAfterInstallEnabled = newValue
                            UserDefaults.standard.isAutoLaunchAppAfterInstallEnabled = newValue
                        }
                    )
                )
                
                divider
                
                toggleRow(
                    title: "Auto-Fix App Group IDs",
                    subtitle: isFreeAccount ? "Required for free developer accounts" : "Automatically fix case-sensitivity mismatches in App Group IDs",
                    isOn: Binding(
                        get: { isFreeAccount ? true : autoFixAppGroupIDs },
                        set: { newValue in
                            guard !isFreeAccount else { return }
                            autoFixAppGroupIDs = newValue
                            UserDefaults.standard.autoFixAppGroupIDs = newValue
                        }
                    )
                )
                .disabled(isFreeAccount)

                divider

                toggleRow(
                    title: "Customize App Icon",
                    subtitle: "Prompt to choose an alternate icon before installation",
                    isOn: Binding(
                        get: { customizeAppIcon },
                        set: { newValue in
                            customizeAppIcon = newValue
                            UserDefaults.standard.customizeAppIcon = newValue
                        }
                    )
                )
            }
        }
    }

    // Capsule menu button label that expands horizontally to fit the full label cleanly on a single line
    private func capsuleMenuButtonLabel(text: String) -> some View {
        HStack(spacing: 6) {
            Text(text)
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(CustomizationsCSSTheme.blue)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundColor(CustomizationsCSSTheme.blue)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 8)
        .frame(minWidth: 148)
        .fixedSize(horizontal: true, vertical: false)
        .background(CustomizationsCSSTheme.light)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(CustomizationsCSSTheme.blue.opacity(0.35), lineWidth: 1.2)
        )
        .shadow(color: CustomizationsCSSTheme.purple.opacity(0.14), radius: 6, x: 0, y: 3)
    }

    private var divider: some View {
        Rectangle()
            .fill(CustomizationsCSSTheme.border)
            .frame(height: 1)
            .padding(.horizontal, 20)
    }

    // MARK: - 🌐 DISPLAY FORMATTER FOR DYNAMIC SYSTEM OPTIONS
    private func localizedOptionTitle(_ rawTitle: String) -> String {
        let trimmed = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let dictionary: [String: String] = [
            // AppExtensionCustomization & AppImportSourceMode
            "Prompt User": "Prompt User",
            "prompt user": "Prompt User",
            "Use Main Profile": "Use Main Profile",
            "use main profile": "Use Main Profile",
            "Ask": "Prompt User",
            "Always Ask": "Always Ask",
            "Prompt": "Prompt User",
            "Keep": "Keep",
            "Keep All": "Keep All",
            "Keep Extensions": "Keep Extensions",
            "Remove": "Remove",
            "Remove All": "Remove All",
            "Remove Extensions": "Remove Extensions",
            "Register New": "Register New Profiles",
            "Create Separate Profiles": "Create Separate Profiles",
            "Default": "Default",
            "Automatic": "Automatic",
            "None": "None",
            "Off": "Off",
            "Disabled": "Disabled",
            "Enabled": "Enabled",
            
            // AppImportSourceMode
            "Files": "Files",
            "File": "File",
            "Files App": "Files App",
            "URL": "Web URL",
            "Web URL": "Web URL",
            "Link": "Link",
            "Both": "Prompt User"
        ]
        if let exactMatch = dictionary[trimmed] {
            return exactMatch
        }
        let lowercased = trimmed.lowercased()
        if lowercased == "prompt user" {
            return "Prompt User"
        }
        if lowercased == "use main profile" {
            return "Use Main Profile"
        }
        return rawTitle
    }

    private func localizedBackendTitle(_ rawTitle: String) -> String {
        let trimmed = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let dictionary: [String: String] = [
            "Legacy": "Legacy",
            "legacy": "Legacy",
            "Modern": "Modern",
            "modern": "Modern",
            "Default": "Default",
            "Standard": "Standard",
            "Native": "Native",
            "Rust": "Rust Backend",
            "C": "C Backend",
            "Swift": "Swift Backend",
            "idevice": "idevice Protocol",
            "usbmuxd": "usbmuxd Protocol"
        ]
        return dictionary[trimmed] ?? rawTitle
    }

    // MARK: - 🛠️ SYSTEM LOGIC HANDLERS
    private func presentResetAdiDialog() {
        guard let top = UIApplication.shared.topViewController() else { return }
        let alertController = UIAlertController(
            title: "Reset adi.pb Data",
            message: "This will sign your Apple ID out of SideStore and delete the provisioned adi.pb data from the Keychain. Your current signing certificate will remain intact.",
            preferredStyle: .alert
        )
        let contentVC = ResetAdiAlertViewController()
        alertController.setValue(contentVC, forKey: "contentViewController")
        
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        let resetAction = UIAlertAction(title: "Reset & Sign Out", style: .destructive) { _ in
            let keepHeaders = contentVC.isKeepHeadersChecked
            Task {
                await AuthManager.shared.signOut(keepCertificate: true, keepAnisetteData: false, keepAnisetteHeaders: keepHeaders)
                debugLog("Reset adi.pb (keep Anisette headers: \(keepHeaders)) and signed out")
                if let topVC = UIApplication.shared.topViewController() {
                    let detail = keepHeaders
                        ? "Signed out of Apple ID. You can now sign back in with fresh provisioning data."
                        : "Signed out of Apple ID. Reset adi.pb and restored header configuration to default."
                    ToastView(
                        text: "Deleted adi.pb data!",
                        detailText: detail
                    ).show(in: topVC)
                }
            }
        }
        
        alertController.addAction(cancelAction)
        alertController.addAction(resetAction)
        top.present(alertController, animated: true, completion: nil)
    }

    private func applyBackendChange(_ newBackend: GatewayBackend, restartRequired: Bool) {
        selectedBackend = newBackend
        selectedGatewayBackendCache = newBackend
        UserDefaults.standard.minimuxerGatewayBackend = newBackend.rawValue
        UserDefaults.standard.synchronize()
        if restartRequired {
            exit(0)
        } else {
            syncMinimuxerBackendFromUserDefaults()
        }
    }
}
