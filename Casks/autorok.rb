cask "autorok" do
  arch arm: "arm64"

  version "1.13.2"
  sha256 "90d001ca87abd89314f9982068c14f693625b9adf6e663ea86fec42f2a33814f"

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
