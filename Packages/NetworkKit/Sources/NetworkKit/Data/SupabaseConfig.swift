import Foundation
import Supabase

/// The project address and public key. Both come from the app's Info.plist, which
/// the build fills from Config/Supabase.xcconfig and Config/Supabase.local.xcconfig (not in git). The publishable key is
/// safe to ship; row level security keeps each account to its own rows.
public enum SupabaseConfig {
    public static func makeClient(bundle: Bundle = .main) throws -> SupabaseClient {
        guard
            let urlText = bundle.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
            let url = URL(string: urlText), !urlText.isEmpty,
            let key = bundle.object(forInfoDictionaryKey: "SUPABASE_PUBLISHABLE_KEY") as? String,
            !key.isEmpty, !key.contains("paste_your_key")
        else {
            throw ConfigError.missing
        }
        return SupabaseClient(supabaseURL: url, supabaseKey: key)
    }

    public enum ConfigError: LocalizedError {
        case missing

        public var errorDescription: String? {
            "Supabase is not configured. Paste your publishable key into Config/Supabase.local.xcconfig, then run the app again."
        }
    }
}
