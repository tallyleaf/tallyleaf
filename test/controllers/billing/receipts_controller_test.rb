require "test_helper"

class Billing::ReceiptsControllerTest < ActionDispatch::IntegrationTest
  test "an owner sees the account's receipts" do
    sign_in_as users(:maya)

    get billing_receipts_path

    assert_response :success
    assert_select "td.amount", text: "$249.00"
  end

  test "a billing admin sees them too" do
    sign_in_as users(:nina)

    get billing_receipts_path

    assert_response :success
  end

  test "a member is refused" do
    sign_in_as users(:theo)

    get billing_receipts_path

    assert_response :forbidden
    assert_match "Only owners and billing admins can see billing.", response.body
  end

  test "a member can't open a receipt either" do
    sign_in_as users(:theo)

    get billing_receipt_path(payments(:bluegate_november))

    assert_response :forbidden
  end
end
