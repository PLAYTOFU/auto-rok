cask "autorok" do
  arch arm: "arm64"

  version "1.3.1"
  sha256 "253d3cd714a515e4594021b554ef665e3a294640e0ce5cf418b751528377a74b"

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
