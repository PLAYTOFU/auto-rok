cask "autorok" do
  arch arm: "arm64"

  version "1.0.0"
  sha256 "04485d7451562a6563683248e54b0e0da9b79d4f42ba995a6e771600b252243e"

  url "https://github.com/lo-fin/auto-rok-release/releases/download/v#{version}/AutoRok-v#{version}-macos-#{arch}.dmg"
  name "AutoRok"
  desc "Multi-instance Rise of Kingdoms automation desktop app"
  homepage "https://github.com/lo-fin/auto-rok-release"

  depends_on arch: :arm64

  app "AutoRok.app"

  zap trash: [
    "~/Library/Application Support/AutoRok",
  ]
end
