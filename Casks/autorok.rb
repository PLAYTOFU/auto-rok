cask "autorok" do
  arch arm: "arm64"

  version "1.7.0"
  sha256 "2991fe16512f236d36aaebaae9628815af833f8c8daa97b40e587a3ff0a2c73f"

  url "https://github.com/PLAYTOFU/auto-rok/releases/download/v#{version}/AutoRok-v#{version}-macos-#{arch}.dmg"
  name "AutoRok"
  desc "Multi-instance Rise of Kingdoms automation desktop app"
  homepage "https://github.com/PLAYTOFU/auto-rok"

  depends_on arch: :arm64

  app "AutoRok.app"

  postflight do
    system_command "/usr/bin/xattr",
                   args: ["-cr", "#{appdir}/AutoRok.app"],
                   sudo: false
  end

  zap trash: [
    "~/Library/Application Support/AutoRok",
  ]
end
