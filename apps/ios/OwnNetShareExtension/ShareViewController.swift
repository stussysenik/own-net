import UIKit
import UniformTypeIdentifiers

// MARK: - OwnNet Share Extension
// Adapted from mymind-clone-web ShareViewController.swift (282 lines).
// Updated bundle IDs to com.ownnet.app, App Group to group.com.ownnet.app.
// Includes offline queue — failed saves are serialized to shared container
// and retried on next app launch.

class ShareViewController: UIViewController {

    // MARK: - Configuration
    // Must match KeychainService.swift exactly for cross-target auth sharing

    private let appGroupID = "group.com.ownnet.app"
    private let keychainService = "com.ownnet.app.auth"
    private let keychainAccount = "supabase_token"

    // UI Elements
    private var statusLabel: UILabel!
    private var activityIndicator: UIActivityIndicatorView!

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        processSharedContent()
    }

    // MARK: - API Configuration

    private var apiEndpoint: String {
        if let plist = Bundle.main.infoDictionary {
            #if DEBUG
            if let devEndpoint = plist["ApiEndpointDev"] as? String, !devEndpoint.isEmpty {
                return devEndpoint
            }
            #endif
            if let prodEndpoint = plist["ApiEndpoint"] as? String, !prodEndpoint.isEmpty {
                return prodEndpoint
            }
        }
        return "https://mymind.app/api/save"
    }

    // MARK: - UI

    private func setupUI() {
        view.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.95)

        statusLabel = UILabel()
        statusLabel.text = "Saving to OwnNet..."
        statusLabel.textAlignment = .center
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)

        activityIndicator = UIActivityIndicatorView(style: .large)
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.startAnimating()
        view.addSubview(activityIndicator)

        NSLayoutConstraint.activate([
            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -20),
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.topAnchor.constraint(equalTo: activityIndicator.bottomAnchor, constant: 16)
        ])
    }

    // MARK: - Content Processing

    private func processSharedContent() {
        guard let extensionItem = extensionContext?.inputItems.first as? NSExtensionItem,
              let attachments = extensionItem.attachments else {
            showError("No content to share")
            return
        }

        for attachment in attachments {
            if attachment.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                attachment.loadItem(forTypeIdentifier: UTType.url.identifier) { [weak self] item, error in
                    // Extract URL string on the callback thread to avoid sending `item` across isolation boundaries
                    let urlString: String? = {
                        if let url = item as? URL {
                            return url.absoluteString
                        } else if let urlData = item as? Data,
                                  let url = URL(dataRepresentation: urlData, relativeTo: nil) {
                            return url.absoluteString
                        }
                        return nil
                    }()

                    DispatchQueue.main.async {
                        if let urlString {
                            self?.saveURL(urlString)
                        } else {
                            self?.showError("Could not extract URL")
                        }
                    }
                }
                return
            }
        }

        showError("No URL found to save")
    }

    // MARK: - Save

    private func saveURL(_ urlString: String) {
        guard let authToken = getAuthToken() else {
            // Queue for offline retry
            queueOfflineSave(url: urlString)
            showError("Please log in to OwnNet first")
            return
        }

        guard let apiURL = URL(string: apiEndpoint) else {
            showError("Invalid API endpoint")
            return
        }

        var request = URLRequest(url: apiURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10

        let body: [String: Any] = [
            "url": urlString,
            "source": "ios-share-extension",
            "auth_token": authToken,
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            showError("Failed to prepare request")
            return
        }

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                if let error {
                    // Queue for offline retry
                    self?.queueOfflineSave(url: urlString)
                    self?.showError("Network error: \(error.localizedDescription)")
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse else {
                    self?.showError("Invalid response")
                    return
                }

                switch httpResponse.statusCode {
                case 200, 201:
                    self?.showSuccess()
                case 401:
                    self?.showError("Please log in to OwnNet first")
                default:
                    self?.showError("Save failed (code: \(httpResponse.statusCode))")
                }
            }
        }.resume()
    }

    // MARK: - Keychain

    private func getAuthToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecAttrAccessGroup as String: appGroupID,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data else {
            return nil
        }

        return String(data: data, encoding: .utf8)
    }

    // MARK: - Offline Queue

    /// Serialize failed saves to shared App Group container for retry on next launch
    private func queueOfflineSave(url: String) {
        guard let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupID
        ) else { return }

        let queueFile = containerURL.appendingPathComponent("pending_saves.json")

        var queue: [[String: String]] = []
        if let data = try? Data(contentsOf: queueFile),
           let existing = try? JSONSerialization.jsonObject(with: data) as? [[String: String]] {
            queue = existing
        }

        queue.append([
            "url": url,
            "timestamp": ISO8601DateFormatter().string(from: Date()),
        ])

        if let data = try? JSONSerialization.data(withJSONObject: queue) {
            try? data.write(to: queueFile)
        }
    }

    // MARK: - UI Feedback

    private func showSuccess() {
        activityIndicator.stopAnimating()
        statusLabel.text = "Saved!"

        let checkmark = UILabel()
        checkmark.text = "\u{2713}"
        checkmark.font = .systemFont(ofSize: 48, weight: .bold)
        checkmark.textColor = .systemGreen
        checkmark.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(checkmark)

        NSLayoutConstraint.activate([
            checkmark.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            checkmark.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -20)
        ])

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        }
    }

    private func showError(_ message: String) {
        activityIndicator.stopAnimating()
        statusLabel.text = message
        statusLabel.textColor = .systemRed

        let cancelButton = UIButton(type: .system)
        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        view.addSubview(cancelButton)

        NSLayoutConstraint.activate([
            cancelButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            cancelButton.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 20)
        ])
    }

    @objc private func cancelTapped() {
        extensionContext?.cancelRequest(withError: NSError(domain: "com.ownnet.share", code: 0))
    }
}
