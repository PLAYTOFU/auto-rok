cask "rok-auto-farm-gem" do
  arch arm: "arm64"

  version "1.0.0"
  sha256 "63eaebb67b720b1daf4a78d0ffe7eaa1cbd5d4696171f9cf226cd303f04de27a"

  url "https://github.com/lo-fin/auto-rok-release/releases/download/v#{version}/RoK-Auto-Farm-Gem-v#{version}-macos-#{arch}.dmg"
  name "RoK Auto Farm Gem"
  desc "Multi-instance Rise of Kingdoms automation desktop app"
  homepage "https://github.com/lo-fin/auto-rok-release"

  depends_on arch: :arm64

  app "RoK Auto Farm Gem.app"

  zap trash: [
    "~/Library/Application Support/RoK Auto Farm Gem",
  ]
end
