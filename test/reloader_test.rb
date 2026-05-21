require "test_helper"

class NythReloaderTest < Minitest::Test
  include NythTestHelpers

  def setup
    remove_dummy_constant
  end

  def teardown
    remove_dummy_constant
  end

  def test_nyth_app_returns_a_rack_app
    app = Nyth.app(root: dummy_root, reload: false)

    response = response(app, "/greeting.erb")

    assert_equal 200, response.status
    assert_includes response.body, "Greeting v1"
  end

  def test_changed_reload_picks_up_lib_edits_after_interval
    copy_dummy do |root|
      app = Nyth.app(root: root, reload: :changed, reload_check_interval: 0)

      assert_includes response(app, "/greeting.erb").body, "Greeting v1"

      write_greeting(
        root,
        <<~RUBY
          module Dummy
            class Greeting
              def self.message
                "Greeting v2"
              end
            end
          end
        RUBY
      )

      assert_includes response(app, "/greeting.erb").body, "Greeting v2"
    end
  end

  def test_changed_reload_does_not_scan_before_interval
    copy_dummy do |root|
      app = Nyth.app(root: root, reload: :changed, reload_check_interval: 60)

      assert_includes response(app, "/greeting.erb").body, "Greeting v1"

      write_greeting(
        root,
        <<~RUBY
          module Dummy
            class Greeting
              def self.message
                "Greeting v2"
              end
            end
          end
        RUBY
      )

      assert_includes response(app, "/greeting.erb").body, "Greeting v1"
    end
  end

  def test_reload_false_loads_lib_once
    copy_dummy do |root|
      app = Nyth.app(root: root, reload: false)

      assert_includes response(app, "/greeting.erb").body, "Greeting v1"

      write_greeting(
        root,
        <<~RUBY
          module Dummy
            class Greeting
              def self.message
                "Greeting v2"
              end
            end
          end
        RUBY
      )

      assert_includes response(app, "/greeting.erb").body, "Greeting v1"
    end
  end

  def test_invalid_reload_mode_raises
    error = assert_raises(ArgumentError) do
      Nyth.app(root: dummy_root, reload: :sometimes)
    end

    assert_includes error.message, "reload must be one of"
  end

  private

  def write_greeting(root, source)
    path = File.join(root, "lib/dummy/greeting.rb")
    File.write(path, source)
    mtime = Time.now + 1
    File.utime(mtime, mtime, path)
  end

  def remove_dummy_constant
    Object.send(:remove_const, :Dummy) if Object.const_defined?(:Dummy, false)
  end
end
