require "test_helper"

class ApiBrowseMemoriesTest < ActionDispatch::IntegrationTest
  setup do
    @workspace = workspaces(:one)
    @memory = memories(:one)
    @read_only_token = "test_read_token_123"
    @full_access_token = "test_full_token_456"
  end

  test "returns memories json array with auth" do
    get browse_memories_url(format: :json),
      headers: auth_headers(@read_only_token)

    assert_response :success
    json = JSON.parse(response.body)
    assert_kind_of Array, json
    assert json.any? { |m| m["title"] == "Meeting Notes" }
  end

  test "requires authentication" do
    get browse_memories_url(format: :json)

    assert_response :unauthorized
  end

  test "filters by tags" do
    get browse_memories_url(format: :json),
      params: {tags: "work,meetings"},
      headers: auth_headers(@read_only_token)

    assert_response :success
    json = JSON.parse(response.body)
    assert json.any?, "Expected at least one result matching tags"
    json.each do |m|
      assert_includes m["tags"], "work"
      assert_includes m["tags"], "meetings"
    end
  end

  test "filters by workspace_id" do
    elsewhere = @workspace.account.workspaces.create!(name: "Elsewhere")
    Memory.create_with_content(elsewhere, title: "Elsewhere", content: "Body")

    get browse_memories_url(format: :json),
      params: {workspace_id: @workspace.id},
      headers: auth_headers(@read_only_token)

    assert_response :success
    json = JSON.parse(response.body)
    assert json.any?, "Expected at least one result for workspace"
    json.each do |m|
      assert_equal @workspace.id, m["workspace"]["id"]
    end
  end

  test "does not return memories from archived or deleted workspaces" do
    hidden = [workspaces(:archived), workspaces(:deleted)].map do |workspace|
      Memory.create_with_content(workspace, title: "In #{workspace.name}", content: "Body").title
    end

    get browse_memories_url(format: :json),
      headers: auth_headers(@read_only_token)

    assert_response :success
    titles = JSON.parse(response.body).map { |m| m["title"] }
    assert_includes titles, memories(:one).title
    assert_empty titles & hidden
  end

  test "supports sorting" do
    get browse_memories_url(format: :json),
      params: {sort: "title", direction: "asc"},
      headers: auth_headers(@read_only_token)

    assert_response :success
    json = JSON.parse(response.body)
    titles = json.map { |m| m["title"] }
    assert_equal titles.sort_by(&:downcase), titles,
      "Expected memories sorted by title ascending"
  end

  test "supports per_page param" do
    get browse_memories_url(format: :json),
      params: {per_page: 1},
      headers: auth_headers(@read_only_token)

    assert_response :success
    json = JSON.parse(response.body)
    assert_equal 1, json.size
  end

  test "filters by category across workspaces" do
    Memory.create_with_content(@workspace, title: "BrowseCatA", content: "b", category: "decision")
    Memory.create_with_content(@workspace, title: "BrowseCatB", content: "b", category: "discovery")

    get browse_memories_url(format: :json),
      params: {category: "decision"},
      headers: auth_headers(@read_only_token)

    assert_response :success
    json = JSON.parse(response.body)
    titles = json.map { |m| m["title"] }
    assert_includes titles, "BrowseCatA"
    assert_not_includes titles, "BrowseCatB"
  end

  test "an unknown category is a 422 rather than an unfiltered result" do
    get browse_memories_url(format: :json),
      params: {category: "bogus"},
      headers: auth_headers(@read_only_token)

    assert_response :unprocessable_entity
    json = JSON.parse(response.body)
    assert_equal "VALIDATION_ERROR", json.dig("error", "code")
    assert_equal "Invalid category: bogus", json.dig("error", "message")
  end

  test "batch fetches memories by ids" do
    a = Memory.create_with_content(@workspace, title: "BatchA", content: "b")
    b = Memory.create_with_content(@workspace, title: "BatchB", content: "b")
    Memory.create_with_content(@workspace, title: "BatchC", content: "b")

    get browse_memories_url(format: :json),
      params: {ids: "#{a.id},#{b.id}"},
      headers: auth_headers(@read_only_token)

    assert_response :success
    json = JSON.parse(response.body)
    assert_equal ["BatchA", "BatchB"], json.map { |m| m["title"] }.sort
  end

  # --- obsolete memories ----------------------------------------------------

  test "hides obsolete memories by default and shows them with include=obsolete" do
    obsolete = Memory.create_with_content(@workspace, title: "Retired browse", content: "b", tags: ["obsolete"])

    get browse_memories_url(format: :json), headers: auth_headers(@read_only_token)
    assert_response :success
    refute_includes JSON.parse(response.body).map { |m| m["title"] }, "Retired browse"

    get browse_memories_url(format: :json), params: {include: "obsolete"},
      headers: auth_headers(@read_only_token)
    assert_response :success
    assert_includes JSON.parse(response.body).map { |m| m["title"] }, "Retired browse"
    assert obsolete.reload.obsolete?
  end

  test "fetching by ids is never filtered" do
    obsolete = Memory.create_with_content(@workspace, title: "Retired browse", content: "b", tags: ["superseded"])

    get browse_memories_url(format: :json), params: {ids: obsolete.id.to_s},
      headers: auth_headers(@read_only_token)

    assert_response :success
    assert_equal ["Retired browse"], JSON.parse(response.body).map { |m| m["title"] }
  end

  private

  def auth_headers(token)
    {"Authorization" => "Bearer #{token}"}
  end
end
