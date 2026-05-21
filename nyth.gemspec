Gem::Specification.new do |spec|
  spec.name = "nyth"
  spec.version = "0.1.0"
  spec.authors = ["Phillip Ridlen"]
  spec.email = ["phil@ptx.sh"]
  spec.summary = "A tiny Rack renderer for file-backed ERB pages and partials."
  spec.description = "Nyth maps Rack requests to files under an app directory and renders ERB with simple partial support."
  spec.homepage = "https://github.com/philtr/nyth"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2"
  spec.metadata = {
    "bug_tracker_uri" => "https://github.com/philtr/nyth/issues",
    "homepage_uri" => "https://github.com/philtr/nyth",
    "source_code_uri" => "https://github.com/philtr/nyth"
  }

  spec.files = Dir["lib/**/*.rb"] + ["README.md"]
  spec.require_paths = ["lib"]

  spec.add_dependency "rack", ">= 3.1", "< 4"
  spec.add_dependency "zeitwerk", ">= 2.7", "< 3"

  spec.add_development_dependency "minitest", ">= 5.25", "< 6"
  spec.add_development_dependency "rake", ">= 13", "< 15"
end
