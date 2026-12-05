cask "autorok" do
  arch arm: "arm64"

  version "1.6.0"
  sha256 "332095121df1ffc6ca00696a26a7bf3bce932324c81a9a7bb7f947cf6b7db328"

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
