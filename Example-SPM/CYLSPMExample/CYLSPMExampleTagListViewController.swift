//
//  CYLSPMExampleTagListViewController.swift
//  CYLSPMExample
//
//  [EN] A tag list from CollectionViewClassifyMenu (CYLTagListView), added through SwiftPM.
//  [CN] 通过 SwiftPM 接入的 CollectionViewClassifyMenu 标签列表（CYLTagListView）。
//

import UIKit
import CollectionViewClassifyMenu

final class CYLSPMExampleTagListViewController: UIViewController {

    /**
     [EN] The tags the list shows.
     [CN] 列表显示的标签。
     */
    let dataSource = CYLTagDataSource(tags: ["Swift", "SwiftUI", "UIKit", "Xcode", "CocoaPods", "Swift Package Manager"]
        .enumerated().map { CYLTag(identifier: $0.offset, title: $0.element) })

    private(set) lazy var tagListView = CYLTagListView(foldControl: nil,
                                                       title: CYLSPMExampleLocalizedString("热门标签"))

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = CYLSPMExampleLocalizedString("标签")
        view.backgroundColor = .systemGroupedBackground
        tagListView.menuDataSource = dataSource
        tagListView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tagListView)
        NSLayoutConstraint.activate([
            tagListView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            tagListView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            tagListView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            tagListView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
        tagListView.reloadMenuData()
    }
}
