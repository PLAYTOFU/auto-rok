cask "autorok" do
  arch arm: "arm64"

  version "1.9.1"
  sha256 "1ddebcdd9b10753d7ccbffce81d6a3e25aa1f4ea4f810b7aa3dadf3c31616d5f"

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
