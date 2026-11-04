require "test_helper"

class AccountTest < ActiveSupport::TestCase
  test "the seat limit comes from the plan" do
    assert_equal 25, accounts(:bluegate).seat_limit
    assert_equal 5, accounts(:harlow).seat_limit
    assert_nil accounts(:northpeak).seat_limit
  end

  test "every membership takes a seat, whatever its role" do
    assert_equal 3, accounts(:bluegate).seats_used
    assert_equal 5, accounts(:harlow).seats_used
  end

  test "a Starter account with five people has no seats left" do
    assert_not accounts(:harlow).seats_available?
  end

  test "Scale never runs out of seats" do
    assert accounts(:northpeak).seats_available?
  end

  test "the next invoice number follows the account's highest" do
    assert_equal "INV-0043", accounts(:bluegate).next_invoice_number!
    assert_equal "INV-0001", accounts(:harlow).next_invoice_number!
  end
end
