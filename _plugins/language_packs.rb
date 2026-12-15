# The Android repository periodically replaces _data/languages.yml.
# Keep website corrections separate and never embed upstream flag URLs.
Jekyll::Hooks.register :site, :post_read do |site|
  overrides = site.data.fetch("language_overrides")
  packs = site.data.fetch("languages").fetch("languages")
  site.data["language_packs"] = packs.map do |pack|
    info = pack.slice("name", "play", "f-droid", "github")
    info.merge!(overrides.fetch(info.fetch("name"), {}))
    info.reject { |_, value| value.nil? || value.empty? || value == "#" }
  end.sort_by { |pack| pack.fetch("name") }
end
