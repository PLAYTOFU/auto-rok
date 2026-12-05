cask "autorok" do
  arch arm: "arm64"

  version "1.5.0"
  sha256 "e476048beefb12fe86ed2eb323aaa5dfdd03b1eacceace0af4b53bbb63b999a5"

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
