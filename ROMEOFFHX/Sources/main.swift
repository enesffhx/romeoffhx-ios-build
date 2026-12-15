import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        let win = UIWindow(frame: UIScreen.main.bounds)
        let vc = UIViewController()
        vc.view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 1.0)

        let title = UILabel()
        title.text = "ROMEOFFHX"
        title.textColor = .white
        title.font = .boldSystemFont(ofSize: 32)
        title.textAlignment = .center
        title.translatesAutoresizingMaskIntoConstraints = false

        let subtitle = UILabel()
        subtitle.text = "iOS Package Ready"
        subtitle.textColor = UIColor(white: 0.72, alpha: 1.0)
        subtitle.font = .systemFont(ofSize: 16, weight: .medium)
        subtitle.textAlignment = .center
        subtitle.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView(arrangedSubviews: [title, subtitle])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        vc.view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: vc.view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: vc.view.centerYAnchor)
        ])

        win.rootViewController = vc
        win.makeKeyAndVisible()
        self.window = win
        return true
    }
}
