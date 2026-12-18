import AppKit

/// Checks GitHub for a newer release and offers to open its page.
@MainActor
enum UpdateChecker {
    private struct LatestRelease: Decodable {
        let tag_name: String
        let html_url: URL
    }

    static func check(repo: String, appName: String, fallbackURL: URL? = nil) {
        let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0"
        let releasesPage = URL(string: "https://github.com/\(repo)/releases")!
        let apiURL = URL(string: "https://api.github.com/repos/\(repo)/releases/latest")!

        Task {
            var request = URLRequest(url: apiURL, timeoutInterval: 10)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  (response as? HTTPURLResponse)?.statusCode == 200,
                  let release = try? JSONDecoder().decode(LatestRelease.self, from: data) else {
                present(
                    title: "Check for Updates on GitHub",
                    message: "You have \(appName) \(current).",
                    action: "Open GitHub",
                    url: fallbackURL ?? URL(string: "https://github.com/\(repo)")!
                )
                return
            }

            let latest = release.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            if latest.compare(current, options: .numeric) == .orderedDescending {
                present(
                    title: "\(appName) \(latest) Is Available",
                    message: "You have \(current).",
                    action: "View Release",
                    url: release.html_url
                )
            } else {
                present(
                    title: "You’re Up to Date",
                    message: "\(appName) \(current) is the latest version.",
                    action: nil,
                    url: releasesPage
                )
            }
        }
    }

    private static func present(title: String, message: String, action: String?, url: URL) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        if let action {
            alert.addButton(withTitle: action)
            alert.addButton(withTitle: "Cancel")
        } else {
            alert.addButton(withTitle: "OK")
        }
        NSApp.activate(ignoringOtherApps: true)
        if action != nil, alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(url)
        } else if action == nil {
            alert.runModal()
        }
    }
}
