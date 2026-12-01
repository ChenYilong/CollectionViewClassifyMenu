//
//  CYLSPMExampleAboutViewController.swift
//  CYLSPMExample
//
//  [EN] Says how this app adds its libraries: Swift Package Manager, no CocoaPods.
//  [CN] 说明本 App 如何接入依赖库：Swift Package Manager，不用 CocoaPods。
//

import UIKit

final class CYLSPMExampleAboutViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = CYLSPMExampleLocalizedString("集成")
        view.backgroundColor = .systemGroupedBackground
        let label = UILabel()
        label.text = CYLSPMExampleLocalizedString("本 App 通过 Swift Package Manager 接入 CYLTabBarController 和 CollectionViewClassifyMenu，没有使用 CocoaPods。")
        label.numberOfLines = 0
        label.textAlignment = .center
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor)
        ])
    }
}
