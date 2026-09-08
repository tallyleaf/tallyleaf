require "test_helper"

class MembershipsControllerTest < ActionDispatch::IntegrationTest
  test "an owner adds someone while the plan has seats" do
    sign_in_as users(:maya)

    assert_difference -> { accounts(:bluegate).memberships.count } do
      post memberships_path, params: { membership: { name: "Ada Quinn", email: "ada@bluegate.example", role: "member" } }
    end
    assert_redirected_to memberships_path
  end

  test "a billing admin can add people too" do
    sign_in_as users(:nina)

    assert_difference -> { accounts(:bluegate).memberships.count } do
      post memberships_path, params: { membership: { name: "Ada Quinn", email: "ada@bluegate.example", role: "member" } }
    end
  end

  test "nobody is added past the plan's seat limit" do
    sign_in_as users(:june)

    assert_no_difference -> { Membership.count } do
      post memberships_path, params: { membership: { name: "Kit Moreno", email: "kit@harlowandco.example", role: "member" } }
    end
    assert_equal "Your plan allows 5 seats. Upgrade to add more people.", flash[:alert]
  end

  test "a member can't add people" do
    sign_in_as users(:theo)

    assert_no_difference -> { Membership.count } do
      post memberships_path, params: { membership: { name: "Ada Quinn", email: "ada@bluegate.example", role: "member" } }
    end
    assert_equal "Only owners and billing admins can add or remove people.", flash[:alert]
  end
end
