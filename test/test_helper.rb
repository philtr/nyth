$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "fileutils"
require "minitest/autorun"
require "rack/mock_request"
require "tmpdir"
require "nyth"

module NythTestHelpers
  def dummy_root
    File.expand_path("dummy", __dir__)
  end

  def copy_dummy
    Dir.mktmpdir("nyth-dummy") do |dir|
      FileUtils.cp_r("#{dummy_root}/.", dir)
      yield dir
    end
  end

  def response(app, path)
    Rack::MockRequest.new(app).get(path)
  end
end
