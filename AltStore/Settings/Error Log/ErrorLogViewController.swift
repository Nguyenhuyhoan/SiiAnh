
//
//  ErrorLogViewController.swift
//  AltStore
//
//  Created by Riley Testut on 9/6/22.
//  Copyright © 2022 Riley Testut. All rights reserved.
//

@preconcurrency import UIKit
import CoreData
import Nuke
import SwiftUI

// MARK: - 🎨 STANDARD CSS THEME PALETTE (100% APP-WIDE SYNC & PURE BLACK HIGH-CONTRAST TEXT)
private struct ErrorLogCSSTheme {
    static let white = UIColor.white
    static let pureBlack = UIColor.black                                                      // #000000 (Pure black text for maximum contrast)
    static let light = UIColor(red: 245/255, green: 248/255, blue: 255/255, alpha: 1.0)       // #f5f8ff (Synced with innerRowBackground)
    static let border = UIColor(red: 220/255, green: 226/255, blue: 236/255, alpha: 1.0)      // #dce2ec (System-wide standard border)
    static let innerBorder = UIColor(red: 222/255, green: 229/255, blue: 240/255, alpha: 1.0) // #dee5f0
    static let blue = UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 1.0)          // #007bff (--primary-blue)
    static let purple = UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 1.0)       // #6f42c1 (--primary-purple)
    static let green = UIColor(red: 40/255, green: 167/255, blue: 69/255, alpha: 1.0)         // #28a745 (--primary-green)
    static let magenta = UIColor(red: 255/255, green: 0/255, blue: 255/255, alpha: 1.0)       // #ff00ff
    static let danger = UIColor(red: 220/255, green: 53/255, blue: 69/255, alpha: 1.0)       // #dc3545
    static let dark = UIColor.black                                                           // #000000

    // Gradient Background (#f3e0ff -> #e0f7ff)
    static let bgGradientStart = UIColor(red: 243/255, green: 224/255, blue: 255/255, alpha: 1.0).cgColor
    static let bgGradientEnd = UIColor(red: 224/255, green: 247/255, blue: 255/255, alpha: 1.0).cgColor

    // Hero Gradient (rgba(0,123,255,.95) -> rgba(111,66,193,.92))
    static let heroStart = UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.95).cgColor
    static let heroEnd = UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 0.92).cgColor

    static let cornerRadius: CGFloat = 18.0
    static let innerCornerRadius: CGFloat = 14.0
    /// Standard horizontal inset from screen edge to the Hero Banner & Error Cards
    static let cardHorizontalInset: CGFloat = 16.0
    /// Inner padding from the error card border to internal text content
    static let cardInnerPadding: CGFloat = 16.0
}

// MARK: - 🌈 PERSISTENT GRADIENT BACKGROUND VIEW
private final class ErrorLogGradientBackgroundView: UIView {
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
        self.isUserInteractionEnabled = false
        guard let gradientLayer = self.layer as? CAGradientLayer else { return }
        gradientLayer.colors = [ErrorLogCSSTheme.bgGradientStart, ErrorLogCSSTheme.bgGradientEnd]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
    }
}

// MARK: - ➖ BLUE - PURPLE ACCENT UNDERLINE VIEW (38x3.5pt SYSTEM-WIDE SYNC)
private final class ErrorLogAccentUnderlineView: UIView {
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
        gradientLayer.colors = [ErrorLogCSSTheme.blue.cgColor, ErrorLogCSSTheme.purple.cgColor]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.5)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 0.5)
        layer.cornerRadius = 1.75
        clipsToBounds = true
    }
}

final class ErrorLogViewController: UITableViewController
{
    private lazy var dataSource = self.makeDataSource()
    private var expandedErrorIDs = Set<NSManagedObjectID>()

    private var heroGradientLayer: CAGradientLayer?
    private weak var heroClipView: UIView?
    private var floatingClearAllButton: UIButton?

    private var isScrolling = false {
        didSet {
            guard self.isScrolling != oldValue else { return }
            self.updateButtonInteractivity()
        }
    }

    private lazy var timeFormatter: DateFormatter = {
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "en_US")
        dateFormatter.dateStyle = .none
        dateFormatter.timeStyle = .short
        return dateFormatter
    }()

    // Keep @IBOutlets intact so Storyboard connections never encounter runtime errors
    @IBOutlet private var exportLogButton: UIBarButtonItem?
    @IBOutlet private var clearLogButton: UIBarButtonItem!

    private var _exportedLogURL: URL?

    #if !os(tvOS)
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .darkContent
    }
    #endif

    override func viewDidLoad()
    {
        super.viewDidLoad()
        
        // Lock interface to standard CSS Light Mode so the system never forces a dark background
        self.overrideUserInterfaceStyle = .light
        self.view.overrideUserInterfaceStyle = .light
        self.tableView.overrideUserInterfaceStyle = .light
        
        // Hide default navigation title to sync full-bleed layout with SettingsViewController
        self.title = nil
        self.navigationItem.title = nil
        #if !os(tvOS)
        self.navigationItem.largeTitleDisplayMode = .never
        #endif
        
        // Synchronize horizontal margins of TableView so cell.contentView in .insetGrouped matches the 16pt Banner inset
        self.tableView.cellLayoutMarginsFollowReadableWidth = false
        self.tableView.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: 0,
            leading: ErrorLogCSSTheme.cardHorizontalInset,
            bottom: 0,
            trailing: ErrorLogCSSTheme.cardHorizontalInset
        )
        
        self.tableView.dataSource = self.dataSource
        self.dataSource.contentView = self.tableView
        self.tableView.prefetchDataSource = self.dataSource
        
        self.exportLogButton?.activityIndicatorView.color = .white
        
        if #unavailable(iOS 15)
        {
            self.navigationItem.rightBarButtonItems = [self.clearLogButton]
        }
        
        self.tableView.contentInset.top = 0
        self.tableView.contentInset.bottom = 50
        if #available(iOS 15.0, tvOS 15.0, *) {
            self.tableView.sectionHeaderTopPadding = 0
        }
        
        // ✨ ACTIVATE CSS THEME UI & TOP-RIGHT CLEAR ALL BUTTON ✨
        self.applySmartWebCSSTheme()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.navigationController?.setNavigationBarHidden(true, animated: animated)
        
        // Refresh objects from viewContext so errors newly logged from backgroundContext appear immediately
        DatabaseManager.shared.viewContext.refreshAllObjects()
        try? self.dataSource.fetchedResultsController.performFetch()
        self.tableView.reloadData()
        
        self.enforceBrightGradientBackground()
        self.setupFloatingClearAllButton()
        self.updateFloatingClearAllButtonState()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        self.floatingClearAllButton?.removeFromSuperview()
        self.floatingClearAllButton = nil
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let clipView = self.heroClipView {
            self.heroGradientLayer?.frame = clipView.bounds
        }
        self.enforceBrightGradientBackground()
        self.updateFloatingClearAllButtonState()
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?)
    {
        guard let loggedError = sender as? LoggedError, segue.identifier == "showErrorDetails" else { return }
        
        let navigationController = segue.destination as! UINavigationController
        
        let errorDetailsViewController = navigationController.viewControllers.first as! ErrorDetailsViewController
        errorDetailsViewController.loggedError = loggedError
    }

    @IBAction private func unwindFromErrorDetails(_ segue: UIStoryboardSegue)
    {
    }
}

// MARK: - ✨ CSS THEME SYSTEM & ERROR MESSAGE FORMATTING
private extension ErrorLogViewController
{
    func applySmartWebCSSTheme() {
        // 1. Ensure bright Gradient background stays active whether data is present or empty
        self.enforceBrightGradientBackground()
        self.tableView.separatorStyle = .none

        // 2. Build clean Hero Banner
        self.setupCSSHeroBanner()
    }

    /// Prevents the bright Gradient background from ever turning black when all logs are cleared
    func enforceBrightGradientBackground() {
        // Bright fallback background color in case backgroundView is temporarily swapped
        let fallbackBrightColor = UIColor(red: 235/255, green: 238/255, blue: 255/255, alpha: 1.0)
        self.view.backgroundColor = fallbackBrightColor
        self.tableView.backgroundColor = fallbackBrightColor
        
        // If dataSource attaches PlaceholderView as backgroundView (when list is empty)
        if let placeholder = self.tableView.backgroundView, !(placeholder is ErrorLogGradientBackgroundView) {
            placeholder.overrideUserInterfaceStyle = .light
            placeholder.backgroundColor = .clear
            
            let bgTag = 991122
            if let existingGradient = placeholder.viewWithTag(bgTag) {
                existingGradient.frame = placeholder.bounds
                placeholder.sendSubviewToBack(existingGradient)
            } else {
                let gradientBg = ErrorLogGradientBackgroundView(frame: placeholder.bounds)
                gradientBg.tag = bgTag
                gradientBg.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                placeholder.insertSubview(gradientBg, at: 0)
            }
        } else if self.tableView.backgroundView == nil {
            let bgView = ErrorLogGradientBackgroundView(frame: UIScreen.main.bounds)
            bgView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            self.tableView.backgroundView = bgView
        }
    }

    /// Styles the PlaceholderView (when all logs are cleared) to harmonize with the bright CSS background & pure black text
    func styleBrightPlaceholderView(_ placeholderView: PlaceholderView) {
        placeholderView.overrideUserInterfaceStyle = .light
        placeholderView.backgroundColor = .clear
        
        // Embed the bright Gradient background directly underneath the PlaceholderView
        let bgTag = 991122
        if placeholderView.viewWithTag(bgTag) == nil {
            let gradientBg = ErrorLogGradientBackgroundView(frame: UIScreen.main.bounds)
            gradientBg.tag = bgTag
            gradientBg.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            placeholderView.insertSubview(gradientBg, at: 0)
        }
        
        // Apply crisp primary blue and pure black text on the bright background
        placeholderView.textLabel.text = "✓ System Running Smoothly"
        placeholderView.textLabel.textColor = ErrorLogCSSTheme.blue
        if let roundedDesc = UIFont.systemFont(ofSize: 19, weight: .heavy).fontDescriptor.withDesign(.rounded) {
            placeholderView.textLabel.font = UIFont(descriptor: roundedDesc, size: 19)
        } else {
            placeholderView.textLabel.font = UIFont.systemFont(ofSize: 19, weight: .heavy)
        }
        
        placeholderView.detailTextLabel.text = "The error log is currently empty.\nAny issues encountered while installing IPAs or refreshing apps will be recorded here."
        placeholderView.detailTextLabel.textColor = ErrorLogCSSTheme.pureBlack
        placeholderView.detailTextLabel.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        
        // Wrap the empty state message in a standard white CSS Card for clarity and polish
        if let stackView = placeholderView.textLabel.superview {
            let cardTag = 991133
            if placeholderView.viewWithTag(cardTag) == nil {
                let cardBg = UIView()
                cardBg.tag = cardTag
                cardBg.translatesAutoresizingMaskIntoConstraints = false
                cardBg.backgroundColor = ErrorLogCSSTheme.white
                cardBg.layer.cornerRadius = ErrorLogCSSTheme.cornerRadius
                if #available(iOS 13.0, *) {
                    cardBg.layer.cornerCurve = .continuous
                }
                cardBg.layer.borderWidth = 1.1
                cardBg.layer.borderColor = ErrorLogCSSTheme.border.cgColor
                cardBg.layer.shadowColor = ErrorLogCSSTheme.blue.cgColor
                cardBg.layer.shadowOffset = CGSize(width: 0, height: 6)
                cardBg.layer.shadowRadius = 14
                cardBg.layer.shadowOpacity = 0.09
                cardBg.isUserInteractionEnabled = false
                
                placeholderView.insertSubview(cardBg, belowSubview: stackView)
                NSLayoutConstraint.activate([
                    cardBg.leadingAnchor.constraint(equalTo: stackView.leadingAnchor, constant: -20),
                    cardBg.trailingAnchor.constraint(equalTo: stackView.trailingAnchor, constant: 20),
                    cardBg.topAnchor.constraint(equalTo: stackView.topAnchor, constant: -24),
                    cardBg.bottomAnchor.constraint(equalTo: stackView.bottomAnchor, constant: 24)
                ])
            }
        }
    }

    func setupCSSHeroBanner() {
        let headerContainer = UIView(frame: CGRect(x: 0, y: 0, width: self.tableView.bounds.width, height: 118))
        headerContainer.backgroundColor = .clear
        
        let heroCard = UIView()
        heroCard.translatesAutoresizingMaskIntoConstraints = false
        heroCard.layer.cornerRadius = ErrorLogCSSTheme.cornerRadius
        if #available(iOS 13.0, *) {
            heroCard.layer.cornerCurve = .continuous
        }
        heroCard.layer.masksToBounds = false
        heroCard.layer.shadowColor = ErrorLogCSSTheme.blue.cgColor
        heroCard.layer.shadowOffset = CGSize(width: 0, height: 7)
        heroCard.layer.shadowRadius = 14
        heroCard.layer.shadowOpacity = 0.26

        let clipView = UIView()
        clipView.translatesAutoresizingMaskIntoConstraints = false
        clipView.layer.cornerRadius = ErrorLogCSSTheme.cornerRadius
        if #available(iOS 13.0, *) {
            clipView.layer.cornerCurve = .continuous
        }
        clipView.clipsToBounds = true
        clipView.layer.borderWidth = 1.2
        clipView.layer.borderColor = UIColor.white.withAlphaComponent(0.32).cgColor
        self.heroClipView = clipView
        
        let gradient = CAGradientLayer()
        gradient.colors = [ErrorLogCSSTheme.heroStart, ErrorLogCSSTheme.heroEnd]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        clipView.layer.insertSublayer(gradient, at: 0)
        self.heroGradientLayer = gradient

        // Synchronized decorative frosted circle in top-right corner
        let decorCircle = UIView()
        decorCircle.translatesAutoresizingMaskIntoConstraints = false
        decorCircle.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        decorCircle.layer.cornerRadius = 60
        decorCircle.isUserInteractionEnabled = false
        clipView.addSubview(decorCircle)

        // Title Row + Frosted Icon Badge
        let titleStack = UIStackView()
        titleStack.translatesAutoresizingMaskIntoConstraints = false
        titleStack.axis = .horizontal
        titleStack.spacing = 8
        titleStack.alignment = .center

        let iconBadge = UIView()
        iconBadge.translatesAutoresizingMaskIntoConstraints = false
        iconBadge.backgroundColor = UIColor.white.withAlphaComponent(0.22)
        iconBadge.layer.cornerRadius = 15

        let iconView = UIImageView()
        iconView.translatesAutoresizingMaskIntoConstraints = false
        let iconSymConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        iconView.image = UIImage(systemName: "exclamationmark.shield.fill", withConfiguration: iconSymConfig)
        iconView.tintColor = .white
        iconBadge.addSubview(iconView)
        
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "System Error Log"
        if let roundedDesc = UIFont.systemFont(ofSize: 22, weight: .heavy).fontDescriptor.withDesign(.rounded) {
            titleLabel.font = UIFont(descriptor: roundedDesc, size: 22)
        } else {
            titleLabel.font = UIFont.systemFont(ofSize: 22, weight: .heavy)
        }
        titleLabel.textColor = ErrorLogCSSTheme.white
        titleLabel.textAlignment = .center
        titleLabel.layer.shadowColor = UIColor.black.cgColor
        titleLabel.layer.shadowOffset = CGSize(width: 0, height: 2)
        titleLabel.layer.shadowRadius = 4
        titleLabel.layer.shadowOpacity = 0.28

        titleStack.addArrangedSubview(iconBadge)
        titleStack.addArrangedSubview(titleLabel)
        
        let subLabel = UILabel()
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.text = "Monitor and diagnose detailed issues encountered during IPA installation or app refresh"
        subLabel.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        subLabel.textColor = ErrorLogCSSTheme.white.withAlphaComponent(0.96)
        subLabel.textAlignment = .center
        subLabel.numberOfLines = 2
        
        clipView.addSubview(titleStack)
        clipView.addSubview(subLabel)
        heroCard.addSubview(clipView)
        headerContainer.addSubview(heroCard)
        
        NSLayoutConstraint.activate([
            heroCard.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor, constant: ErrorLogCSSTheme.cardHorizontalInset),
            heroCard.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor, constant: -ErrorLogCSSTheme.cardHorizontalInset),
            heroCard.topAnchor.constraint(equalTo: headerContainer.topAnchor, constant: 12),
            heroCard.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor, constant: -6),

            clipView.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor),
            clipView.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor),
            clipView.topAnchor.constraint(equalTo: heroCard.topAnchor),
            clipView.bottomAnchor.constraint(equalTo: heroCard.bottomAnchor),

            decorCircle.widthAnchor.constraint(equalToConstant: 120),
            decorCircle.heightAnchor.constraint(equalToConstant: 120),
            decorCircle.trailingAnchor.constraint(equalTo: clipView.trailingAnchor, constant: 35),
            decorCircle.topAnchor.constraint(equalTo: clipView.topAnchor, constant: -45),

            iconBadge.widthAnchor.constraint(equalToConstant: 30),
            iconBadge.heightAnchor.constraint(equalToConstant: 30),
            iconView.centerXAnchor.constraint(equalTo: iconBadge.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBadge.centerYAnchor),
            
            titleStack.centerXAnchor.constraint(equalTo: clipView.centerXAnchor),
            titleStack.topAnchor.constraint(equalTo: clipView.topAnchor, constant: 18),
            
            subLabel.topAnchor.constraint(equalTo: titleStack.bottomAnchor, constant: 6),
            subLabel.leadingAnchor.constraint(equalTo: clipView.leadingAnchor, constant: 14),
            subLabel.trailingAnchor.constraint(equalTo: clipView.trailingAnchor, constant: -14)
        ])
        
        heroCard.alpha = 0
        heroCard.transform = CGAffineTransform(translationX: 0, y: -10)
        UIView.animate(withDuration: 0.5, delay: 0.05, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.5, options: .curveEaseOut) {
            heroCard.alpha = 1
            heroCard.transform = .identity
        }
        
        self.tableView.tableHeaderView = headerContainer
    }

    // MARK: - 🗑️ TOP-RIGHT FLOATING CLEAR ALL ICON BUTTON (SYMMETRIC WITH LEFT BACK BUTTON)
    func setupFloatingClearAllButton() {
        guard let nav = self.navigationController else { return }
        if self.floatingClearAllButton == nil {
            let btn = UIButton(type: .system)
            btn.translatesAutoresizingMaskIntoConstraints = false
            
            let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
            btn.setImage(UIImage(systemName: "trash.fill", withConfiguration: config), for: .normal)
            btn.tintColor = ErrorLogCSSTheme.danger
            btn.backgroundColor = ErrorLogCSSTheme.white.withAlphaComponent(0.95)
            
            // Compact 34x34 circular button fixed at top-right, completely symmetric with the Back button
            btn.layer.cornerRadius = 17
            btn.layer.borderWidth = 1.0
            btn.layer.borderColor = ErrorLogCSSTheme.border.cgColor
            btn.layer.shadowColor = UIColor.black.cgColor
            btn.layer.shadowOffset = CGSize(width: 0, height: 2)
            btn.layer.shadowRadius = 6
            btn.layer.shadowOpacity = 0.14
            
            btn.addTarget(self, action: #selector(handleFloatingClearAllTapped(_:)), for: .touchUpInside)
            nav.view.addSubview(btn)
            
            NSLayoutConstraint.activate([
                btn.trailingAnchor.constraint(equalTo: nav.view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
                btn.topAnchor.constraint(equalTo: nav.view.safeAreaLayoutGuide.topAnchor, constant: 6),
                btn.widthAnchor.constraint(equalToConstant: 34),
                btn.heightAnchor.constraint(equalToConstant: 34)
            ])
            
            self.floatingClearAllButton = btn
        }
        
        if let btn = self.floatingClearAllButton {
            nav.view.bringSubviewToFront(btn)
        }
    }

    func updateFloatingClearAllButtonState() {
        guard let btn = self.floatingClearAllButton else { return }
        let hasErrors = (self.dataSource.fetchedResultsController.fetchedObjects?.isEmpty == false)
        btn.isEnabled = hasErrors
        btn.tintColor = hasErrors ? ErrorLogCSSTheme.danger : UIColor.systemGray3
        btn.alpha = 1.0
    }

    @objc func handleFloatingClearAllTapped(_ sender: UIButton) {
        UIView.animate(withDuration: 0.12, animations: {
            sender.transform = CGAffineTransform(scaleX: 0.88, y: 0.88)
        }) { _ in
            UIView.animate(withDuration: 0.25) {
                sender.transform = .identity
            }
        }
        
        let alertController = UIAlertController(
            title: "Clear All Error Logs?",
            message: "This action will permanently delete all IPA installation and app refresh error history.",
            preferredStyle: .actionSheet
        )
        alertController.popoverPresentationController?.sourceView = sender
        alertController.popoverPresentationController?.sourceRect = sender.bounds
        alertController.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
        alertController.addAction(UIAlertAction(title: "Clear All Logs", style: .destructive) { [weak self] _ in
            Task {
                await self?.clearLoggedErrors()
                await MainActor.run {
                    self?.enforceBrightGradientBackground()
                    self?.updateFloatingClearAllButtonState()
                }
            }
        })
        self.present(alertController, animated: true)
    }

    // MARK: - 🌐 SMART ERROR TITLE & DESCRIPTION FORMATTER FOR IPA INSTALL & REFRESH ERRORS
    func resolveLocalizedFailureTitle(for loggedError: LoggedError) -> String {
        // Prioritize custom failure titles stored by PipelineExecutor in userInfo
        if let customFailure = (loggedError.userInfo[NSLocalizedFailureErrorKey] as? String) ??
                               (loggedError.userInfo[NSLocalizedFailureReasonErrorKey] as? String),
           !customFailure.isEmpty {
            return self.formatErrorFailureTitle(customFailure)
        }
        return self.formatErrorFailureTitle(loggedError.localizedFailure)
    }

    func formatErrorFailureTitle(_ text: String?) -> String {
        guard let text = text, !text.isEmpty else {
            return "Operation Failed"
        }
        
        var formatted = text
        let exactDictionary: [String: String] = [
            "Operation Failed": "Operation Failed",
            "Failed to Refresh App": "Failed to Refresh App",
            "Failed to Refresh Apps": "Failed to Refresh Apps",
            "Failed to Install App": "Failed to Install App (IPA)",
            "Failed to Sideload App": "Failed to Sideload App",
            "Failed to Update App": "Failed to Update App",
            "Failed to Activate App": "Failed to Activate App",
            "Failed to Deactivate App": "Failed to Deactivate App",
            "Failed to Backup App": "Failed to Backup App",
            "Failed to Restore App": "Failed to Restore App",
            "Failed to Enable JIT": "Failed to Enable JIT",
            "Failed to Remove App": "Failed to Remove App",
            "Failed to Sign App": "Failed to Sign App",
            "Failed to Verify App": "Failed to Verify IPA Package",
            "Failed to Fetch Source": "Failed to Fetch Source",
            "Failed to Log In": "Account Sign-In Failed",
            "Failed to Sign In": "Apple ID Sign-In Failed"
        ]
        
        if let exact = exactDictionary[formatted] {
            return exact
        }
        
        // Handle "<Action> <AppName> Failed" pattern from LoggedError.localizedFailure
        if formatted.hasSuffix(" Failed") {
            let withoutSuffix = String(formatted.dropLast(" Failed".count))
            let actionPrefixes: [(String, String)] = [
                ("Install ", "Failed to Install "),
                ("Resign ", "Failed to Resign "),
                ("Update ", "Failed to Update "),
                ("Refresh ", "Failed to Refresh "),
                ("Activate ", "Failed to Activate "),
                ("Deactivate ", "Failed to Deactivate "),
                ("Backup ", "Failed to Backup "),
                ("Restore ", "Failed to Restore "),
                ("Remove ", "Failed to Remove "),
                ("Enable JIT for ", "Failed to Enable JIT for ")
            ]
            for (rawPrefix, cleanPrefix) in actionPrefixes {
                if withoutSuffix.hasPrefix(rawPrefix) {
                    let appName = withoutSuffix.dropFirst(rawPrefix.count)
                    return cleanPrefix + appName
                }
            }
        }
        
        let prefixReplacements: [(String, String)] = [
            ("Could not install ", "Failed to Install "),
            ("Could not refresh ", "Failed to Refresh ")
        ]
        
        for (oldPrefix, newPrefix) in prefixReplacements {
            if formatted.hasPrefix(oldPrefix) {
                formatted = newPrefix + formatted.dropFirst(oldPrefix.count)
                break
            }
        }
        
        return formatted
    }

    func formatErrorDescriptionText(_ text: String) -> String {
        var result = text
        let phraseReplacements: [(String, String)] = [
            ("Unable to connect to device.", "Unable to connect to device. Please check your VPN connection or Pairing file."),
            ("Invalid pairing file", "Invalid or expired pairing file"),
            ("No pairing file found", "No pairing file found"),
            ("Maximum number of App IDs reached", "Maximum limit of 10 App IDs reached for a free Apple Developer account"),
            ("You cannot activate more than 3 apps", "Free accounts cannot have more than 3 active apps simultaneously"),
            ("The app is invalid.", "The application package (.ipa) is invalid or corrupted."),
            ("Failed to verify code signature", "Code signature verification failed"),
            ("Certificate has been revoked", "Development certificate has been revoked"),
            ("Anisette error", "Anisette authentication server error"),
            ("Failed to fetch Anisette data", "Failed to fetch Anisette authentication data")
        ]
        
        for (source, enhanced) in phraseReplacements {
            result = result.replacingOccurrences(of: source, with: enhanced)
        }
        return result
    }

    // MARK: - 🃏 APPLY CSS CARD STYLING TO EACH ERROR CELL (MATCHING BANNER WIDTH + PURE BLACK TEXT)
    func styleInnerCardOfErrorCell(_ cell: ErrorLogTableViewCell, at indexPath: IndexPath, totalRows: Int) {
        cell.backgroundColor = .clear
        cell.contentView.backgroundColor = .clear
        cell.contentView.clipsToBounds = false
        cell.clipsToBounds = false
        
        // 1. Set generous inner margins inside Cell so text never crowds the card borders
        cell.preservesSuperviewLayoutMargins = false
        cell.contentView.preservesSuperviewLayoutMargins = false
        let innerPadding = ErrorLogCSSTheme.cardInnerPadding
        cell.contentView.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: 14,
            leading: innerPadding,
            bottom: 14,
            trailing: innerPadding
        )
        
        // 2. Create white Card container matching the exact width of the "System Error Log" Hero Banner
        let cardTag = 8899
        let cardView: UIView
        if let existing = cell.contentView.viewWithTag(cardTag) {
            cardView = existing
        } else {
            let newCard = UIView()
            newCard.tag = cardTag
            newCard.translatesAutoresizingMaskIntoConstraints = false
            newCard.isUserInteractionEnabled = false
            cell.contentView.insertSubview(newCard, at: 0)
            cardView = newCard
        }
        
        // Anchor error card width directly to tableView.frameLayoutGuide (16pt horizontal inset)
        let widthConstraintID = "ErrorCardExactBannerWidth"
        if !self.tableView.constraints.contains(where: { $0.identifier == widthConstraintID && ($0.firstItem === cardView || $0.secondItem === cardView) }) {
            let lead = cardView.leadingAnchor.constraint(equalTo: self.tableView.frameLayoutGuide.leadingAnchor, constant: ErrorLogCSSTheme.cardHorizontalInset)
            lead.identifier = widthConstraintID
            lead.priority = .required
            
            let trail = cardView.trailingAnchor.constraint(equalTo: self.tableView.frameLayoutGuide.trailingAnchor, constant: -ErrorLogCSSTheme.cardHorizontalInset)
            trail.identifier = widthConstraintID
            trail.priority = .required
            
            let fallbackLead = cardView.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor)
            fallbackLead.priority = UILayoutPriority(750)
            
            let fallbackTrail = cardView.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor)
            fallbackTrail.priority = UILayoutPriority(750)
            
            let top = cardView.topAnchor.constraint(equalTo: cell.contentView.topAnchor)
            let bottom = cardView.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor)
            
            NSLayoutConstraint.activate([lead, trail, fallbackLead, fallbackTrail, top, bottom])
        }
        
        cardView.backgroundColor = ErrorLogCSSTheme.white
        if #available(iOS 13.0, *) {
            cardView.layer.cornerCurve = .continuous
        }
        
        var corners: CACornerMask = []
        if totalRows == 1 {
            corners = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        } else if indexPath.row == 0 {
            corners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        } else if indexPath.row == totalRows - 1 {
            corners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        }
        
        cardView.layer.cornerRadius = corners.isEmpty ? 0 : ErrorLogCSSTheme.cornerRadius
        cardView.layer.maskedCorners = corners
        cardView.layer.borderWidth = totalRows == 1 ? 1.1 : 0.6
        cardView.layer.borderColor = ErrorLogCSSTheme.border.cgColor
        
        cell.layer.masksToBounds = false
        cell.layer.shadowColor = ErrorLogCSSTheme.blue.cgColor
        cell.layer.shadowOffset = CGSize(width: 0, height: 6)
        cell.layer.shadowRadius = 14
        cell.layer.shadowOpacity = 0.08
        
        // 3. Subtle separator line between errors within the same date section (aligned to cardView)
        let sepTag = 8888
        cell.contentView.viewWithTag(sepTag)?.removeFromSuperview()
        if indexPath.row < totalRows - 1 {
            let sep = UIView()
            sep.tag = sepTag
            sep.backgroundColor = ErrorLogCSSTheme.border
            sep.translatesAutoresizingMaskIntoConstraints = false
            cell.contentView.addSubview(sep)
            NSLayoutConstraint.activate([
                sep.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: innerPadding),
                sep.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -innerPadding),
                sep.bottomAnchor.constraint(equalTo: cardView.bottomAnchor),
                sep.heightAnchor.constraint(equalToConstant: 1.0)
            ])
        }
        
        // 4. Typography & spacing refinements inside Cell (Pure black text #000000)
        cell.errorFailureLabel.textColor = ErrorLogCSSTheme.pureBlack
        cell.errorFailureLabel.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        
        cell.dateLabel.textColor = ErrorLogCSSTheme.blue
        cell.dateLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .bold)
        
        // Badge styling for Error Code
        cell.errorCodeLabel.textColor = ErrorLogCSSTheme.purple
        cell.errorCodeLabel.font = UIFont.monospacedSystemFont(ofSize: 11.5, weight: .bold)
        cell.errorCodeLabel.backgroundColor = ErrorLogCSSTheme.purple.withAlphaComponent(0.12)
        cell.errorCodeLabel.layer.cornerRadius = 7
        cell.errorCodeLabel.layer.masksToBounds = true
        
        // Proper alignment for error description text so it lines up with the title in crisp pure black
        cell.errorDescriptionTextView.textContainer.lineFragmentPadding = 0
        cell.errorDescriptionTextView.textContainerInset = UIEdgeInsets(top: 4, left: 2, bottom: 4, right: 2)
        cell.errorDescriptionTextView.textColor = ErrorLogCSSTheme.pureBlack
        cell.errorDescriptionTextView.font = UIFont.systemFont(ofSize: 13.8, weight: .medium)
        cell.errorDescriptionTextView.moreButton.setTitle("Show More", for: .normal)
        cell.errorDescriptionTextView.moreButton.setTitleColor(ErrorLogCSSTheme.blue, for: .normal)
        cell.errorDescriptionTextView.moreButton.tintColor = ErrorLogCSSTheme.blue
        
        // Standard iOS continuous corner radius for affected App Icon
        cell.appIconImageView.layer.cornerRadius = 13
        if #available(iOS 13.0, *) {
            cell.appIconImageView.layer.cornerCurve = .continuous
        }
        cell.appIconImageView.layer.masksToBounds = true
        cell.appIconImageView.layer.borderColor = ErrorLogCSSTheme.border.cgColor
        cell.appIconImageView.layer.borderWidth = 1.0
        cell.appIconImageView.backgroundColor = ErrorLogCSSTheme.light
    }
}

private extension ErrorLogViewController
{
    func makeDataSource() -> FetchedResultsTableViewPrefetchingDataSource<LoggedError, UIImage>
    {
        let fetchRequest = LoggedError.fetchRequest() as NSFetchRequest<LoggedError>
        fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \LoggedError.date, ascending: false)]
        fetchRequest.returnsObjectsAsFaults = false

        let fetchedResultsController = NSFetchedResultsController(
            fetchRequest: fetchRequest,
            managedObjectContext: DatabaseManager.shared.viewContext,
            sectionNameKeyPath: #keyPath(LoggedError.localizedDateString),
            cacheName: nil
        )
        
        let dataSource = FetchedResultsTableViewPrefetchingDataSource<LoggedError, UIImage>(fetchedResultsController: fetchedResultsController)
        dataSource.proxy = self
        dataSource.rowAnimation = .fade
        dataSource.cellConfigurationHandler = { [weak self] (cell, loggedError, indexPath) in
            guard let self else { return }
            
            let cell = cell as! ErrorLogTableViewCell
            cell.dateLabel.text = self.timeFormatter.string(from: loggedError.date)
            cell.errorFailureLabel.text = self.resolveLocalizedFailureTitle(for: loggedError)
            cell.errorCodeLabel.text = "  \(loggedError.error.localizedErrorCode)  "
            
            let nsError = loggedError.error as NSError
            let rawDescription = [nsError.localizedDescription, nsError.localizedRecoverySuggestion].compactMap { $0 }.joined(separator: "\n\n")
            let errorDescription = self.formatErrorDescriptionText(rawDescription)
            
            cell.errorDescriptionTextView.text = errorDescription
            cell.errorDescriptionTextView.maximumNumberOfLines = 5
            cell.errorDescriptionTextView.isCollapsed = !self.expandedErrorIDs.contains(loggedError.objectID)
            cell.errorDescriptionTextView.moreButton.addTarget(self, action: #selector(ErrorLogViewController.toggleCollapsingCell(_:)), for: .primaryActionTriggered)
            
            cell.appIconImageView.image = UIImage(systemName: "exclamationmark.triangle.fill")?.withTintColor(ErrorLogCSSTheme.purple.withAlphaComponent(0.75), renderingMode: .alwaysOriginal)
            cell.appIconImageView.contentMode = .scaleAspectFit
            cell.appIconImageView.isIndicatingActivity = true
            
            cell.menuButton.isHidden = true
            if #available(tvOS 17.0, *) {
                cell.menuButton.menu = nil
            }
            cell.selectionStyle = .none

            cell.accessibilityLabel = [cell.errorFailureLabel.text, cell.dateLabel.text, cell.errorCodeLabel.text, cell.errorDescriptionTextView.text].compactMap { $0 }.joined(separator: ". ")
            cell.errorDescriptionTextView.accessibilityLabel = cell.errorDescriptionTextView.text
            
            self.updateFloatingClearAllButtonState()
        }
        dataSource.prefetchHandler = { (loggedError, indexPath) in
            let (installedApp, iconURL) = await loggedError.managedObjectContext?.perform {
                (loggedError.installedApp, loggedError.storeApp?.iconURL)
            } ?? (nil, nil)
            
            if let installedApp {
                return try await installedApp.loadIcon()
            } else if let iconURL {
                return try await ImagePipeline.shared.image(for: iconURL)
            } else {
                return nil
            }
        }
        dataSource.prefetchCompletionHandler = { (cell, image, indexPath, error) in
            let cell = cell as! ErrorLogTableViewCell
            if let image = image {
                cell.appIconImageView.contentMode = .scaleAspectFill
                cell.appIconImageView.image = image
            } else {
                cell.appIconImageView.contentMode = .center
                let config = UIImage.SymbolConfiguration(pointSize: 20, weight: .bold)
                cell.appIconImageView.image = UIImage(systemName: "app.badge.checkmark", withConfiguration: config)?.withTintColor(ErrorLogCSSTheme.blue, renderingMode: .alwaysOriginal)
            }
            cell.appIconImageView.isIndicatingActivity = false
        }
        
        let placeholderView = PlaceholderView()
        self.styleBrightPlaceholderView(placeholderView)
        dataSource.placeholderView = placeholderView
        
        return dataSource
    }
}

private extension ErrorLogViewController
{
    @IBAction func toggleCollapsingCell(_ sender: UIButton)
    {
        let point = self.tableView.convert(sender.center, from: sender.superview)
        guard let indexPath = self.tableView.indexPathForRow(at: point), let cell = self.tableView.cellForRow(at: indexPath) as? ErrorLogTableViewCell else { return }

        let loggedError = self.dataSource.item(at: indexPath)
        
        if cell.errorDescriptionTextView.isCollapsed
        {
            self.expandedErrorIDs.remove(loggedError.objectID)
        }
        else
        {
            self.expandedErrorIDs.insert(loggedError.objectID)
        }
        
        self.tableView.performBatchUpdates {
            cell.layoutIfNeeded()
        }
    }

    enum LogView: String {
        case consoleLog = "console-log"

        func getLogPath() -> URL {
            let appDelegate = UIApplication.shared.delegate as! AppDelegate
            return appDelegate.consoleLog.logFileURL
        }
    }

    // Keep @IBAction to ensure safe Storyboard connection compatibility if present
    @IBAction func showConsoleLogs(_ sender: UIBarButtonItem) {
        let consoleLogView = ConsoleLogView(logURL: (UIApplication.shared.delegate as! AppDelegate).consoleLog.logFileURL)
        let consoleLogController = UIHostingController(rootView: consoleLogView)
        
        #if !os(tvOS)
        consoleLogController.modalPresentationStyle = .pageSheet
        if let sheet = consoleLogController.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
            sheet.selectedDetentIdentifier = .large
        }
        #endif
        
        present(consoleLogController, animated: true, completion: nil)
    }
        
    @IBAction func clearLoggedErrors(_ sender: UIBarButtonItem)
    {
        let alertController = UIAlertController(
            title: "Are you sure you want to clear all error logs?",
            message: nil,
            preferredStyle: .actionSheet
        )
        alertController.popoverPresentationController?.barButtonItem = sender
        alertController.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
        alertController.addAction(UIAlertAction(title: "Clear All Logs", style: .destructive) { _ in
            Task {
                await self.clearLoggedErrors()
                await MainActor.run {
                    self.enforceBrightGradientBackground()
                    self.updateFloatingClearAllButtonState()
                }
            }
        })
        self.present(alertController, animated: true)
    }

    func clearLoggedErrors() async
    {
        do
        {
            try await DatabaseManager.shared.purgeLoggedErrors()
        }
        catch
        {
            let alertController = UIAlertController(
                title: "Failed to Clear Error Log",
                message: error.localizedDescription,
                preferredStyle: .alert
            )
            alertController.addAction(.ok)
            self.present(alertController, animated: true)
        }
    }

    func copyErrorMessage(for loggedError: LoggedError)
    {
        #if !os(tvOS)
        let nsError = loggedError.error as NSError
        let rawMessage = [nsError.localizedDescription, nsError.localizedRecoverySuggestion].compactMap { $0 }.joined(separator: "\n\n")
        
        UIPasteboard.general.string = self.formatErrorDescriptionText(rawMessage)
        #endif
    }

    func copyErrorCode(for loggedError: LoggedError)
    {
        #if !os(tvOS)
        let errorCode = loggedError.error.localizedErrorCode
        UIPasteboard.general.string = errorCode
        #endif
    }

    func searchFAQ(for loggedError: LoggedError)
    {
        let staticURL = AppConstants.URLs.errorCodesDocumentation
        self.openWebURL(staticURL, preferredTintColor: ErrorLogCSSTheme.blue)
    }

    func viewMoreDetails(for loggedError: LoggedError) {
        self.performSegue(withIdentifier: "showErrorDetails", sender: loggedError)
    }
}

extension ErrorLogViewController
{
    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        guard let errorCell = cell as? ErrorLogTableViewCell else { return }
        let totalRows = tableView.numberOfRows(inSection: indexPath.section)
        self.styleInnerCardOfErrorCell(errorCell, at: indexPath, totalRows: totalRows)
    }

    override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 44.0
    }

    override func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let headerTitle = self.tableView(tableView, titleForHeaderInSection: section) ?? ""
        
        let container = UIView()
        container.backgroundColor = .clear

        let iconBox = UIView()
        iconBox.translatesAutoresizingMaskIntoConstraints = false
        iconBox.backgroundColor = ErrorLogCSSTheme.blue.withAlphaComponent(0.14)
        iconBox.layer.cornerRadius = 6.5
        if #available(iOS 13.0, *) {
            iconBox.layer.cornerCurve = .continuous
        }

        let iconView = UIImageView()
        iconView.translatesAutoresizingMaskIntoConstraints = false
        let iconConfig = UIImage.SymbolConfiguration(pointSize: 11.5, weight: .heavy)
        iconView.image = UIImage(systemName: "calendar.badge.exclamationmark", withConfiguration: iconConfig)
            ?? UIImage(systemName: "calendar", withConfiguration: iconConfig)
        iconView.tintColor = ErrorLogCSSTheme.blue
        iconBox.addSubview(iconView)
        
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = headerTitle.uppercased()
        if let roundedDesc = UIFont.systemFont(ofSize: 14, weight: .heavy).fontDescriptor.withDesign(.rounded) {
            titleLabel.font = UIFont(descriptor: roundedDesc, size: 14)
        } else {
            titleLabel.font = UIFont.systemFont(ofSize: 14, weight: .heavy)
        }
        titleLabel.textColor = ErrorLogCSSTheme.blue
        
        let underline = ErrorLogAccentUnderlineView()
        underline.translatesAutoresizingMaskIntoConstraints = false
        
        container.addSubview(iconBox)
        container.addSubview(titleLabel)
        container.addSubview(underline)
        
        NSLayoutConstraint.activate([
            iconBox.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: ErrorLogCSSTheme.cardHorizontalInset + 4),
            iconBox.centerYAnchor.constraint(equalTo: container.centerYAnchor, constant: 1),
            iconBox.widthAnchor.constraint(equalToConstant: 22),
            iconBox.heightAnchor.constraint(equalToConstant: 22),

            iconView.centerXAnchor.constraint(equalTo: iconBox.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: iconBox.trailingAnchor, constant: 7),
            titleLabel.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor),
            
            underline.leadingAnchor.constraint(equalTo: iconBox.leadingAnchor),
            underline.topAnchor.constraint(equalTo: iconBox.bottomAnchor, constant: 4),
            underline.widthAnchor.constraint(equalToConstant: 38),
            underline.heightAnchor.constraint(equalToConstant: 3.5)
        ])
        
        return container
    }

    @available(tvOS 17.0, *)
    override func tableView(_ tableView: UITableView, contextMenuConfigurationForRowAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration?
    {
        let loggedError = self.dataSource.item(at: indexPath)
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { [weak self] _ in
            return UIMenu(title: "Error Options", children: [
                UIAction(title: "Copy Error Message", image: UIImage(systemName: "doc.on.doc")) { [weak self] _ in
                    self?.copyErrorMessage(for: loggedError)
                },
                UIAction(title: "Copy Error Code", image: UIImage(systemName: "number.square")) { [weak self] _ in
                    self?.copyErrorCode(for: loggedError)
                },
                UIAction(title: "Look Up Error FAQ", image: UIImage(systemName: "magnifyingglass")) { [weak self] _ in
                    self?.searchFAQ(for: loggedError)
                },
                UIAction(title: "View Technical Details", image: UIImage(systemName: "ellipsis.circle")) { [weak self] _ in
                    self?.viewMoreDetails(for: loggedError)
                },
            ])
        }
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath)
    {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let cell = tableView.cellForRow(at: indexPath) as? ErrorLogTableViewCell else { return }
        
        UIView.animate(withDuration: 0.12, animations: {
            cell.transform = CGAffineTransform(scaleX: 0.98, y: 0.98)
        }) { _ in
            UIView.animate(withDuration: 0.25) {
                cell.transform = .identity
            }
        }
        
        if !cell.errorDescriptionTextView.moreButton.isHidden
        {
            self.toggleCollapsingCell(cell.errorDescriptionTextView.moreButton)
        }
        else
        {
            let loggedError = self.dataSource.item(at: indexPath)
            self.viewMoreDetails(for: loggedError)
        }
    }

    #if !os(tvOS)
    override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration?
    {
        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completion in
            guard let self = self else {
                completion(false)
                return
            }
            let loggedError = self.dataSource.item(at: indexPath)
            DatabaseManager.shared.persistentContainer.performBackgroundTask { context in
                do
                {
                    let loggedError = context.object(with: loggedError.objectID) as! LoggedError
                    context.delete(loggedError)
                    
                    try context.save()
                    DispatchQueue.main.async {
                        self.enforceBrightGradientBackground()
                        self.updateFloatingClearAllButtonState()
                        completion(true)
                    }
                }
                catch
                {
                    debugLog("[SideStore] Failed to delete LoggedError \(loggedError.objectID): \(error)")
                    DispatchQueue.main.async {
                        completion(false)
                    }
                }
            }
        }
        deleteAction.backgroundColor = ErrorLogCSSTheme.danger
        
        let configuration = UISwipeActionsConfiguration(actions: [deleteAction])
        configuration.performsFirstActionWithFullSwipe = false
        return configuration
    }
    #endif

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String?
    {
        let indexPath = IndexPath(row: 0, section: section)
        let loggedError = self.dataSource.item(at: indexPath)
        
        if Calendar.current.isDateInToday(loggedError.date)
        {
            return "Today"
        }
        else if Calendar.current.isDateInYesterday(loggedError.date)
        {
            return "Yesterday"
        }
        else
        {
            return loggedError.localizedDateString
        }
    }
}

extension ErrorLogViewController
{
    override func scrollViewWillBeginDragging(_ scrollView: UIScrollView)
    {
        self.isScrolling = true
    }

    override func scrollViewDidEndDecelerating(_ scrollView: UIScrollView)
    {
        self.isScrolling = false
    }

    override func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool)
    {
        guard !decelerate else { return }
        self.isScrolling = false
    }

    private func updateButtonInteractivity()
    {
        if #available(tvOS 17.0, *) {
            for case let cell as ErrorLogTableViewCell in self.tableView.visibleCells
            {
                if self.isScrolling
                {
                    cell.menuButton.showsMenuAsPrimaryAction = false
                }
                else
                {
                    cell.menuButton.showsMenuAsPrimaryAction = true
                }
            }
        }
    }
}
