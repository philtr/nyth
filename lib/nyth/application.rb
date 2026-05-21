require "erb"
require "pathname"
require "rack/mime"
require "rack/request"
require "rack/response"
require "time"

module Nyth
  class Application
    def initialize(root:, app_path: "app")
      @root = Pathname(root).expand_path
      @content_root = @root.join(app_path)
    end

    def call(env)
      request = Rack::Request.new(env)
      file = file_for(request.path_info)
      return not_found unless file&.file?
      return not_found if partial?(file)

      file.extname == ".erb" ? html(evaluate_template(file)) : static(file, request)
    rescue Errno::ENOENT
      not_found
    end

    private

    attr_reader :content_root

    def file_for(path)
      resolve_app_path(path == "/" ? "/index.erb" : path)
    end

    def resolve_app_path(path)
      relative_path = path.delete_prefix("/")
      return if relative_path.empty?

      file = content_root.join(relative_path).expand_path
      file if file.to_s.start_with?(content_root.to_s + File::SEPARATOR)
    end

    def partial?(file)
      file.basename.to_s.start_with?("_")
    end

    def render(path, locals = {})
      file = resolve_app_path(path)
      raise Errno::ENOENT, path unless file&.file?

      evaluate_template(file, locals)
    end

    def evaluate_template(file, locals = {})
      template = ERB.new(file.read)
      template.result(template_binding(locals))
    end

    def template_binding(locals)
      template_binding = binding

      locals.each do |name, value|
        template_binding.local_variable_set(name, value)
      end

      template_binding
    end

    def html(body)
      response(body, "text/html; charset=utf-8")
    end

    def static(file, request)
      metadata = static_metadata(file)
      return response("", nil, 304, metadata) if not_modified?(request, metadata)

      response(
        file.binread,
        Rack::Mime.mime_type(file.extname, "application/octet-stream"),
        200,
        metadata
      )
    end

    def not_found
      response("Not found\n", "text/plain; charset=utf-8", 404)
    end

    def response(body, content_type, status = 200, headers = {})
      headers = headers.merge("content-type" => content_type) if content_type
      Rack::Response.new(body, status, headers).finish
    end

    def static_metadata(file)
      stat = file.stat
      {
        "cache-control" => "public, max-age=0, must-revalidate",
        "etag" => %("#{stat.size}-#{stat.mtime.to_i}"),
        "last-modified" => stat.mtime.httpdate
      }
    end

    def not_modified?(request, metadata)
      return etag_matches?(request, metadata) if request.get_header("HTTP_IF_NONE_MATCH")

      modified_since_matches?(request, metadata)
    end

    def etag_matches?(request, metadata)
      request.get_header("HTTP_IF_NONE_MATCH").to_s.split(/\s*,\s*/).include?(metadata["etag"])
    end

    def modified_since_matches?(request, metadata)
      header = request.get_header("HTTP_IF_MODIFIED_SINCE")
      return false unless header

      Time.httpdate(header) >= Time.httpdate(metadata["last-modified"])
    rescue ArgumentError
      false
    end
  end
end
