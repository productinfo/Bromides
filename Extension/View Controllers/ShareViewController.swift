
@preconcurrency import SwiftUI
#if os(macOS)
import AppKit
#else
@preconcurrency import UIKit
#endif
import UniformTypeIdentifiers

class ShareViewController: XPViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        if let item = extensionContext?.inputItems.first as? NSExtensionItem {
            let attachment = item.attachments?.first(where: { utTypeOf($0) != nil })
            setUpCloseObserver()

            Task { @MainActor in
                var file: Any?
                if let attachment, let utType = utTypeOf(attachment) {
                    file = try? await attachment.loadItem(forTypeIdentifier: utType.identifier)
                }
                let loadedFile: (any Sendable)?
                switch file {
                case let url as URL: loadedFile = url
                case let uiImage as XPImage: loadedFile = uiImage
                case let data as Data: loadedFile = data
                default: loadedFile = nil
                }

                let shareViewController = XPHostingController(rootView: ShareView(items: [loadedFile]))
                #if os(macOS)
                self.view = shareViewController.view
                self.view.frame = .init(x: 0, y: 0, width: 500.0, height: 400.0)
                #else
                addChild(shareViewController)
                view.addSubview(shareViewController.view)
                shareViewController.view.translatesAutoresizingMaskIntoConstraints = false
                shareViewController.view.topAnchor.constraint(equalTo: view.topAnchor).isActive = true
                shareViewController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor).isActive = true
                shareViewController.view.leftAnchor.constraint(equalTo: view.leftAnchor).isActive = true
                shareViewController.view.rightAnchor.constraint(equalTo: view.rightAnchor).isActive = true
                view.bringSubviewToFront(shareViewController.view)
                #endif
            }
        }
    }

    func setUpCloseObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(close),
            name: NSNotification.Name("close"),
            object: nil
        )
    }

    @objc func close() {
        extensionContext?.completeRequest(returningItems: nil)
        NotificationCenter.default.removeObserver(self, name: NSNotification.Name("close"), object: nil)
        #if os(macOS)
        self.dismiss(self)
        #else
        self.dismiss(animated: false)
        #endif
    }

    func utTypeOf(_ attachment: NSItemProvider) -> UTType? {
        if attachment.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
            return .image
        } else if attachment.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
            return .url
        }
        return nil
    }
}
