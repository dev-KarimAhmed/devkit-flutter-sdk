/*
 * Copyright 2025 LiveKit
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 * Modified by Qriib.
 */

import Foundation

/// Bundle info related to the broadcast extension.
enum BroadcastBundleInfo {

    /// Bundle identifier of the broadcast extension.
    @BundleInfo("RTCScreenSharingExtension")
    static var screenSharingExtension: String?

    static var isAvailable: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        let files = FileManager.default
        guard let identifier = screenSharingExtension, !identifier.isEmpty,
              let group = Bundle.main.object(forInfoDictionaryKey: "RTCAppGroupIdentifier") as? String,
              !group.isEmpty, files.containerURL(forSecurityApplicationGroupIdentifier: group) != nil,
              let plugins = Bundle.main.builtInPlugInsURL,
              let urls = try? files.contentsOfDirectory(at: plugins, includingPropertiesForKeys: nil)
        else { return false }
        return urls.contains { url in
            guard url.pathExtension == "appex", let bundle = Bundle(url: url),
                  bundle.bundleIdentifier == identifier,
                  bundle.object(forInfoDictionaryKey: "RTCAppGroupIdentifier") as? String == group,
                  let info = bundle.object(forInfoDictionaryKey: "NSExtension") as? [String: Any]
            else { return false }
            return info["NSExtensionPointIdentifier"] as? String == "com.apple.broadcast-services-upload"
        }
        #endif
    }
}
