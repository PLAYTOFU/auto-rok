cask "autorok" do
  arch arm: "arm64"

  version "1.3.2"
  sha256 "15306529c6fa2f8ae3e09f6be44fc6adfd42b1126fc57ce3a093a9e57937f160"

  url "https://github.com/lo-fin/auto-rok-release/releases/download/v#{version}/AutoRok-v#{version}-macos-#{arch}.dmg"
  name "AutoRok"
  desc "Multi-instance Rise of Kingdoms automation desktop app"
  homepage "https://github.com/lo-fin/auto-rok-release"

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
