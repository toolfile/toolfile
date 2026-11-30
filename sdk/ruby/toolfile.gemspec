Gem::Specification.new do |spec|
  spec.name = 'toolfile'
  spec.version = File.read(File.join(__dir__, '..', '..', 'VERSION')).strip
  spec.summary = 'Reads the .toolfile settings for a directory, merged so that the nearest file wins.'
  spec.authors = ['Mihai Bojin']
  spec.license = 'Apache-2.0'
  spec.homepage = 'https://github.com/toolfile/toolfile'
  spec.files = ['lib/toolfile.rb', 'README.md', 'LICENSE']
  spec.required_ruby_version = '>= 3.3'
  spec.add_dependency 'tomlrb', '~> 3.0'
end
