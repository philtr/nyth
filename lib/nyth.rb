require_relative "nyth/application"
require_relative "nyth/reloader"

module Nyth
  def self.app(root:, lib_path: "lib", app_path: "app", reload: :changed, reload_check_interval: 5.0)
    Reloader.new(
      root: root,
      lib_path: lib_path,
      app_path: app_path,
      reload: reload,
      reload_check_interval: reload_check_interval
    )
  end
end
