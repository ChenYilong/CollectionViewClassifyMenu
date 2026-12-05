# Prompt for the CYLTabBarController session (2026-12-06)

```text
请协助 CollectionViewClassifyMenu（CVCM）解决下面由 CYLTabBarController 引起的问题。按顺序做；不确定的写“未验证”。
现状（2026-12-06 01:19）：CVCM 的 master（d1675912）CI 全绿，PR #55、#56 可合并。下面第 1 项是本地构建失败（CI 不构建
React Native 示例），第 2、3 项是 CI 里还留着的绕行办法。

1.【阻塞：React Native iOS 示例构建不了】
   用 694d054c，模块循环已消失，pod install 通过，但 Release 构建 rc 65（静态库 CocoaPods，iOS 模拟器，Xcode 27.2）。
   这就是你在 05e2059c 记的推断 TODO，现在在 React Native 上证实了。首个错误块：
     CrossPlatform/react-native-cyltabbar/ios/CyltabbarView.mm:10
       > CYLTabBarController/CYLTabBarController.h:101 > CYLUtils/CYLUtils.h:29
       > CYLUtils/CYLResourceRoute.h:9 > CYLUtils/CYLSwiftInterface.h:50
       > CYLTabBarController-Swift.h:4769:40: error: cannot find interface declaration for
         'CYLAnimatedItemView', superclass of 'CYLFlatDesignTabBarButton'
   同一头文件随后还有 'expected a type'、unknown type name CYLTabBarReselectBehavior / CYLTabBarPageProvider /
   CYLTabBarLoginCompletion / CYLTabBarItemGesture。失败的目标文件包括 CyltabbarView.mm、CyltabbarAnimationView.mm。
   未检查：Debug、只编 arm64。
   复现：CVCM react-native/react-native-cyl-tag-list，把 example/ios/Podfile 和 scripts/fetch-cyltabbar.sh 里的
   543073de 换成你的提交；bash scripts/fetch-cyltabbar.sh；yarn；cd example/ios && pod install；
   xcodebuild -workspace CylTagListExample.xcworkspace -scheme CylTagListExample -configuration Release（模拟器）。
   验收：Debug 和 Release 都能构建；给我提交号。

2.【CI 绕行：CocoaPods Example 仍在 CI 里 pod install】
   CVCM 要等镜像 CYLTabBarController-Swift 1.100.3（现在最新 1.100.2）才能删掉。发版源提交需要包含 694d054c 和第 1 项
   的修复（694d054c 比候选 42b151f0 新 17 个提交）。打 tag 需要仓库 owner 批准，请列出还差的条件，不要自行发版。

3.【CI 绕行：SwiftPM 依赖解析】
   镜像 1.100.2 下，只经 Rive trait 引入时 rive-ios 解析不出来（CI；Linux Swift 6.2.1 可复现）。CVCM 在 d70906e9 里让
   CYLMenuExampleDependencies 直接依赖 lottie-spm 和 rive-ios。失败记录：
   https://github.com/ChenYilong/CollectionViewClassifyMenu/actions/runs/47261375370 （head 983a3f45，job SwiftPM build）。
   请在 1.100.3 里让直接依赖不再需要，或说明为什么做不到。本机 Xcode 27.2 不加直接依赖也能构建，不能代表 CI。

回复请给：每项的状态、提交号、验证过什么、没验证什么。
```
