require "zeitwerk"

module Nyth
  class Reloader
    RELOAD_MODES = [true, false, :always, :changed].freeze

    def initialize(root:, lib_path: "lib", app_path: "app", reload: :changed, reload_check_interval: 5.0)
      validate_reload!(reload)
      validate_reload_check_interval!(reload_check_interval)

      @root = Pathname(root).expand_path
      @lib_root = @root.join(lib_path)
      @app_path = app_path
      @reload = reload
      @reload_check_interval = reload_check_interval.to_f
      @next_reload_check_at = monotonic_now
      @mutex = Mutex.new
      @loader = Zeitwerk::Loader.new
      @loader.push_dir(@lib_root)
      @loader.enable_reloading
      @loader.setup
      @loader.eager_load
      @lib_snapshot = lib_snapshot
    end

    def call(env)
      reload_if_needed

      Application.new(root: @root, app_path: @app_path).call(env)
    end

    private

    def validate_reload!(reload)
      return if RELOAD_MODES.include?(reload)

      raise ArgumentError, "reload must be one of: #{RELOAD_MODES.map(&:inspect).join(", ")}"
    end

    def validate_reload_check_interval!(reload_check_interval)
      return unless reload_check_interval.negative?

      raise ArgumentError, "reload_check_interval must be greater than or equal to 0"
    end

    def reload_if_needed
      return unless reload_check_due?

      @mutex.synchronize do
        return unless reload_check_due?

        next_snapshot = reload_snapshot
        schedule_next_reload_check
        return unless next_snapshot

        @loader.reload
        @loader.eager_load
        @lib_snapshot = next_snapshot
      end
    end

    def reload_check_due?
      return true if @reload == true || @reload == :always
      return false if @reload == false

      monotonic_now >= @next_reload_check_at
    end

    def schedule_next_reload_check
      @next_reload_check_at = monotonic_now + @reload_check_interval
    end

    def reload_snapshot
      if @reload == true || @reload == :always
        lib_snapshot
      elsif @reload == :changed
        changed_snapshot
      end
    end

    def changed_snapshot
      current_snapshot = lib_snapshot
      return if current_snapshot == @lib_snapshot

      current_snapshot
    end

    def lib_snapshot
      Dir.glob(@lib_root.join("**/*.rb")).sort.to_h do |path|
        stat = File.stat(path)
        [path, [stat.mtime.to_f, stat.size]]
      rescue Errno::ENOENT
        [path, nil]
      end
    end

    def monotonic_now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
  end
end
