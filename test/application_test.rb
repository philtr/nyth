require "test_helper"

class NythApplicationTest < Minitest::Test
  include NythTestHelpers

  def test_root_renders_index
    app = Nyth::Application.new(root: dummy_root)

    response = response(app, "/")

    assert_equal 200, response.status
    assert_includes response.body, "<h1>Dummy Home</h1>"
    assert_includes response.body, "Hello from a partial."
  end

  def test_direct_erb_paths_render
    app = Nyth::Application.new(root: dummy_root)

    response = response(app, "/about.erb")

    assert_equal 200, response.status
    assert_includes response.body, "<title>About Dummy</title>"
    assert_includes response.body, "About body."
  end

  def test_static_assets_render
    app = Nyth::Application.new(root: dummy_root)

    response = response(app, "/assets/style.css")

    assert_equal 200, response.status
    assert_equal "text/css", response["content-type"]
    assert_equal "public, max-age=0, must-revalidate", response["cache-control"]
    assert_match(/\A"\d+-\d+"\z/, response["etag"])
    assert response["last-modified"]
    assert_includes response.body, "font-family"
  end

  def test_static_assets_return_not_modified_for_matching_etag
    app = Nyth::Application.new(root: dummy_root)
    first_response = response(app, "/assets/style.css")

    response = Rack::MockRequest.new(app).get(
      "/assets/style.css",
      "HTTP_IF_NONE_MATCH" => first_response["etag"]
    )

    assert_equal 304, response.status
    assert_equal "", response.body
    assert_equal first_response["etag"], response["etag"]
  end

  def test_static_assets_return_not_modified_for_matching_last_modified
    app = Nyth::Application.new(root: dummy_root)
    first_response = response(app, "/assets/style.css")

    response = Rack::MockRequest.new(app).get(
      "/assets/style.css",
      "HTTP_IF_MODIFIED_SINCE" => first_response["last-modified"]
    )

    assert_equal 304, response.status
    assert_equal "", response.body
    assert_equal first_response["last-modified"], response["last-modified"]
  end

  def test_static_assets_prefer_etag_over_last_modified
    app = Nyth::Application.new(root: dummy_root)
    first_response = response(app, "/assets/style.css")

    response = Rack::MockRequest.new(app).get(
      "/assets/style.css",
      "HTTP_IF_NONE_MATCH" => '"not-the-current-etag"',
      "HTTP_IF_MODIFIED_SINCE" => first_response["last-modified"]
    )

    assert_equal 200, response.status
    assert_includes response.body, "font-family"
  end

  def test_missing_files_return_404
    app = Nyth::Application.new(root: dummy_root)

    response = response(app, "/missing.erb")

    assert_equal 404, response.status
    assert_equal "Not found\n", response.body
  end

  def test_partials_are_not_directly_routable
    app = Nyth::Application.new(root: dummy_root)

    response = response(app, "/_message.erb")

    assert_equal 404, response.status
  end

  def test_render_rejects_path_traversal
    app = Nyth::Application.new(root: dummy_root)

    response = response(app, "/../README.md")

    assert_equal 404, response.status
  end
end
