cask "autorok" do
  arch arm: "arm64"

  version "1.12.0"
  sha256 "cae348c0e42cbbabde1a97d419fa770b0c28fa8d90c3480a72890552d56c04ba"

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
