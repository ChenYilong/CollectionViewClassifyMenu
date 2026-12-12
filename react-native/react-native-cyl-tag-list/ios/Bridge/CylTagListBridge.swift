import UIKit
import CollectionViewClassifyMenu
#if canImport(CylTagListBridgeAPI)
import CylTagListBridgeAPI // Swift Package Manager; CocoaPods: the same module
#endif

/// The native CYLTagListView behind the Fabric view, with an Objective-C friendly API (JSON in, dictionaries out).
@objc(CylTagListBridge)
public final class CylTagListBridge: UIView, CylTagListBridging {

    @objc public var onTap: (([String: Any]) -> Void)?
    @objc public var onLongPress: (([String: Any]) -> Void)?
    @objc public var onDelete: (([String: Any]) -> Void)?
    @objc public var onExpanded: (([String: Any]) -> Void)?
    @objc public var onSelection: (([[String: Any]]) -> Void)?
    @objc public var onContentHeight: ((Double) -> Void)?

    private var tagList: CylHostedTagListView?
    private var animationContentMode: UIView.ContentMode?
    // A separate object, so that the Objective-C header of this class does not name the core's protocol.
    private lazy var delegate = MenuDelegate(owner: self)
    private var configurationJSON = ""
    private var lastWidth: CGFloat = -1
    private var sentHeight: CGFloat = -1

    @objc public func setConfigurationJSON(_ json: String) {
        guard json != configurationJSON else {
            return
        }
        configurationJSON = json
        let configuration = Self.resolvingAssets(in: (try? JSONSerialization.jsonObject(with: Data(json.utf8))) ?? [:])
        if let tagList {
            tagList.applyConfiguration(configuration)
        } else {
            let tagList = CylHostedTagListView(configuration: configuration)
            tagList.hostContentMode = animationContentMode
            tagList.menuDelegate = delegate
            tagList.frame = bounds
            tagList.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            addSubview(tagList)
            self.tagList = tagList
        }
        sentHeight = -1
        setNeedsLayout()
    }

    /// 0 keeps each animation's own speed.
    @objc public func setAnimationSpeed(_ speed: Double) {
        tagList?.animationSpeed = speed > 0 ? CGFloat(speed) : nil
    }

    @objc public func setAnimationLoops(_ loops: Bool) {
        tagList?.animationLoops = loops
    }

    /// What a bar the list does not know covers at the screen's bottom (`CYLTagListView.bottomOverlayInset`).
    @objc public func setBottomOverlayInset(_ inset: Double) {
        tagList?.bottomOverlayInset = CGFloat(max(0, inset))
    }

    /// The `animationContentMode` prop: "aspectFit", "aspectFill" or "scaleToFill" (any case); anything else, or empty
    /// (unset), the native default.
    @objc public func setAnimationContentMode(_ name: String) {
        animationContentMode = CylHostedTagListView.contentMode(named: name)
        tagList?.hostContentMode = animationContentMode
    }

    /// Sends the content height again, even when it did not change: an event sent before the Fabric view had its event
    /// emitter was dropped.
    @objc public func resendContentHeight() {
        sentHeight = -1
        sendContentHeight()
    }

    @objc public func playAll() {
        tagList?.playAllAnimations()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        if bounds.width != lastWidth {
            lastWidth = bounds.width
            sendContentHeight()
        }
    }

    private func sendContentHeight() {
        guard let tagList, bounds.width > 0 else {
            return
        }
        let height = tagList.heightThatFitsWidth(bounds.width)
        guard abs(height - sentHeight) >= 0.5 else {
            return
        }
        sentHeight = height
        onContentHeight?(Double(height))
    }

    fileprivate func item(_ indexPath: IndexPath) -> [String: Any] {
        ["section": indexPath.section, "item": indexPath.item,
         "title": tagList?.menuDataSource?.menuTitleForItem(at: indexPath) ?? ""]
    }

    fileprivate func contentHeightChanged() {
        sendContentHeight()
    }

    // MARK: Assets

    /// "asset:<name>" becomes the path of that file in the app bundle (the core reads files).
    private static func resolvingAssets(in value: Any) -> [String: Any] {
        (resolved(value) as? [String: Any]) ?? [:]
    }

    private static func resolved(_ value: Any) -> Any {
        switch value {
        case let string as String where string.hasPrefix("asset:"):
            return Bundle.main.path(forResource: String(string.dropFirst("asset:".count)), ofType: nil) ?? string
        case let dictionary as [String: Any]:
            return dictionary.mapValues(resolved)
        case let array as [Any]:
            return array.map(resolved)
        default:
            return value
        }
    }
}

/// The list of a `CylTagListView` component: its open `tagItemAnimationViewContentMode()` returns the component's
/// `animationContentMode` prop, else the library's default (the injected style value, the tab bar controller's
/// `tabBarItemAnimationViewContentMode()`, aspect fit). A change reloads the tags, which make their animated icons again.
final class CylHostedTagListView: CYLTagListView {
    var hostContentMode: UIView.ContentMode? {
        didSet {
            if hostContentMode != oldValue, menuDataSource != nil {
                reloadMenuData()
            }
        }
    }

    override func tagItemAnimationViewContentMode() -> UIView.ContentMode {
        hostContentMode ?? super.tagItemAnimationViewContentMode()
    }

    /// The names of the configuration key `animationContentMode`, compared lower-cased.
    static func contentMode(named name: String?) -> UIView.ContentMode? {
        switch name?.lowercased() {
        case "aspectfit": return .scaleAspectFit
        case "aspectfill": return .scaleAspectFill
        case "scaletofill": return .scaleToFill
        default: return nil
        }
    }
}

private final class MenuDelegate: NSObject, CYLMenuDelegate {
    weak var owner: CylTagListBridge?

    init(owner: CylTagListBridge) {
        self.owner = owner
    }

    func menu(_ menu: Any, didSelectItemAt indexPath: IndexPath) {
        guard let owner else { return }
        owner.onTap?(owner.item(indexPath))
    }

    func menu(_ menu: Any, didLongPressItemAt indexPath: IndexPath) {
        guard let owner else { return }
        owner.onLongPress?(owner.item(indexPath))
    }

    func menu(_ menu: Any, didDeleteItemAt indexPath: IndexPath) {
        owner?.onDelete?(["section": indexPath.section, "item": indexPath.item])
    }

    func menu(_ menu: Any, didChangeExpanded expanded: Bool, inSection section: Int) {
        owner?.onExpanded?(["section": section, "expanded": expanded])
    }

    func menu(_ menu: Any, didChangeSelectedItems indexPaths: [IndexPath]) {
        guard let owner else { return }
        owner.onSelection?(indexPaths.map(owner.item))
    }

    func menu(_ menu: Any, didChangeContentHeight height: CGFloat) {
        owner?.contentHeightChanged()
    }
}
