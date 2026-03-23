import Flutter
import UIKit

public class ExpandableTabBarPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let factory = ExpandableTabBarViewFactory(messenger: registrar.messenger())
    registrar.register(factory, withId: "expandable_tab_bar_view")
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    result(FlutterMethodNotImplemented)
  }
}
