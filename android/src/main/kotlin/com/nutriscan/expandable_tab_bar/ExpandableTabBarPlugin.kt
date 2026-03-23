package com.nutriscan.expandable_tab_bar

import io.flutter.embedding.engine.plugins.FlutterPlugin

class ExpandableTabBarPlugin : FlutterPlugin {

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        flutterPluginBinding.platformViewRegistry.registerViewFactory(
            "expandable_tab_bar_view",
            ExpandableTabBarViewFactory(flutterPluginBinding.binaryMessenger)
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {}
}
