import Foundation
import ServiceManagement

/// 开机自启动管理
@MainActor
struct LaunchAtLogin {

    /// 检查是否已启用开机自启动
    static var isEnabled: Bool {
        return SMAppService.mainApp.status == .enabled
    }

    /// 设置开机自启动
    /// - Parameter enabled: 是否启用
    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status == .enabled {
                    print("开机自启动已启用")
                } else {
                    try SMAppService.mainApp.register()
                    print("开机自启动已启用")
                }
            } else {
                if SMAppService.mainApp.status == .notRegistered {
                    print("开机自启动已禁用")
                } else {
                    try SMAppService.mainApp.unregister()
                    print("开机自启动已禁用")
                }
            }
        } catch {
            print("设置开机自启动失败: \(error)")
        }
    }
}
