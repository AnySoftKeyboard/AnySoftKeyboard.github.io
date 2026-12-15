# frozen_string_literal: true

require "html-proofer"
require "json"
require "nokogiri"
require "yaml"

site = YAML.safe_load_file("_config.yml")
root = site.fetch("url") + site.fetch("baseurl")
sitemap = Nokogiri::XML(File.read("_site/sitemap.xml")) { |config| config.strict.nonet }
locations = sitemap.remove_namespaces!.xpath("//loc").map(&:text)
abort "Missing sitemap in robots.txt" unless File.read("_site/robots.txt").include?("Sitemap: #{root}/sitemap.xml")

def required(document, selector, attribute = nil)
  nodes = document.css(selector)
  value = attribute ? nodes.first&.[](attribute) : nodes.first&.text
  abort "#{document.url}: expected one nonempty #{selector}" unless nodes.one? && !value.to_s.strip.empty?
  value
end

titles = {}
descriptions = {}
files = Dir["_site/**/*.html"]
abort "Missing site or custom error page" unless files.include?("_site/index.html") && files.include?("_site/404.html")
files.each do |file|
  route = file.delete_prefix("_site").sub(%r{/index\.html\z}, "/")
  url = root + route
  doc = Nokogiri::HTML5.parse(File.read(file), url, "UTF-8", max_errors: 10)
  abort "#{file}: #{doc.errors.join("\n")}" unless doc.errors.empty?

  required(doc, "main h1")
  doc.css("[src], link[href]:not([rel=canonical])").each do |node|
    path = node["src"] || node["href"]
    abort "Non-local asset on #{file}: #{path}" unless path.start_with?("/") && !path.start_with?("//")
  end
  abort "Unexpected connection hint on #{file}" if doc.at_css("link[rel=preconnect], link[rel=dns-prefetch], a[ping]")
  abort "Unexpected script on #{file}" if doc.at_css('script:not([type="application/ld+json"])')
  title = required(doc, "title")
  abort "Repeated title on #{file} and #{titles[title]}" if titles.key?(title)
  titles[title] = file
  canonical = required(doc, 'link[rel="canonical"]', "href")
  abort "Wrong canonical on #{file}" unless canonical == url
  description = required(doc, 'meta[name="description"]', "content")
  abort "Repeated description on #{file} and #{descriptions[description]}" if descriptions.key?(description)
  descriptions[description] = file
  og = %w[title description type url site_name image image:alt].to_h do |property|
    [property, required(doc, %(meta[property="og:#{property}"]), "content")]
  end
  abort "Wrong social metadata on #{file}" unless og["url"] == url && og["description"] == description
  %w[title description image card].each do |property|
    value = required(doc, %(meta[name="twitter:#{property}"]), "content")
    abort "Inconsistent Twitter #{property} on #{file}" unless property == "card" || value == og[property]
  end
  image = og.fetch("image")
  abort "Missing share image on #{file}" unless image.start_with?("#{root}/") && File.file?("_site#{image.delete_prefix(root)}")
  JSON.parse(required(doc, 'script[type="application/ld+json"]'))

  noindex = doc.at_css('meta[name="robots"]')&.[]("content").to_s.include?("noindex")
  abort "Incorrect indexing on #{file}" if noindex != (route == "/404.html") || locations.include?(url) == noindex
end
abort "Sitemap contains stale or duplicate URLs" unless locations.uniq.length == files.size - 1 && locations.uniq == locations
puts "Verified HTML and metadata on #{files.size} pages."
HTMLProofer.check_directory("./_site", disable_external: true, allow_hash_href: false).run
