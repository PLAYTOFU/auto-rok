cask "autorok" do
  arch arm: "arm64"

  version "1.8.0"
  sha256 "20b455d4219a4365706965608dfd03267f78a0d6b9132a733c90373e8bf9381e"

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
