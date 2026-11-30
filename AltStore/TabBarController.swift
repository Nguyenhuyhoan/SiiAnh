
//  AltStore/TabBarController.swift
//  TabBarController.swift
//  AltStore
//
//  Created by Riley Testut on 9/19/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

@preconcurrency import UIKit
import CoreData
import Darwin
import Minimuxer
import SideSign

// MARK: - 🎨 STANDARD CSS THEME PALETTE (100% SYNCED WITH SETTINGSVIEWCONTROLLER)
private struct DiagnosticCSSTheme {
    static let white = UIColor.white
    static let pureBlack = UIColor.black                                                 // #000000 (Pure black text for absolute contrast)
    static let light = UIColor(red: 245/255, green: 248/255, blue: 255/255, alpha: 1.0)   // #f5f8ff
    static let border = UIColor(red: 220/255, green: 226/255, blue: 236/255, alpha: 1.0)  // #dce2ec
    static let innerBorder = UIColor(red: 222/255, green: 229/255, blue: 240/255, alpha: 1.0)
    static let blue = UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 1.0)      // #007bff
    static let purple = UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 1.0)   // #6f42c1
    static let indigo = UIColor(red: 88/255, green: 86/255, blue: 214/255, alpha: 1.0)    // #5856d6
    static let teal = UIColor(red: 23/255, green: 162/255, blue: 184/255, alpha: 1.0)     // #17a2b8
    static let orange = UIColor(red: 253/255, green: 126/255, blue: 20/255, alpha: 1.0)   // #fd7e14
    static let green = UIColor(red: 40/255, green: 167/255, blue: 69/255, alpha: 1.0)     // #28a745
    static let red = UIColor(red: 220/255, green: 53/255, blue: 69/255, alpha: 1.0)       // #dc3545
    static let magenta = UIColor(red: 232/255, green: 30/255, blue: 99/255, alpha: 1.0)   // #e91e63

    // Gradient Background (#f3e0ff -> #e0f7ff)
    static let bgGradientStart = UIColor(red: 243/255, green: 224/255, blue: 255/255, alpha: 1.0).cgColor
    static let bgGradientEnd = UIColor(red: 224/255, green: 247/255, blue: 255/255, alpha: 1.0).cgColor

    // Hero Gradient (rgba(0,123,255,.95) -> rgba(111,66,193,.92))
    static let heroStart = UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.95).cgColor
    static let heroEnd = UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 0.92).cgColor

    static let cornerRadius: CGFloat = 18.0
}

// MARK: - 🌈 FIXED GRADIENT BACKGROUND VIEW (NEVER TURNS WHITE WHEN SCROLLING DOWN)
private final class DiagnosticGradientBackgroundView: UIView {
    override class var layerClass: AnyClass {
        return CAGradientLayer.self
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupGradient()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupGradient()
    }

    private func setupGradient() {
        guard let gradientLayer = self.layer as? CAGradientLayer else { return }
        gradientLayer.colors = [DiagnosticCSSTheme.bgGradientStart, DiagnosticCSSTheme.bgGradientEnd]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
    }
}

extension TabBarController
{
    // Standard 5 Tabs from Storyboard
    private enum Tab: Int, CaseIterable
    {
        case news        // 0: Overview
        case sources     // 1: Fixes
        case browse      // 2: Browse (Original Browse tab)
        case myApps      // 3: My Apps (Integrates System Doctor inside)
        case settings    // 4: Settings

        var tabTitle: String {
            switch self {
            case .news:     return "Overview"
            case .sources:  return "Fixes"
            case .browse:   return "Browse"
            case .myApps:   return "My Apps"
            case .settings: return "Settings"
            }
        }

        var normalSymbolName: String {
            switch self {
            case .news:     return "checkmark.shield"
            case .sources:  return "wrench.and.screwdriver"
            case .browse:   return "square.grid.2x2"
            case .myApps:   return "square.stack.3d.up"
            case .settings: return "gearshape"
            }
        }

        var selectedSymbolName: String {
            switch self {
            case .news:     return "checkmark.shield.fill"
            case .sources:  return "wrench.and.screwdriver.fill"
            case .browse:   return "square.grid.2x2.fill"
            case .myApps:   return "square.stack.3d.up.fill"
            case .settings: return "gearshape.fill"
            }
        }
    }
}

final class TabBarController: UITabBarController, UITabBarControllerDelegate
{
    private var initialSegue: (identifier: String, sender: Any?)?

    private var _viewDidAppear = false

    private var sourcesViewController: SourcesViewController!

    required init?(coder aDecoder: NSCoder)
    {
        super.init(coder: aDecoder)

        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.importApp(_:)), name: AppDelegate.importAppDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.presentSources(_:)), name: AppDelegate.addSourceDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.openErrorLog(_:)), name: ToastView.openErrorLogNotification, object: nil)
    }

    override func viewDidLoad()
    {
        super.viewDidLoad()
        debugLog("[TabBarController] viewDidLoad()")

        // 0. FORCE LIGHT MODE & Assign Delegate to lock tab titles/icons permanently
        self.overrideUserInterfaceStyle = .light
        self.tabBar.overrideUserInterfaceStyle = .light
        self.delegate = self

        // 1. Obtain reference to SourcesViewController for the Add Source DeepLink feature
        if let sourcesNav = self.viewControllers?[Tab.sources.rawValue] as? UINavigationController
        {
            self.sourcesViewController = sourcesNav.viewControllers.first as? SourcesViewController
        }

        // 2. Apply unified English Titles + SF Symbols Icons across all 5 Tabs
        self.applyTabBarItems()

        // 3. Set the My Apps tab as the default active tab on launch
        self.selectedIndex = Tab.myApps.rawValue
    }

    override func viewWillAppear(_ animated: Bool)
    {
        super.viewWillAppear(animated)
        self.applyTabBarItems()
    }

    override func viewDidAppear(_ animated: Bool)
    {
        super.viewDidAppear(animated)
        debugLog("[TabBarController] viewDidAppear() — TabBarController is now visible")

        // Ensure the entire app window (including Alerts, Toasts, Popups, etc.) remains in Light Mode
        self.view.window?.overrideUserInterfaceStyle = .light
        self.applyTabBarItems()

        _viewDidAppear = true

        if let (identifier, sender) = self.initialSegue
        {
            self.initialSegue = nil
            self.performSegue(withIdentifier: identifier, sender: sender)
        }
    }

    override func performSegue(withIdentifier identifier: String, sender: Any?)
    {
        guard _viewDidAppear else {
            self.initialSegue = (identifier, sender)
            return
        }

        super.performSegue(withIdentifier: identifier, sender: sender)
    }

    // MARK: - 🔒 HARD-LOCK TAB TITLES & ICONS SO THEY ARE NEVER OVERWRITTEN ON FIRST TAB SWITCH
    fileprivate func applyTabBarItems()
    {
        guard let viewControllers = self.viewControllers else { return }

        let normalConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
        let selectedConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)

        for tab in Tab.allCases
        {
            guard tab.rawValue < viewControllers.count else { continue }
            let vc = viewControllers[tab.rawValue]

            let title = tab.tabTitle
            let normalImage = UIImage(systemName: tab.normalSymbolName, withConfiguration: normalConfig)
            let selectedImage = UIImage(systemName: tab.selectedSymbolName, withConfiguration: selectedConfig)

            // 1. Assign directly to the NavigationController's tabBarItem
            vc.tabBarItem.title = title
            vc.tabBarItem.image = normalImage
            vc.tabBarItem.selectedImage = selectedImage

            // 2. Synchronize with the root ViewController inside the NavigationController
            //    (Prevents iOS from taking `rootVC.title = nil` or default Storyboard titles in viewDidLoad and overwriting the TabBar!)
            if let nav = vc as? UINavigationController, let rootVC = nav.viewControllers.first
            {
                // Specifically for the Browse tab and tabs with default Storyboard titles:
                // Update first, then re-lock tabBarItem.title at the end so the TabBar label never disappears
                if tab == .browse
                {
                    rootVC.title = title
                    rootVC.navigationItem.title = title
                }
                else if let currentTitle = rootVC.title,
                        ["News", "Sources", "Browse", "My Apps", "Settings"].contains(currentTitle)
                {
                    rootVC.title = title
                }

                rootVC.tabBarItem.title = title
                rootVC.tabBarItem.image = normalImage
                rootVC.tabBarItem.selectedImage = selectedImage
            }

            // Re-lock onto the NavigationController after modifying rootVC
            vc.tabBarItem.title = title
            vc.tabBarItem.image = normalImage
            vc.tabBarItem.selectedImage = selectedImage
        }
    }

    // Whenever the user switches to any Tab (especially the first time tapping Fixes / Browse),
    // lock the title & icon immediately AND again after viewDidLoad/viewWillAppear finishes executing.
    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController)
    {
        self.applyTabBarItems()

        // Ensure execution AFTER viewDidLoad() / viewWillAppear() of the newly initialized tab finishes
        DispatchQueue.main.async { [weak self] in
            self?.applyTabBarItems()
        }
    }
}

extension TabBarController
{
    @objc func presentSources(_ sender: Any)
    {
        if let presentedViewController = self.presentedViewController
        {
            presentedViewController.dismiss(animated: true) {
                self.presentSources(sender)
            }

            return
        }

        if let notification = (sender as? Notification), let sourceURL = notification.userInfo?[AppDelegate.addSourceDeepLinkURLKey] as? URL
        {
            self.sourcesViewController?.deepLinkSourceURL = sourceURL
        }

        self.selectedIndex = Tab.sources.rawValue
        self.applyTabBarItems()
    }
}

private extension TabBarController
{
    @objc func importApp(_ notification: Notification)
    {
        self.selectedIndex = Tab.myApps.rawValue
        self.applyTabBarItems()
    }

    @objc func openErrorLog(_ notification: Notification)
    {
        self.selectedIndex = Tab.settings.rawValue
        self.applyTabBarItems()
    }
}

// ============================================================================
// MARK: - 🩺 "SYSTEM DOCTOR" DIAGNOSTIC SCREEN (100% SYNCED WITH CSS THEME)
// ============================================================================

@MainActor
final class SystemDiagnosticViewController: UIViewController
{
    private enum CheckState
    {
        case idle
        case running(String)
        case success(String)
        case warning(String)
        case failure(String)
    }

    private struct StepSpec
    {
        let title: String
        let symbol: String
        let accentColor: UIColor
    }

    private struct StepCardViews
    {
        let container: UIView
        let badgeBox: UIView
        let symbolImageView: UIImageView
        let spinner: UIActivityIndicatorView
        let titleLabel: UILabel
        let pillView: UIView
        let pillLabel: UILabel
        let statusBox: UIView
        let statusIconView: UIImageView
        let statusLabel: UILabel
        let accentColor: UIColor
    }

    private let backgroundView = DiagnosticGradientBackgroundView(frame: .zero)
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let heroCard = UIView()
    private let heroGradientLayer = CAGradientLayer()
    private let closeButton = UIButton(type: .system)
    private let networkPillView = UIView()
    private let networkBadgeLabel = UILabel()

    private let startButton = UIButton(type: .system)
    private let startButtonGradientLayer = CAGradientLayer()

    private var stepCards: [StepCardViews] = []

    private let remediationSectionWrapper = UIView()
    private let remediationContainer = UIView()
    private let remediationTextLabel = UILabel()

    private var isRunningDiagnostic = false

    private let stepSpecs: [StepSpec] = [
        StepSpec(title: "1. LocalDevVPN Connection", symbol: "network.badge.shield.half.filled", accentColor: DiagnosticCSSTheme.blue),
        StepSpec(title: "2. Background Tunnel & Pairing File", symbol: "cable.connector.horizontal", accentColor: DiagnosticCSSTheme.purple),
        StepSpec(title: "3. Anisette Server (Sign-In / Refresh)", symbol: "server.rack", accentColor: DiagnosticCSSTheme.teal),
        StepSpec(title: "4. Root Certificate", symbol: "checkmark.seal.fill", accentColor: DiagnosticCSSTheme.purple),
        StepSpec(title: "5. Installed Apps Certificate Sync", symbol: "square.stack.3d.up.badge.a.fill", accentColor: DiagnosticCSSTheme.indigo),
        StepSpec(title: "6. Unified Main ID Standard (Refresh Optimization)", symbol: "puzzlepiece.extension.fill", accentColor: DiagnosticCSSTheme.orange)
    ]

    #if !os(tvOS)
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .darkContent
    }
    #endif

    override func viewDidLoad()
    {
        super.viewDidLoad()
        self.overrideUserInterfaceStyle = .light
        // NEVER set `self.title = nil` because UIKit will wipe out `tabBarItem.title` as well!
        // Hide the NavigationBar title exclusively via `navigationItem.title = nil`.
        self.navigationItem.title = nil
        self.navigationController?.setNavigationBarHidden(true, animated: false)

        setupUI()
        resetAllStepsToIdle()

        (self.tabBarController as? TabBarController)?.applyTabBarItems()
    }

    override func viewWillAppear(_ animated: Bool)
    {
        super.viewWillAppear(animated)
        self.navigationController?.setNavigationBarHidden(true, animated: animated)
        updateCloseButtonVisibility()
        updateNetworkBadge()
        (self.tabBarController as? TabBarController)?.applyTabBarItems()
    }

    override func viewDidLayoutSubviews()
    {
        super.viewDidLayoutSubviews()
        heroGradientLayer.frame = heroCard.bounds
        startButtonGradientLayer.frame = startButton.bounds
    }

    private func updateCloseButtonVisibility()
    {
        let isModal = (self.presentingViewController != nil) || (self.navigationController?.presentingViewController != nil)
        let isPushed = (self.navigationController?.viewControllers.count ?? 0) > 1
        // Show top-right ✕ button when presented modally or pushed inside MyAppsViewController for quick dismissal
        closeButton.isHidden = !(isModal || isPushed)
    }

    @objc private func handleCloseButtonTapped()
    {
        if let nav = self.navigationController, nav.viewControllers.count > 1 {
            nav.popViewController(animated: true)
        } else {
            self.dismiss(animated: true)
        }
    }

    // MARK: - 🎨 Build Standard CSS Theme UI

    private func loadSideStoreAppIcon() -> UIImage?
    {
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let files = primary["CFBundleIconFiles"] as? [String],
           let lastIcon = files.last,
           let image = UIImage(named: lastIcon) {
            return image
        }
        if let image = UIImage(named: "AppIcon60x60") ?? UIImage(named: "AppIcon") {
            return image
        }
        return nil
    }

    private func setupUI()
    {
        // 1. Full-screen fixed Gradient Background (#f3e0ff -> #e0f7ff)
        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backgroundView)

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = false
        scrollView.backgroundColor = .clear
        scrollView.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 36, right: 0)
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = 14
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 4),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -24),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -32)
        ])

        // 2. Hero Banner 100% synced with SettingsViewController
        setupHeroBanner()

        // 3. Gradient Action Button "TAP HERE TO RUN DIAGNOSTICS"
        setupStartActionCard()

        // 4. Section Header "6-POINT DIAGNOSTIC RESULTS" styled like SettingsSkySectionCard
        let checklistHeader = makeSectionHeader(
            title: "6-POINT DIAGNOSTIC RESULTS",
            icon: "stethoscope",
            accentColor: DiagnosticCSSTheme.blue
        )
        contentStack.addArrangedSubview(checklistHeader)

        // 5. List of 6 diagnostic cards (White background #FFFFFF, pure black text #000000, border #dce2ec)
        let cardsStack = UIStackView()
        cardsStack.axis = .vertical
        cardsStack.spacing = 10
        cardsStack.translatesAutoresizingMaskIntoConstraints = false

        for spec in stepSpecs
        {
            let card = makeStepCard(spec: spec)
            stepCards.append(card)
            cardsStack.addArrangedSubview(card.container)
        }
        contentStack.addArrangedSubview(cardsStack)

        // 6. "RECOMMENDED FIXES FOR DETECTED ISSUES" Section
        setupRemediationSection()
    }

    private func setupHeroBanner()
    {
        heroCard.translatesAutoresizingMaskIntoConstraints = false
        heroCard.layer.cornerRadius = DiagnosticCSSTheme.cornerRadius
        heroCard.layer.masksToBounds = false
        heroCard.layer.shadowColor = DiagnosticCSSTheme.blue.cgColor
        heroCard.layer.shadowOffset = CGSize(width: 0, height: 7)
        heroCard.layer.shadowRadius = 16
        heroCard.layer.shadowOpacity = 0.28

        heroGradientLayer.colors = [DiagnosticCSSTheme.heroStart, DiagnosticCSSTheme.heroEnd]
        heroGradientLayer.startPoint = CGPoint(x: 0, y: 0)
        heroGradientLayer.endPoint = CGPoint(x: 1, y: 1)
        heroGradientLayer.cornerRadius = DiagnosticCSSTheme.cornerRadius
        heroGradientLayer.borderWidth = 1.2
        heroGradientLayer.borderColor = UIColor.white.withAlphaComponent(0.32).cgColor
        heroCard.layer.insertSublayer(heroGradientLayer, at: 0)

        let iconBadge = UIView()
        iconBadge.translatesAutoresizingMaskIntoConstraints = false
        iconBadge.backgroundColor = UIColor.white.withAlphaComponent(0.20)
        iconBadge.layer.cornerRadius = 11
        iconBadge.layer.borderWidth = 1.0
        iconBadge.layer.borderColor = UIColor.white.withAlphaComponent(0.45).cgColor

        let iconImageView = UIImageView()
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.contentMode = .scaleAspectFit
        if let appIcon = loadSideStoreAppIcon() {
            iconImageView.image = appIcon
            iconImageView.layer.cornerRadius = 8
            iconImageView.clipsToBounds = true
        } else {
            let symConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)
            iconImageView.image = UIImage(systemName: "stethoscope", withConfiguration: symConfig)
            iconImageView.tintColor = .white
        }
        iconBadge.addSubview(iconImageView)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "System Doctor"
        titleLabel.font = UIFont.systemFont(ofSize: 22, weight: .heavy)
        titleLabel.textColor = DiagnosticCSSTheme.white
        titleLabel.layer.shadowColor = UIColor.black.cgColor
        titleLabel.layer.shadowOffset = CGSize(width: 0, height: 2)
        titleLabel.layer.shadowRadius = 4
        titleLabel.layer.shadowOpacity = 0.28

        let verifiedIcon = UIImageView()
        verifiedIcon.translatesAutoresizingMaskIntoConstraints = false
        let verifiedConfig = UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
        verifiedIcon.image = UIImage(systemName: "cross.case.fill", withConfiguration: verifiedConfig)
        verifiedIcon.tintColor = UIColor(red: 140/255, green: 255/255, blue: 195/255, alpha: 1.0)

        let titleStack = UIStackView(arrangedSubviews: [iconBadge, titleLabel, verifiedIcon])
        titleStack.translatesAutoresizingMaskIntoConstraints = false
        titleStack.axis = .horizontal
        titleStack.alignment = .center
        titleStack.spacing = 8

        let subLabel = UILabel()
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.text = "✨ Comprehensive check for VPN, 127.0.0.1 tunnel, Pairing File, Anisette, Certificates & App IDs"
        subLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .semibold)
        subLabel.textColor = DiagnosticCSSTheme.white.withAlphaComponent(0.96)
        subLabel.textAlignment = .center
        subLabel.numberOfLines = 2

        // Current network badge inside Hero Card (only displayed when connected to Wi-Fi)
        networkPillView.translatesAutoresizingMaskIntoConstraints = false
        networkPillView.backgroundColor = UIColor.white.withAlphaComponent(0.18)
        networkPillView.layer.cornerRadius = 12
        networkPillView.layer.borderWidth = 1.0
        networkPillView.layer.borderColor = UIColor.white.withAlphaComponent(0.38).cgColor

        networkBadgeLabel.translatesAutoresizingMaskIntoConstraints = false
        networkBadgeLabel.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
        networkBadgeLabel.textColor = DiagnosticCSSTheme.white
        networkBadgeLabel.textAlignment = .center
        networkBadgeLabel.numberOfLines = 1
        networkBadgeLabel.adjustsFontSizeToFitWidth = true
        networkBadgeLabel.minimumScaleFactor = 0.8
        networkPillView.addSubview(networkBadgeLabel)

        let heroStack = UIStackView(arrangedSubviews: [titleStack, subLabel, networkPillView])
        heroStack.translatesAutoresizingMaskIntoConstraints = false
        heroStack.axis = .vertical
        heroStack.alignment = .center
        heroStack.spacing = 7
        heroCard.addSubview(heroStack)

        // Close Button (✕) at top-right corner of Hero Card (for dismissal when opened from My Apps tab)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        let closeSymCfg = UIImage.SymbolConfiguration(pointSize: 13, weight: .heavy)
        closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: closeSymCfg), for: .normal)
        closeButton.tintColor = DiagnosticCSSTheme.white
        closeButton.backgroundColor = UIColor.white.withAlphaComponent(0.20)
        closeButton.layer.cornerRadius = 15
        closeButton.layer.borderWidth = 1.0
        closeButton.layer.borderColor = UIColor.white.withAlphaComponent(0.42).cgColor
        closeButton.addTarget(self, action: #selector(handleCloseButtonTapped), for: .touchUpInside)
        heroCard.addSubview(closeButton)

        NSLayoutConstraint.activate([
            iconBadge.widthAnchor.constraint(equalToConstant: 32),
            iconBadge.heightAnchor.constraint(equalToConstant: 32),

            iconImageView.centerXAnchor.constraint(equalTo: iconBadge.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: iconBadge.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 24),
            iconImageView.heightAnchor.constraint(equalToConstant: 24),

            closeButton.topAnchor.constraint(equalTo: heroCard.topAnchor, constant: 12),
            closeButton.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -12),
            closeButton.widthAnchor.constraint(equalToConstant: 30),
            closeButton.heightAnchor.constraint(equalToConstant: 30),

            heroStack.topAnchor.constraint(equalTo: heroCard.topAnchor, constant: 14),
            heroStack.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 14),
            heroStack.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -14),
            heroStack.bottomAnchor.constraint(equalTo: heroCard.bottomAnchor, constant: -12),

            subLabel.widthAnchor.constraint(equalTo: heroStack.widthAnchor),

            networkPillView.heightAnchor.constraint(equalToConstant: 24),
            networkPillView.widthAnchor.constraint(lessThanOrEqualTo: heroStack.widthAnchor),

            networkBadgeLabel.leadingAnchor.constraint(equalTo: networkPillView.leadingAnchor, constant: 10),
            networkBadgeLabel.trailingAnchor.constraint(equalTo: networkPillView.trailingAnchor, constant: -10),
            networkBadgeLabel.centerYAnchor.constraint(equalTo: networkPillView.centerYAnchor)
        ])

        heroCard.alpha = 0
        heroCard.transform = CGAffineTransform(translationX: 0, y: -10)
        UIView.animate(withDuration: 0.5, delay: 0.05, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.5, options: .curveEaseOut) {
            self.heroCard.alpha = 1
            self.heroCard.transform = .identity
        }

        contentStack.addArrangedSubview(heroCard)
    }

    private func setupStartActionCard()
    {
        startButton.translatesAutoresizingMaskIntoConstraints = false
        startButton.setTitle("  🩺 TAP HERE TO RUN DIAGNOSTICS  ", for: .normal)
        startButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .heavy)
        startButton.setTitleColor(DiagnosticCSSTheme.white, for: .normal)
        startButton.layer.cornerRadius = 15
        startButton.layer.masksToBounds = false
        startButton.layer.shadowColor = DiagnosticCSSTheme.blue.cgColor
        startButton.layer.shadowOffset = CGSize(width: 0, height: 5)
        startButton.layer.shadowRadius = 12
        startButton.layer.shadowOpacity = 0.32

        startButtonGradientLayer.colors = [DiagnosticCSSTheme.heroStart, DiagnosticCSSTheme.heroEnd]
        startButtonGradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        startButtonGradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
        startButtonGradientLayer.cornerRadius = 15
        startButtonGradientLayer.borderWidth = 1.1
        startButtonGradientLayer.borderColor = UIColor.white.withAlphaComponent(0.35).cgColor
        startButton.layer.insertSublayer(startButtonGradientLayer, at: 0)

        startButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        startButton.addTarget(self, action: #selector(handleStartButtonTouchDown), for: .touchDown)
        startButton.addTarget(self, action: #selector(handleStartButtonTouchUp), for: [.touchUpOutside, .touchCancel])
        startButton.addTarget(self, action: #selector(handleStartButtonTapped), for: .touchUpInside)

        contentStack.addArrangedSubview(startButton)
    }

    private func makeSectionHeader(title: String, icon: String, accentColor: UIColor) -> UIView
    {
        let wrapper = UIView()
        wrapper.translatesAutoresizingMaskIntoConstraints = false
        wrapper.backgroundColor = .clear

        let iconBox = UIView()
        iconBox.translatesAutoresizingMaskIntoConstraints = false
        iconBox.backgroundColor = accentColor.withAlphaComponent(0.14)
        iconBox.layer.cornerRadius = 6.5

        let iconView = UIImageView()
        iconView.translatesAutoresizingMaskIntoConstraints = false
        let cfg = UIImage.SymbolConfiguration(pointSize: 11.5, weight: .heavy)
        iconView.image = UIImage(systemName: icon, withConfiguration: cfg)
        iconView.tintColor = accentColor
        iconBox.addSubview(iconView)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 14, weight: .heavy)
        titleLabel.textColor = accentColor

        let underline = UIView()
        underline.translatesAutoresizingMaskIntoConstraints = false
        underline.backgroundColor = accentColor
        underline.layer.cornerRadius = 1.75

        wrapper.addSubview(iconBox)
        wrapper.addSubview(titleLabel)
        wrapper.addSubview(underline)

        NSLayoutConstraint.activate([
            iconBox.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor, constant: 4),
            iconBox.topAnchor.constraint(equalTo: wrapper.topAnchor, constant: 2),
            iconBox.widthAnchor.constraint(equalToConstant: 22),
            iconBox.heightAnchor.constraint(equalToConstant: 22),

            iconView.centerXAnchor.constraint(equalTo: iconBox.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: iconBox.trailingAnchor, constant: 8),
            titleLabel.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: wrapper.trailingAnchor, constant: -4),

            underline.leadingAnchor.constraint(equalTo: iconBox.leadingAnchor),
            underline.topAnchor.constraint(equalTo: iconBox.bottomAnchor, constant: 4),
            underline.widthAnchor.constraint(equalToConstant: 38),
            underline.heightAnchor.constraint(equalToConstant: 3.5),
            underline.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor, constant: -2)
        ])

        return wrapper
    }

    private func makeStepCard(spec: StepSpec) -> StepCardViews
    {
        // Pure white #FFFFFF Card with 18pt corner radius, #dce2ec border, and soft blue shadow matching CSSTheme
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.backgroundColor = DiagnosticCSSTheme.white
        container.layer.cornerRadius = DiagnosticCSSTheme.cornerRadius
        container.layer.borderWidth = 1.1
        container.layer.borderColor = DiagnosticCSSTheme.border.cgColor
        container.layer.shadowColor = DiagnosticCSSTheme.blue.cgColor
        container.layer.shadowOffset = CGSize(width: 0, height: 5)
        container.layer.shadowRadius = 11
        container.layer.shadowOpacity = 0.08

        // Left 30x30 Icon Badge (matching inline badge in SettingsViewController)
        let badgeBox = UIView()
        badgeBox.translatesAutoresizingMaskIntoConstraints = false
        badgeBox.backgroundColor = spec.accentColor.withAlphaComponent(0.14)
        badgeBox.layer.cornerRadius = 8.5
        badgeBox.layer.borderWidth = 1.0
        badgeBox.layer.borderColor = spec.accentColor.withAlphaComponent(0.28).cgColor

        let symbolImageView = UIImageView()
        symbolImageView.translatesAutoresizingMaskIntoConstraints = false
        let symCfg = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        symbolImageView.image = UIImage(systemName: spec.symbol, withConfiguration: symCfg)
        symbolImageView.tintColor = spec.accentColor
        symbolImageView.contentMode = .scaleAspectFit
        badgeBox.addSubview(symbolImageView)

        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.color = spec.accentColor
        spinner.hidesWhenStopped = true
        badgeBox.addSubview(spinner)

        // Crisp pure black #000000 bold title
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = spec.title
        titleLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        titleLabel.textColor = DiagnosticCSSTheme.pureBlack
        titleLabel.numberOfLines = 2

        // Status Pill Badge at top-right corner
        let pillView = UIView()
        pillView.translatesAutoresizingMaskIntoConstraints = false
        pillView.backgroundColor = DiagnosticCSSTheme.light
        pillView.layer.cornerRadius = 10
        pillView.layer.borderWidth = 1.0
        pillView.layer.borderColor = DiagnosticCSSTheme.innerBorder.cgColor

        let pillLabel = UILabel()
        pillLabel.translatesAutoresizingMaskIntoConstraints = false
        pillLabel.text = "Pending"
        pillLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        pillLabel.textColor = DiagnosticCSSTheme.blue
        pillView.addSubview(pillLabel)

        // Result box below (#f5f8ff) matching suiInnerRowBackground
        let statusBox = UIView()
        statusBox.translatesAutoresizingMaskIntoConstraints = false
        statusBox.backgroundColor = DiagnosticCSSTheme.light
        statusBox.layer.cornerRadius = 12
        statusBox.layer.borderWidth = 1.0
        statusBox.layer.borderColor = DiagnosticCSSTheme.innerBorder.cgColor

        let statusIconView = UIImageView()
        statusIconView.translatesAutoresizingMaskIntoConstraints = false
        let stCfg = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        statusIconView.image = UIImage(systemName: "circle.dashed", withConfiguration: stCfg)
        statusIconView.tintColor = DiagnosticCSSTheme.blue.withAlphaComponent(0.6)
        statusIconView.contentMode = .scaleAspectFit

        let statusLabel = UILabel()
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.text = "Not checked yet"
        statusLabel.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        statusLabel.textColor = DiagnosticCSSTheme.pureBlack
        statusLabel.numberOfLines = 0

        statusBox.addSubview(statusIconView)
        statusBox.addSubview(statusLabel)

        container.addSubview(badgeBox)
        container.addSubview(titleLabel)
        container.addSubview(pillView)
        container.addSubview(statusBox)

        NSLayoutConstraint.activate([
            badgeBox.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 13),
            badgeBox.topAnchor.constraint(equalTo: container.topAnchor, constant: 13),
            badgeBox.widthAnchor.constraint(equalToConstant: 30),
            badgeBox.heightAnchor.constraint(equalToConstant: 30),

            symbolImageView.centerXAnchor.constraint(equalTo: badgeBox.centerXAnchor),
            symbolImageView.centerYAnchor.constraint(equalTo: badgeBox.centerYAnchor),

            spinner.centerXAnchor.constraint(equalTo: badgeBox.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: badgeBox.centerYAnchor),

            pillView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -13),
            pillView.centerYAnchor.constraint(equalTo: badgeBox.centerYAnchor),
            pillView.heightAnchor.constraint(equalToConstant: 22),

            pillLabel.leadingAnchor.constraint(equalTo: pillView.leadingAnchor, constant: 8),
            pillLabel.trailingAnchor.constraint(equalTo: pillView.trailingAnchor, constant: -8),
            pillLabel.centerYAnchor.constraint(equalTo: pillView.centerYAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: badgeBox.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: pillView.leadingAnchor, constant: -8),
            titleLabel.centerYAnchor.constraint(equalTo: badgeBox.centerYAnchor),

            statusBox.topAnchor.constraint(equalTo: badgeBox.bottomAnchor, constant: 10),
            statusBox.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 13),
            statusBox.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -13),
            statusBox.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12),

            statusIconView.leadingAnchor.constraint(equalTo: statusBox.leadingAnchor, constant: 10),
            statusIconView.centerYAnchor.constraint(equalTo: statusBox.centerYAnchor),
            statusIconView.widthAnchor.constraint(equalToConstant: 18),
            statusIconView.heightAnchor.constraint(equalToConstant: 18),

            statusLabel.topAnchor.constraint(equalTo: statusBox.topAnchor, constant: 9),
            statusLabel.leadingAnchor.constraint(equalTo: statusIconView.trailingAnchor, constant: 8),
            statusLabel.trailingAnchor.constraint(equalTo: statusBox.trailingAnchor, constant: -10),
            statusLabel.bottomAnchor.constraint(equalTo: statusBox.bottomAnchor, constant: -9)
        ])

        return StepCardViews(
            container: container,
            badgeBox: badgeBox,
            symbolImageView: symbolImageView,
            spinner: spinner,
            titleLabel: titleLabel,
            pillView: pillView,
            pillLabel: pillLabel,
            statusBox: statusBox,
            statusIconView: statusIconView,
            statusLabel: statusLabel,
            accentColor: spec.accentColor
        )
    }

    private func setupRemediationSection()
    {
        remediationSectionWrapper.translatesAutoresizingMaskIntoConstraints = false
        remediationSectionWrapper.backgroundColor = .clear
        remediationSectionWrapper.isHidden = true

        let header = makeSectionHeader(
            title: "RECOMMENDED FIXES FOR DETECTED ISSUES",
            icon: "cross.vial.fill",
            accentColor: DiagnosticCSSTheme.magenta
        )

        remediationContainer.translatesAutoresizingMaskIntoConstraints = false
        remediationContainer.backgroundColor = DiagnosticCSSTheme.white
        remediationContainer.layer.cornerRadius = DiagnosticCSSTheme.cornerRadius
        remediationContainer.layer.borderWidth = 1.3
        remediationContainer.layer.borderColor = DiagnosticCSSTheme.orange.withAlphaComponent(0.55).cgColor
        remediationContainer.layer.shadowColor = DiagnosticCSSTheme.orange.cgColor
        remediationContainer.layer.shadowOffset = CGSize(width: 0, height: 5)
        remediationContainer.layer.shadowRadius = 12
        remediationContainer.layer.shadowOpacity = 0.12

        let innerBox = UIView()
        innerBox.translatesAutoresizingMaskIntoConstraints = false
        innerBox.backgroundColor = DiagnosticCSSTheme.orange.withAlphaComponent(0.08)
        innerBox.layer.cornerRadius = 13
        innerBox.layer.borderWidth = 1.0
        innerBox.layer.borderColor = DiagnosticCSSTheme.orange.withAlphaComponent(0.28).cgColor

        remediationTextLabel.translatesAutoresizingMaskIntoConstraints = false
        remediationTextLabel.font = UIFont.systemFont(ofSize: 13.5, weight: .semibold)
        remediationTextLabel.textColor = DiagnosticCSSTheme.pureBlack
        remediationTextLabel.numberOfLines = 0

        innerBox.addSubview(remediationTextLabel)
        remediationContainer.addSubview(innerBox)

        let vStack = UIStackView(arrangedSubviews: [header, remediationContainer])
        vStack.translatesAutoresizingMaskIntoConstraints = false
        vStack.axis = .vertical
        vStack.spacing = 8
        remediationSectionWrapper.addSubview(vStack)

        NSLayoutConstraint.activate([
            vStack.topAnchor.constraint(equalTo: remediationSectionWrapper.topAnchor),
            vStack.leadingAnchor.constraint(equalTo: remediationSectionWrapper.leadingAnchor),
            vStack.trailingAnchor.constraint(equalTo: remediationSectionWrapper.trailingAnchor),
            vStack.bottomAnchor.constraint(equalTo: remediationSectionWrapper.bottomAnchor),

            innerBox.topAnchor.constraint(equalTo: remediationContainer.topAnchor, constant: 12),
            innerBox.leadingAnchor.constraint(equalTo: remediationContainer.leadingAnchor, constant: 12),
            innerBox.trailingAnchor.constraint(equalTo: remediationContainer.trailingAnchor, constant: -12),
            innerBox.bottomAnchor.constraint(equalTo: remediationContainer.bottomAnchor, constant: -12),

            remediationTextLabel.topAnchor.constraint(equalTo: innerBox.topAnchor, constant: 12),
            remediationTextLabel.leadingAnchor.constraint(equalTo: innerBox.leadingAnchor, constant: 12),
            remediationTextLabel.trailingAnchor.constraint(equalTo: innerBox.trailingAnchor, constant: -12),
            remediationTextLabel.bottomAnchor.constraint(equalTo: innerBox.bottomAnchor, constant: -12)
        ])

        contentStack.addArrangedSubview(remediationSectionWrapper)
    }

    // MARK: - UI State Updates

    private func updateNetworkBadge()
    {
        let hasWifi = minimuxer.network.isWifiSatisfied
        if hasWifi {
            networkPillView.isHidden = false
            networkBadgeLabel.text = "🛜 Current Network: Wi-Fi (Direct check without disabling Cellular)"
            networkPillView.backgroundColor = DiagnosticCSSTheme.green.withAlphaComponent(0.28)
        } else {
            networkBadgeLabel.text = nil
            networkPillView.isHidden = true
        }
    }

    private func cleanStatusMessage(_ raw: String) -> String
    {
        return raw
            .replacingOccurrences(of: "✅ ", with: "")
            .replacingOccurrences(of: "❌ ", with: "")
            .replacingOccurrences(of: "⚠️ ", with: "")
    }

    private func updateStep(_ index: Int, state: CheckState)
    {
        guard index >= 0 && index < stepCards.count else { return }
        let card = stepCards[index]
        let stCfg = UIImage.SymbolConfiguration(pointSize: 14.5, weight: .bold)

        switch state
        {
        case .idle:
            card.spinner.stopAnimating()
            card.symbolImageView.isHidden = false
            card.pillLabel.text = "Pending"
            card.pillLabel.textColor = card.accentColor
            card.pillView.backgroundColor = card.accentColor.withAlphaComponent(0.12)
            card.pillView.layer.borderColor = card.accentColor.withAlphaComponent(0.25).cgColor

            card.statusBox.backgroundColor = DiagnosticCSSTheme.light
            card.statusBox.layer.borderColor = DiagnosticCSSTheme.innerBorder.cgColor
            card.statusIconView.image = UIImage(systemName: "clock.badge.questionmark", withConfiguration: stCfg)
            card.statusIconView.tintColor = card.accentColor
            card.statusLabel.text = "Tap the Run Diagnostics button above to start checking..."
            card.statusLabel.textColor = DiagnosticCSSTheme.pureBlack

        case .running(let msg):
            card.symbolImageView.isHidden = true
            card.spinner.startAnimating()
            card.pillLabel.text = "Checking..."
            card.pillLabel.textColor = DiagnosticCSSTheme.blue
            card.pillView.backgroundColor = DiagnosticCSSTheme.blue.withAlphaComponent(0.14)
            card.pillView.layer.borderColor = DiagnosticCSSTheme.blue.withAlphaComponent(0.35).cgColor

            card.statusBox.backgroundColor = DiagnosticCSSTheme.blue.withAlphaComponent(0.08)
            card.statusBox.layer.borderColor = DiagnosticCSSTheme.blue.withAlphaComponent(0.28).cgColor
            card.statusIconView.image = UIImage(systemName: "waveform.path.ecg", withConfiguration: stCfg)
            card.statusIconView.tintColor = DiagnosticCSSTheme.blue
            card.statusLabel.text = cleanStatusMessage(msg)
            card.statusLabel.textColor = DiagnosticCSSTheme.blue

        case .success(let msg):
            card.spinner.stopAnimating()
            card.symbolImageView.isHidden = false
            card.pillLabel.text = "Good • Stable"
            card.pillLabel.textColor = DiagnosticCSSTheme.green
            card.pillView.backgroundColor = DiagnosticCSSTheme.green.withAlphaComponent(0.15)
            card.pillView.layer.borderColor = DiagnosticCSSTheme.green.withAlphaComponent(0.35).cgColor

            card.statusBox.backgroundColor = DiagnosticCSSTheme.green.withAlphaComponent(0.09)
            card.statusBox.layer.borderColor = DiagnosticCSSTheme.green.withAlphaComponent(0.30).cgColor
            card.statusIconView.image = UIImage(systemName: "checkmark.circle.fill", withConfiguration: stCfg)
            card.statusIconView.tintColor = DiagnosticCSSTheme.green
            card.statusLabel.text = cleanStatusMessage(msg)
            card.statusLabel.textColor = DiagnosticCSSTheme.pureBlack

        case .warning(let msg):
            card.spinner.stopAnimating()
            card.symbolImageView.isHidden = false
            card.pillLabel.text = "Attention Needed"
            card.pillLabel.textColor = DiagnosticCSSTheme.orange
            card.pillView.backgroundColor = DiagnosticCSSTheme.orange.withAlphaComponent(0.16)
            card.pillView.layer.borderColor = DiagnosticCSSTheme.orange.withAlphaComponent(0.38).cgColor

            card.statusBox.backgroundColor = DiagnosticCSSTheme.orange.withAlphaComponent(0.10)
            card.statusBox.layer.borderColor = DiagnosticCSSTheme.orange.withAlphaComponent(0.35).cgColor
            card.statusIconView.image = UIImage(systemName: "exclamationmark.triangle.fill", withConfiguration: stCfg)
            card.statusIconView.tintColor = DiagnosticCSSTheme.orange
            card.statusLabel.text = cleanStatusMessage(msg)
            card.statusLabel.textColor = DiagnosticCSSTheme.pureBlack

        case .failure(let msg):
            card.spinner.stopAnimating()
            card.symbolImageView.isHidden = false
            card.pillLabel.text = "Issue Detected"
            card.pillLabel.textColor = DiagnosticCSSTheme.red
            card.pillView.backgroundColor = DiagnosticCSSTheme.red.withAlphaComponent(0.15)
            card.pillView.layer.borderColor = DiagnosticCSSTheme.red.withAlphaComponent(0.38).cgColor

            card.statusBox.backgroundColor = DiagnosticCSSTheme.red.withAlphaComponent(0.09)
            card.statusBox.layer.borderColor = DiagnosticCSSTheme.red.withAlphaComponent(0.32).cgColor
            card.statusIconView.image = UIImage(systemName: "xmark.octagon.fill", withConfiguration: stCfg)
            card.statusIconView.tintColor = DiagnosticCSSTheme.red
            card.statusLabel.text = cleanStatusMessage(msg)
            card.statusLabel.textColor = DiagnosticCSSTheme.pureBlack
        }
    }

    private func resetAllStepsToIdle()
    {
        for i in 0..<stepCards.count
        {
            stepCards[i].titleLabel.text = stepSpecs[i].title
            updateStep(i, state: .idle)
        }
        remediationSectionWrapper.isHidden = true
        remediationTextLabel.text = nil
    }

    private func showRemediation(_ tips: [String])
    {
        guard !tips.isEmpty else {
            remediationSectionWrapper.isHidden = true
            return
        }

        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 4.5
        let formatted = tips.map { "💊 \($0)" }.joined(separator: "\n\n")
        remediationTextLabel.attributedText = NSAttributedString(
            string: formatted,
            attributes: [
                .font: UIFont.systemFont(ofSize: 13.5, weight: .bold),
                .foregroundColor: DiagnosticCSSTheme.pureBlack,
                .paragraphStyle: paragraph
            ]
        )
        remediationSectionWrapper.isHidden = false
    }

    // MARK: - Button Animations & Diagnostic Event Handling

    @objc private func handleStartButtonTouchDown()
    {
        UIView.animate(withDuration: 0.12) {
            self.startButton.transform = CGAffineTransform(translationX: 3, y: -1).scaledBy(x: 0.97, y: 0.97)
        }
    }

    @objc private func handleStartButtonTouchUp()
    {
        UIView.animate(withDuration: 0.28, delay: 0, usingSpringWithDamping: 0.62, initialSpringVelocity: 0.5, options: .curveEaseOut) {
            self.startButton.transform = .identity
        }
    }

    @objc private func handleStartButtonTapped()
    {
        handleStartButtonTouchUp()
        guard !isRunningDiagnostic else { return }
        isRunningDiagnostic = true
        startButton.isEnabled = false
        startButton.alpha = 0.75
        startButton.setTitle("  ⏳ RUNNING SYSTEM DIAGNOSTICS...  ", for: .normal)

        resetAllStepsToIdle()
        updateNetworkBadge()

        Task { @MainActor in
            await runFullDiagnosticFlow()
            self.isRunningDiagnostic = false
            self.startButton.isEnabled = true
            self.startButton.alpha = 1.0
            self.startButton.setTitle("  🩺 TAP HERE TO RUN DIAGNOSTICS  ", for: .normal)
            self.updateNetworkBadge()
        }
    }

    // ========================================================================
    // MARK: - 6-STEP LIVE SYSTEM DIAGNOSTIC WORKFLOW
    // ========================================================================

    private func runFullDiagnosticFlow() async
    {
        var remediationTips: [String] = []
        var didToggleOffCellularInStep2 = false

        // Ensure Cellular Data is always restored if the process terminates early
        defer {
            if didToggleOffCellularInStep2 {
                Task {
                    _ = await CellularRefreshManager.shared.turnOnDataIfNeeded()
                }
            }
        }

        // ––––––––––––––––––––––––––––––––––
        // 🛑 STEP 1: CHECK LOCALDEVVPN FIRST (MANDATORY)
        // ––––––––––––––––––––––––––––––––––
        updateStep(0, state: .running("Scanning tun/utun network interfaces for LocalDevVPN..."))
        try? await Task.sleep(nanoseconds: 250_000_000)

        let vpnActive = await checkLocalDevVPNActive()
        guard vpnActive else {
            updateStep(0, state: .failure("❌ LocalDevVPN is not enabled! Diagnostic stopped."))
            remediationTips.append("LocalDevVPN Not Enabled: Please open the LocalDevVPN (or StosVPN) app and toggle the VPN connection ON, then return here and run diagnostics again!")
            showRemediation(remediationTips)
            return
        }

        let isWifi = minimuxer.network.isWifiSatisfied
        updateStep(0, state: .success(isWifi ? "✅ LocalDevVPN Active (Using Wi-Fi)" : "✅ LocalDevVPN Active (Using Cellular)"))

        // ––––––––––––––––––––––––––––––––––
        // 📱 STEP 2: CHECK PAIRING FILE & iOS BACKGROUND TUNNEL (127.0.0.1)
        // ––––––––––––––––––––––––––––––––––
        updateStep(1, state: .running("Layer 1: Verifying Pairing File structure..."))
        try? await Task.sleep(nanoseconds: 200_000_000)

        // Layer 1: Verify Pairing File exists and has valid XML/Plist structure
        guard let pairingString = PairingFileManager.shared.fetchPairingFile(),
              let pairingData = pairingString.data(using: .utf8),
              let plist = try? PropertyListSerialization.propertyList(from: pairingData, options: [], format: nil) as? [String: Any],
              !plist.isEmpty else
        {
            updateStep(1, state: .failure("❌ Missing or corrupted Pairing File (Reconnect to a computer to regenerate)!"))
            remediationTips.append("Missing Pairing File: Connect your iPhone/iPad to a computer, use idevicepair (or jitterbugpair) to generate a new pairing file, and import it into the app.")
            showRemediation(remediationTips)
            return
        }

        // Layer 2: If NO WI-FI -> Automatically trigger Shortcut to turn OFF Cellular Data to free up 127.0.0.1
        if !minimuxer.network.isWifiSatisfied
        {
            updateStep(1, state: .running("No Wi-Fi detected: Triggering Shortcut to turn OFF Cellular Data to test 127.0.0.1 tunnel..."))
            didToggleOffCellularInStep2 = await CellularRefreshManager.shared.turnOffDataIfNeeded()
        }

        updateStep(1, state: .running("Layer 2: Pinging background lockdownd tunnel (Minimuxer)..."))

        let lockdownOK = await testMinimuxerLiveLockdownConnection()
        if lockdownOK
        {
            updateStep(1, state: .success("✅ Pairing & Background Tunnel: Working flawlessly!"))
        }
        else
        {
            let errMsg = "❌ Pairing File error, Trusted Computers issue on iPhone, or stuck iOS background tunnel!"
            updateStep(1, state: .failure(errMsg))
            remediationTips.append("Stuck Background Tunnel / Pairing Error: Restart your iPhone/iPad and try again. If the error persists, connect to a computer to re-establish Trust and generate a fresh Pairing File!")
        }

        // 🔄 Automatically turn Cellular Data BACK ON right after Step 2 completes (if turned off earlier)
        // so Step 3 has internet connectivity to test the Anisette Server and avoid battery drain!
        if didToggleOffCellularInStep2
        {
            updateStep(2, state: .running("Triggering Shortcut to turn Cellular Data back ON to test Anisette Server..."))
            _ = await CellularRefreshManager.shared.turnOnDataIfNeeded(addOnDelay: 1.5)
            didToggleOffCellularInStep2 = false
            // Wait for Cellular Data connection to stabilize
            try? await Task.sleep(nanoseconds: 1_500_000_000)
        }

        // ––––––––––––––––––––––––––––––––––
        // 🌐 STEP 3: CHECK ANISETTE SERVER (TEST ACTUAL REFRESH PAYLOAD)
        // ––––––––––––––––––––––––––––––––––
        updateStep(2, state: .running("Checking security headers from Anisette Server..."))
        let anisetteResult = await checkAnisetteServerHealth()
        switch anisetteResult
        {
        case .success(let info):
            updateStep(2, state: .success(info))
        case .warning(let warn):
            updateStep(2, state: .warning(warn))
            remediationTips.append("Anisette Warning: \(warn)")
        case .failure(let err):
            updateStep(2, state: .failure(err))
            remediationTips.append("Anisette Server Error: The current server did not return complete security headers (X-Apple-I-MD / machineID) required to Refresh Apps. Please go to Settings -> Anisette Server to switch to another server!")
        default:
            break
        }

        // ––––––––––––––––––––––––––––––––––
        // 🔐 STEP 4: CHECK ROOT CERTIFICATE
        // ––––––––––––––––––––––––––––––––––
        updateStep(3, state: .running("Checking Development Certificate and Apple ID Account..."))
        try? await Task.sleep(nanoseconds: 150_000_000)

        let certCheck = checkActiveRootCertificate()
        if let rootSerial = certCheck.serialNumber
        {
            updateStep(3, state: .success(certCheck.message))

            // ––––––––––––––––––––––––––––––––––
            // 📦 STEP 5: CHECK CERTIFICATE SYNC FOR EACH INSTALLED APP
            // ––––––––––––––––––––––––––––––––––
            updateStep(4, state: .running("Scanning and verifying certificates for all installed apps..."))
            try? await Task.sleep(nanoseconds: 150_000_000)

            let appSync = checkInstalledAppsCertificateSync(activeRootSerial: rootSerial)
            let appWord = appSync.totalCount == 1 ? "app" : "apps"
            stepCards[4].titleLabel.text = "5. Installed Apps (\(appSync.totalCount) \(appWord))"

            if appSync.mismatchedAppNames.isEmpty
            {
                let verbPhrase = appSync.totalCount == 1 ? "app uses" : "apps use"
                updateStep(4, state: .success("✅ App Sync: All \(appSync.totalCount) \(verbPhrase) the current certificate."))
            }
            else
            {
                let listText = appSync.mismatchedAppNames.joined(separator: ", ")
                updateStep(4, state: .warning("⚠️ Certificate mismatch detected in: [\(listText)]"))
                remediationTips.append("Apps [\(listText)] are signed with an older certificate (different from the current root certificate): Return to the My Apps tab, long-press [\(listText)], and select Re-sign / Refresh to apply the new certificate!")
            }
        }
        else
        {
            updateStep(3, state: .failure(certCheck.message))
            remediationTips.append("Root Certificate Error: No valid certificate found or you are not signed in to an Apple ID. Please go to Settings -> Account to sign in again and refresh your apps.")
            updateStep(4, state: .warning("⚠️ Unable to verify because no valid Root Certificate was found in Step 4."))
        }

        // ––––––––––––––––––––––––––––––––––
        // 🧩 STEP 6: CHECK UNIFIED MAIN ID STANDARD (SINGLE MAIN ID - REFRESH OPTIMIZATION)
        // ––––––––––––––––––––––––––––––––––
        updateStep(5, state: .running("Checking App ID structure and App Extensions of installed apps..."))
        try? await Task.sleep(nanoseconds: 150_000_000)

        let idProfileCheck = checkInstalledAppsMainProfileStandard()
        if idProfileCheck.legacyMultiIDAppNames.isEmpty
        {
            if idProfileCheck.checkedCount == 0 {
                updateStep(5, state: .success("✅ System is using the latest unified single Main ID standard (Optimized refresh & App ID conservation)."))
            } else {
                updateStep(5, state: .success("✅ Latest ID Standard: All apps use a single Main ID (Extensions piggyback seamlessly for ultra-stable refreshes)."))
            }
        }
        else
        {
            let legacyListText = idProfileCheck.legacyMultiIDAppNames.joined(separator: ", ")
            updateStep(5, state: .warning("⚠️ Legacy multi-ID structure detected in: [\(legacyListText)]"))
            remediationTips.append("Standardize App ID structure for [\(legacyListText)]: These apps contain app extensions and were installed using an older version (registering separate App IDs), which can easily hit the 10-App-ID limit or cause errors during Refresh. Return to My Apps, long-press [\(legacyListText)], and select Re-sign (or reinstall the .ipa over it) to migrate to the latest single Main ID standard without losing data!")
        }

        showRemediation(remediationTips)
    }

    // ========================================================================
    // MARK: - DETAILED TECHNICAL DIAGNOSTIC HELPERS
    // ========================================================================

    /// Step 1: Scan tun/utun network interfaces to check whether LocalDevVPN is active and assigned an IP
    private func checkLocalDevVPNActive() async -> Bool
    {
        #if targetEnvironment(simulator)
        return true
        #else
        if let tunnelIp = ConnectionConfig.shared.tunnelIfaceIp,
           !tunnelIp.isEmpty && tunnelIp != "0.0.0.0" {
            if Self.hasActiveLocalDevVPNUtunInterface() {
                return true
            }
        }
        if Self.hasActiveLocalDevVPNUtunInterface() {
            return true
        }
        let readyResult = await minimuxer.core.isReady(withNetworkCheck: true)
        if case .success(true) = readyResult {
            return true
        }
        if case .failure(let err) = readyResult {
            if case .noVPN = err { return false }
            if case .invalidVPN = err { return false }
        }
        return false
        #endif
    }

    private nonisolated static func hasActiveLocalDevVPNUtunInterface() -> Bool
    {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return false }
        defer { freeifaddrs(ifaddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr
        {
            let flags = Int32(current.pointee.ifa_flags)
            let isUp = (flags & IFF_UP) != 0 && (flags & IFF_RUNNING) != 0
            let isPointToPoint = (flags & IFF_POINTOPOINT) != 0

            if isUp && isPointToPoint,
               let namePtr = current.pointee.ifa_name,
               let addr = current.pointee.ifa_addr
            {
                let name = String(cString: namePtr)
                if name.hasPrefix("utun") || name.hasPrefix("tun") || name.hasPrefix("ppp")
                {
                    let family = Int32(addr.pointee.sa_family)
                    if family == AF_INET
                    {
                        let sin = addr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee }
                        var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
                        var addrCopy = sin.sin_addr
                        inet_ntop(AF_INET, &addrCopy, &buffer, socklen_t(INET_ADDRSTRLEN))
                        let ipString = String(cString: buffer)
                        if ipString.hasPrefix("10.7.") {
                            return true
                        }
                    }
                    else if family == AF_INET6
                    {
                        let sin6 = addr.withMemoryRebound(to: sockaddr_in6.self, capacity: 1) { $0.pointee }
                        let bytes = withUnsafeBytes(of: sin6.sin6_addr) { Array($0) }
                        if bytes.count >= 2 && (bytes[0] == 0xfd || bytes[0] == 0xfc) {
                            return true
                        }
                    }
                }
            }
            ptr = current.pointee.ifa_next
        }
        return false
    }

    /// Step 2: Open a live connection session to lockdownd via Minimuxer (6.5s timeout to prevent hangs)
    private func testMinimuxerLiveLockdownConnection() async -> Bool
    {
        #if targetEnvironment(simulator)
        return true
        #else
        await minimuxer.network.refreshEndpoint()
        if let udid = try? await fetchUDID(forceLive: true), !udid.isEmpty {
            return true
        }
        return await CellularRefreshManager.shared.resetAndPrepareMinimuxer(timeout: 6.5)
        #endif
    }

    /// Step 3: Check whether the Anisette Server returns complete JSON security headers required for Refresh/Sign-In
    private func checkAnisetteServerHealth() async -> CheckState
    {
        let defaults = UserDefaults.standard
        let candidateURLString: String = {
            if defaults.textServer,
               let custom = defaults.textInputAnisetteURL?.trimmingCharacters(in: .whitespacesAndNewlines),
               !custom.isEmpty {
                return custom
            }
            if let customURL = defaults.customAnisetteURL?.trimmingCharacters(in: .whitespacesAndNewlines),
               !customURL.isEmpty {
                return customURL
            }
            let menuURL = defaults.menuAnisetteURL.trimmingCharacters(in: .whitespacesAndNewlines)
            return menuURL.isEmpty ? AppConstants.Anisette.Servers.defaultServerURL : menuURL
        }()

        guard let url = URL(string: candidateURLString) else {
            return .failure("❌ Invalid Anisette Server URL: \(candidateURLString)")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 8.0
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData

        let startTime = Date()
        do
        {
            let (data, response) = try await URLSession.shared.data(for: request)
            let elapsedMs = Int(Date().timeIntervalSince(startTime) * 1000)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                return .failure("❌ Anisette Server returned HTTP \(code) (\(url.host ?? candidateURLString)). Please switch to another server!")
            }

            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return .failure("❌ Anisette Server data error (Did not return valid JSON).")
            }

            let md = (json["X-Apple-I-MD"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let mdm = (json["X-Apple-I-MD-M"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let machineID = (json["machineID"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

            guard !md.isEmpty && !mdm.isEmpty else {
                return .failure("❌ Anisette Server data error (Server is reachable but missing X-Apple-I-MD / X-Apple-I-MD-M headers required for Refresh). Please go to Settings -> Anisette Server and switch to another server!")
            }

            let hostName = url.host ?? candidateURLString
            let modeNote = defaults.useOnDeviceAnisette ? " [On-Device Anisette + Server \(hostName)]" : " [\(hostName)]"
            let extraCheck = !machineID.isEmpty ? "Valid MD/MD-M/machineID" : "Valid MD/MD-M"
            return .success("✅ Excellent (\(extraCheck) - \(elapsedMs)ms)\(modeNote)")
        }
        catch
        {
            if defaults.useOnDeviceAnisette {
                return .warning("⚠️ Unable to reach backup server (\(url.host ?? "Anisette")), but On-Device Anisette is enabled.")
            }
            return .failure("❌ Unable to connect to Anisette Server (\(url.host ?? candidateURLString)). Please check your internet connection or switch to another server!")
        }
    }

    /// Normalize certificate Serial string (strip whitespace, ':', '0x' prefix, and leading zeros) for accurate comparison
    private static func normalizeSerial(_ raw: String?) -> String
    {
        guard let raw else { return "" }
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: ":", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
        if cleaned.hasPrefix("0x") {
            cleaned = String(cleaned.dropFirst(2))
        }
        while cleaned.count > 1 && cleaned.first == "0" {
            cleaned.removeFirst()
        }
        return cleaned
    }

    /// Step 4: Check the active Root Certificate stored in Keychain / DatabaseManager
    private func checkActiveRootCertificate() -> (serialNumber: String?, message: String)
    {
        let context = DatabaseManager.shared.viewContext
        var hasActiveAccount = false

        context.performAndWait {
            hasActiveAccount = (DatabaseManager.shared.activeAccount(in: context) != nil)
        }

        let activeCertSerial = CertificateManager.shared.activeCertificate?.serialNumber
            ?? CertificateManager.shared.getSigningCertificate(at: Bundle.Info.activeBundleURL)?.serialNumber

        guard let serial = activeCertSerial?.trimmingCharacters(in: .whitespacesAndNewlines),
              !serial.isEmpty else {
            return (nil, "❌ Invalid certificate or Apple ID not signed in!")
        }

        let shortSerial = serial.count > 10 ? "\(serial.prefix(10))..." : serial
        let accountNote = hasActiveAccount ? "Apple ID Signed In" : "Saved Certificate"
        return (serial, "✅ Valid (\(accountNote) • Serial: \(shortSerial))")
    }

    /// Step 5: Scan all InstalledApp entries in DatabaseManager and compare their certificates against the Root Certificate from Step 4
    private func checkInstalledAppsCertificateSync(activeRootSerial: String) -> (totalCount: Int, mismatchedAppNames: [String])
    {
        let context = DatabaseManager.shared.viewContext
        var total = 0
        var mismatched: [String] = []

        let normalizedRoot = Self.normalizeSerial(activeRootSerial)
        let activeTeamID: String? = {
            var teamID: String?
            context.performAndWait {
                teamID = DatabaseManager.shared.activeTeam(in: context)?.identifier
            }
            return teamID
        }()

        context.performAndWait {
            let allApps = InstalledApp.all(in: context)
            total = allApps.count
            var didRepairDatabase = false

            for app in allApps
            {
                // 1. Read serial stored in DB
                var resolvedSerial = app.certificateSerialNumber?.trimmingCharacters(in: .whitespacesAndNewlines)

                // 2. If DB field is empty (because InstallAppOperation only sets overrideSigningCertificate),
                // read from where SideStore actually stores the app's signed certificate:
                // (a) CertificateManager.shared.getSigningCertificate(for: app) -> reads signing_certificate.der
                // NEVER call getSigningCertificate(at: app.fileURL) because app.fileURL is the original unsigned IPA Payload!
                if resolvedSerial == nil || resolvedSerial!.isEmpty {
                    if let signedCert = CertificateManager.shared.getSigningCertificate(for: app) {
                        resolvedSerial = signedCert.serialNumber
                    }
                }

                // (b) Read from the App's Resigned Provisioning Profile (identical to AppInfoView.swift)
                let resignedProfile = app.customProvisioningProfile
                if resolvedSerial == nil || resolvedSerial!.isEmpty,
                   let profileCerts = resignedProfile?.certificates,
                   !profileCerts.isEmpty
                {
                    if let matched = profileCerts.first(where: { Self.normalizeSerial($0.serialNumber) == normalizedRoot }) {
                        resolvedSerial = matched.serialNumber
                    } else {
                        resolvedSerial = profileCerts.first?.serialNumber
                    }
                }

                let normalizedAppSerial = Self.normalizeSerial(resolvedSerial)
                var isMatchedWithRoot = false

                if !normalizedAppSerial.isEmpty && !normalizedRoot.isEmpty {
                    if normalizedAppSerial == normalizedRoot {
                        isMatchedWithRoot = true
                    } else if let profileCerts = resignedProfile?.certificates,
                              profileCerts.contains(where: { Self.normalizeSerial($0.serialNumber) == normalizedRoot }) {
                        resolvedSerial = activeRootSerial
                        isMatchedWithRoot = true
                    }
                } else {
                    // 3. If the App does not store a separate .der file and shares the Main Profile (useMainProfile == true)
                    // or belongs to the same Team ID and has not expired -> Sync cleanly with the current Root Certificate
                    let effectiveExpiration = resignedProfile?.expirationDate ?? app.expirationDate
                    let sameTeam = (activeTeamID == nil) || (app.team?.identifier == activeTeamID) || (resignedProfile?.teamIdentifier == activeTeamID)
                    if effectiveExpiration > Date() && (app.useMainProfile || sameTeam) {
                        resolvedSerial = activeRootSerial
                        isMatchedWithRoot = true
                    }
                }

                if isMatchedWithRoot {
                    // Auto-populate certificateSerialNumber back into DB (so AppInfoView displays the Certificate Serial row)
                    let finalSerial = (resolvedSerial?.isEmpty == false) ? resolvedSerial! : activeRootSerial
                    if app.certificateSerialNumber != finalSerial {
                        app.certificateSerialNumber = finalSerial
                        didRepairDatabase = true
                    }
                    if app.certificateStatus != .valid(isCrossSigned: false) {
                        app.certificateStatus = .valid(isCrossSigned: false)
                        didRepairDatabase = true
                    }
                } else {
                    mismatched.append(app.name)
                }
            }

            if didRepairDatabase && context.hasChanges {
                try? context.save()
            }
        }

        mismatched.sort()
        return (total, mismatched)
    }

    /// Step 6: Check whether installed apps containing app extensions (.appex) are still using the legacy multi-ID standard (useMainProfile == false)
    private func checkInstalledAppsMainProfileStandard() -> (checkedCount: Int, legacyMultiIDAppNames: [String])
    {
        let context = DatabaseManager.shared.viewContext
        var checkedCount = 0
        var legacyApps: [String] = []

        // Ensure default system configuration always favors the unified single Main ID standard (.useMainProfile)
        if UserDefaults.standard.customizeAppExtensions == .keepAll {
            UserDefaults.standard.customizeAppExtensions = .useMainProfile
        }

        context.performAndWait {
            let allApps = InstalledApp.all(in: context)
            var didSyncSafeApps = false

            for app in allApps
            {
                // Skip SideStore / LiveContainer+SideStore itself as the system manages it via a dedicated mechanism
                if app.bundleIdentifier == StoreApp.altstoreAppID || app.bundleIdentifier.isAltStoreAppID
                {
                    continue
                }

                checkedCount += 1

                // Check whether the cached app bundle (app.fileURL) actually contains any app extensions (.appex)
                let hasExtensionsInBundle: Bool = {
                    if let cachedBundle = ALTApplication(fileURL: app.fileURL) {
                        if cachedBundle.isAltStoreApp {
                            return false
                        }
                        return !cachedBundle.appExtensions.isEmpty
                    }
                    let plugInsURL = app.fileURL.appendingPathComponent("PlugIns")
                    if let items = try? FileManager.default.contentsOfDirectory(at: plugInsURL, includingPropertiesForKeys: nil) {
                        return items.contains { $0.pathExtension.lowercased() == "appex" }
                    }
                    return false
                }()

                if !hasExtensionsInBundle {
                    // App has no extensions (or Remove Extensions was selected during installation):
                    // Uses only 1 Main ID in practice -> 100% safe, auto-sync useMainProfile = true
                    if !app.useMainProfile {
                        app.useMainProfile = true
                        didSyncSafeApps = true
                    }
                } else {
                    // App DOES contain app extensions (.appex):
                    // If useMainProfile == false -> Definitely installed from an older version registering separate extension IDs!
                    if !app.useMainProfile {
                        legacyApps.append(app.name)
                    }
                }
            }

            if didSyncSafeApps && context.hasChanges {
                try? context.save()
            }
        }

        legacyApps.sort()
        return (checkedCount, legacyApps)
    }
}
