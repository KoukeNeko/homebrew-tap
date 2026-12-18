cask "project-key" do
  version "0.19.4"
  sha256 "1343cef60a08d1ca2f89de891555115ceb97030344b690cf3b2bd5d8a6caf2f1"

  url "https://github.com/KoukeNeko/Project-Key/releases/download/v#{version}/ProjectKey-#{version}-macos.zip"
  name "Project Key"
  desc "Zhuyin input method"
  homepage "https://github.com/KoukeNeko/Project-Key"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :ventura

  input_method "ProjectKey.app"

  postflight do
    app = "#{Dir.home}/Library/Input Methods/ProjectKey.app"
    # Ad-hoc signed and not notarized: Gatekeeper refuses it while quarantined.
    system_command "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", app]
    system_command "#{app}/Contents/MacOS/ProjectKey", args: ["--register"]
    system_command "/usr/bin/open", args: ["-g", app]
    # The settings app it carries, in ~/Applications as the pkg puts it.
    helper = "#{app}/Contents/Helpers/Project Key 設定.app"
    settings = "#{Dir.home}/Applications/Project Key 設定.app"
    if File.directory?(helper)
      FileUtils.mkdir_p File.dirname(settings)
      FileUtils.rm_rf settings
      FileUtils.cp_r helper, settings
      system_command "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", settings]
    end
  end

  uninstall quit:   ["org.projectkey.inputmethod.ProjectKey", "org.projectkey.Settings"],
            delete: "~/Applications/Project Key 設定.app"

  caveats "Add Project Key in System Settings > Keyboard > Input Sources."
end
