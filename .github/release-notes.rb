require 'json'
require 'yaml'

package = YAML.safe_load(File.read('pubspec.yaml'))
abort 'Unexpected package name' unless package['name'] == 'flutter_magic_indicator'
version = package.fetch('version').to_s
stable = /\A(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}\z/
abort "Expected a stable x.y.z version, got #{version}" unless stable.match?(version)

if ENV['GITHUB_REF_TYPE'] == 'tag' && ENV['GITHUB_REF_NAME'] != version
  abort "Tag #{ENV['GITHUB_REF_NAME']} does not match pubspec.yaml version #{version}"
end

# Keep subheadings, including the Chinese notes, up to the next version.
sections = File.read('CHANGELOG.md').split(/^##[ \t]+/)
entries = sections.drop(1).select { |entry| entry.lines.first.strip == version }
abort "Expected one ## #{version} entry in CHANGELOG.md" unless entries.size == 1
notes = entries.first.lines.drop(1).join.strip
abort "Empty changelog for #{version}" if notes.empty?

notes << "\n\n[pub.dev](https://pub.dev/packages/flutter_magic_indicator/versions/#{version})"
File.open(ENV.fetch('GITHUB_STEP_SUMMARY'), 'a') { |f| f.puts "## Release preview for #{version}\n\n#{notes}" }
# JSON keeps arbitrary Markdown on one line in the Actions output file.
File.open(ENV.fetch('GITHUB_OUTPUT'), 'a') { |f| f.puts "notes=#{JSON.generate(notes)}" }
