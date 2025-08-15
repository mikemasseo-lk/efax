# -*- encoding: utf-8 -*-
require File.expand_path('../lib/efax/version', __FILE__)

Gem::Specification.new do |gem|
  gem.authors       = ["Szymon Nowak", "Pawel Kozlowski", "Dr Nic Williams", "Michael Masseo"]
  gem.email         = ["szimek@gmail.com", "mike.masseo@lendkey.com"]
  gem.description   = %q{Ruby library for accessing the eFax Developer service - LendKey patched version with enhanced date parsing for Greenhouse applications}
  gem.summary       = %q{LendKey eFax gem with robust date parsing to prevent strptime errors}
  gem.homepage      = "http://github.com/szimek/efax"

  gem.executables   = `git ls-files -- bin/*`.split("\n").map{ |f| File.basename(f) }
  gem.files         = `git ls-files`.split("\n")
  gem.test_files    = `git ls-files -- {test,spec,features}/*`.split("\n")
  gem.name          = "lk-efax"
  gem.require_paths = ["lib"]
  gem.version       = EFax::VERSION

  # Ruby version compatibility
  gem.required_ruby_version = '>= 2.7.0'

  # Runtime dependencies compatible with Rails 3.2.22 and Ruby 2.7.7
  gem.add_runtime_dependency "builder", "3.0.4"      # Match Greenhouse apps exact version
  gem.add_runtime_dependency "hpricot", "~> 0.8.1"   # Keep original hpricot dependency

  gem.add_development_dependency "test-unit", "~> 2.3.2"
  gem.add_development_dependency "mocha", "~> 0.9.12"
end
