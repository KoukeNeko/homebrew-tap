cask "project-key" do
  version "0.21.4"
  sha256 "edcc1bbbccca3a83ce4628485307a561818be892aa3f8f47420e349c0a65a8e9"

  url "https://github.com/KoukeNeko/Project-Key/releases/download/v#{version}/ProjectKey-#{version}-macos.zip"
  name "Project Key"
  desc "Zhuyin input method"
  homepage "https://github.com/KoukeNeko/Project-Key"

  livecheck do
    url :url
    strategy :github_latest
  end

  # Sparkle updates the installed copy; brew upgrade --greedy still can.
  auto_updates true
  depends_on arch: :arm64
  depends_on macos: :ventura

  input_method "ProjectKey.app"

  postflight do
    app = "#{Dir.home}/Library/Input Methods/ProjectKey.app"
    # Ad-hoc signed and not notarized: Gatekeeper refuses it while quarantined.
    system_command "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", app]
    # The settings app it carries, in ~/Applications as the pkg puts it.
    helper = "#{app}/Contents/Helpers/Project Key 設定.app"
    settings = "#{Dir.home}/Applications/Project Key 設定.app"
    if File.directory?(helper)
      FileUtils.mkdir_p File.dirname(settings)
      FileUtils.rm_rf settings
      FileUtils.cp_r helper, settings
      system_command "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", settings]
    end
    system_command "#{app}/Contents/Helpers/ProjectKeyRegister"
    system_command "/usr/bin/open", args: ["-g", app]
  end

  uninstall quit:   ["org.projectkey.inputmethod.ProjectKey", "org.projectkey.Settings"],
            delete: "~/Applications/Project Key 設定.app"

  caveats "Add Project Key in System Settings > Keyboard > Input Sources."
end
