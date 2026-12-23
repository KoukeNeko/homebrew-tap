class Fcitx5Projectkey < Formula
  desc "Zhuyin input method for Fcitx5"
  homepage "https://github.com/KoukeNeko/Project-Key"
  url "https://github.com/KoukeNeko/Project-Key/archive/refs/tags/v0.21.4.tar.gz"
  sha256 "de7638aa89c1e51565142f8bc9b0c71d10326c0a1c13c55ca758740fb07e8b72"
  license all_of: ["CC-BY-SA-4.0", "LGPL-2.1-or-later", "Unicode-3.0", "Apache-2.0", :cannot_represent]  # bigram.bin, chars.bin and sentence.bin; data.txt; emoji.txt; TSCharacters.txt; the program (MITNC-1.0) and english-words.txt (SCOWL's)

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "cmake" => :build
  depends_on "ninja" => :build
  depends_on :linux

  resource "mcbopomofo" do
    url "https://github.com/openvanilla/McBopomofo/archive/154a5537b6e22cafc057d2f3b00674662d261b5c.tar.gz"
    sha256 "3163cc34aee7b60a5413d39554eb285e0429ab4f9c3a755a125a8aa150615d09"
  end

  resource "llama.cpp" do
    url "https://github.com/ggml-org/llama.cpp/archive/refs/tags/b12283.tar.gz"
    sha256 "1e951b20323b74a502e086d292c4127051820950c1ab3876fdd065c21890bde8"
  end

  resource "contributors" do
    url "https://github.com/KoukeNeko/Project-Key/releases/download/v0.21.4/contributors.tar.gz"
    sha256 "dbc29b6a8fdef57fa6a92027f9ecab46d6bdd658917c36edb5f4cef4317c75f6"
  end

  resource "data.txt" do
    url "https://github.com/KoukeNeko/Project-Key/releases/download/models-2026-12-18/data.txt"
    sha256 "a0487afe850eb3bfa913230ef9b6bba76e8d976707aec8fc96609fc70c0e446d"
  end

  resource "bigram.bin" do
    url "https://github.com/KoukeNeko/Project-Key/releases/download/models-2026-12-18/bigram.bin"
    sha256 "496cd8731d33bfb99479d5e64eb7769611a9f4bf6148612d8b7e6f101b3a148e"
  end

  resource "chars.bin" do
    url "https://github.com/KoukeNeko/Project-Key/releases/download/models-2026-12-18/chars.bin"
    sha256 "b36c6bb8163e847b32a9c1705d71b59cc050a4029911730b905a0687ee61564d"
  end

  resource "sentence.bin" do
    url "https://github.com/KoukeNeko/Project-Key/releases/download/models-2026-12-18/sentence.bin"
    sha256 "d5f560a0dc4db9446e00eddde499bc20a01afcb0e7645d87f8fc4ca164444010"
  end

  resource "japanese.txt" do
    url "https://github.com/KoukeNeko/Project-Key/releases/download/japanese-2026-12-07/japanese.txt"
    sha256 "128b9181ce682fcce155f120f527805c91945b88959ecbf022dcd4c26d31291f"
  end

  resource "japanese-bigram.bin" do
    url "https://github.com/KoukeNeko/Project-Key/releases/download/japanese-2026-12-07/japanese-bigram.bin"
    sha256 "3afae7e7048dbcf53ee056968564a0a52b6be3710044d7cd6d92af43a0e1d96d"
  end

  resource "japanese-readings.tsv" do
    url "https://github.com/KoukeNeko/Project-Key/releases/download/japanese-2026-12-07/japanese-readings.tsv"
    sha256 "3b05d32e261cdd349fe483a0fd0ca2f8132718e287f51718589b06c74fa83e45"
  end

  resource "JAPANESE-NOTICE.txt" do
    url "https://github.com/KoukeNeko/Project-Key/releases/download/japanese-2026-12-07/JAPANESE-NOTICE.txt"
    sha256 "0a4b5a85005984eb39e2d06a8e83e0b386621c4deffe7395c81d4fb18ab63da2"
  end

  def install
    # The addon is loaded by the distribution's Fcitx5, so it is built with the system's
    # compiler, against the system's Fcitx5, Qt and other libraries (see caveats).
    ENV["PKG_CONFIG"] = "/usr/bin/pkg-config"
    ENV["PKG_CONFIG_LIBDIR"] =
      Utils.safe_popen_read("/usr/bin/pkg-config", "--variable", "pc_path", "pkg-config").strip
    ENV.delete "PKG_CONFIG_PATH"
    (buildpath/"mcbopomofo").install resource("mcbopomofo")
    (buildpath/"llama.cpp").install resource("llama.cpp")  # the advanced model's
    (buildpath/"core/data/contributors").install resource("contributors")
    # CMakeLists.txt installs them, with their notice, from the trainer's cache.
    %w[data.txt bigram.bin chars.bin sentence.bin japanese.txt japanese-bigram.bin japanese-readings.tsv JAPANESE-NOTICE.txt].each { |file| (buildpath/"tools/bigram-trainer/.cache").install resource(file) }
    (buildpath/"tools/bigram-trainer/.cache/models-version.txt").write "2026-12-18\n"  # as fetch-models.sh records it
    system "make", "-C", "mcbopomofo/Source/Data", "data.txt"
    system "cmake", "-S", "platforms/linux", "-B", "build", "-G", "Ninja",
           "-DCMAKE_C_COMPILER=/usr/bin/cc", "-DCMAKE_CXX_COMPILER=/usr/bin/c++",
           "-DMCBOPOMOFO=#{buildpath}/mcbopomofo", "-DREQUIRE_MODELS=ON",
           "-DPROJECTKEY_LLAMA=#{buildpath}/llama.cpp", *std_cmake_args
    system "cmake", "--build", "build"
    %w[ComposerTest ControllerTest].each { |test| system "build/#{test}", "mcbopomofo/Source/Data/data.txt" }
    system "cmake", "--install", "build"

    # Fcitx5, GNOME Shell and the desktop also read the user's data directory, where Homebrew
    # cannot write: projectkey-link links the files they read there, to opt so upgrades keep them.
    (bin/"projectkey-link").write <<~SH
      #!/bin/sh
      set -e
      data=${XDG_DATA_HOME:-$HOME/.local/share}
      for file in fcitx5/addon/projectkey.conf fcitx5/inputmethod/projectkey.conf fcitx5/themes/projectkey \\
                  gnome-shell/extensions/project-key@koukeneko.github.io applications/projectkey-settings.desktop \\
                  icons/hicolor/scalable/apps/fcitx-projectkey.svg \\
                  icons/hicolor/scalable/apps/fcitx-projectkey-symbolic.svg; do
        mkdir -p "$data/$(dirname "$file")"
        rm -rf "${data:?}/$file"
        ln -s "#{opt_share}/$file" "$data/$file"
      done
      echo "Linked Project Key into $data. Restart Fcitx5 (fcitx5 -r), then run projectkey-settings --welcome to add it."
    SH
    chmod 0755, bin/"projectkey-link"
  end

  def caveats
    <<~EOS
      Built against the system's Fcitx5. On Debian or Ubuntu first install:
        sudo apt install g++ python3 pkg-config libfcitx5core-dev libfcitx5config-dev libfcitx5utils-dev fcitx5-modules-dev libxcb1-dev libxcb-xkb-dev libcairo2-dev libpango1.0-dev libwayland-dev qt6-base-dev libadwaita-1-dev libsoup-3.0-dev libsecret-1-dev libssl-dev libjson-glib-dev fonts-noto-cjk
      (on Plasma 5, qtbase5-dev too).

      Then run projectkey-link once: it links the files Fcitx5 and GNOME read into ~/.local/share.
      Restart Fcitx5 (fcitx5 -r) and add Project Key in Fcitx5's input methods. On GNOME, log in
      again and turn on the Project Key extension in the Extensions app.
    EOS
  end

  test do
    assert_path_exists lib/"fcitx5/projectkey.so"
    assert_match "Library=#{lib}/fcitx5/projectkey", (share/"fcitx5/addon/projectkey.conf").read
  end
end
