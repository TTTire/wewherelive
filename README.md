# 我们住哪儿

一个 SwiftUI iOS MVP：输入两个人的公司地址，按地铁公交通勤均衡推荐适合重点找房的地铁站周边区域。

## 配置高德 Key

1. 复制 `Config/AMapKeys.xcconfig.example` 为 `Config/AMapKeys.xcconfig`。
2. 填入绑定 `com.tttire.wherewelive` 的高德 iOS Key 和 Web 服务 Key。
3. 如果要使用高德原生地图 SDK，先安装 CocoaPods，然后运行 `pod install` 并打开生成的 workspace。

没有安装 Pods 时，工程仍可用 SwiftUI/MapKit fallback 编译和预览；地址解析、地铁站搜索和通勤计算走高德 Web 服务 Key。

## 推荐规则

- 默认工作日早高峰 08:30。
- 候选地为两家公司中点附近的地铁站，最多 60 个。
- 通勤上限默认 60 分钟，可在 30-90 分钟之间调整。
- 两人通勤差 15 分钟内标记为“很合适”，超过则标记为“可考虑”。
- 排序优先惩罚较长一方通勤时间，其次惩罚两人时间差，再轻微惩罚总通勤时间。

## 本机数据

App 不需要登录，不上传个人数据。最近输入的公司地址、通勤上限和推荐摘要会保存在本机 `UserDefaults`。

