require "test_helper"

class LineItemTest < ActiveSupport::TestCase
  test "net_amount is the line after the invoice's discount" do
    assert_equal BigDecimal("720.00"), line_items(:brand_identity).net_amount
    assert_equal BigDecimal("360.00"), line_items(:brand_guidelines).net_amount
  end

  test "net_amount is rounded to the cent" do
    invoice = Invoice.new(discount_percent: 15)
    line = invoice.line_items.build(description: "Illustration", amount: "33.33")

    assert_equal BigDecimal("28.33"), line.net_amount
  end

  test "net_amount is the amount when there's no discount" do
    line = line_items(:care_plan)

    assert_equal line.amount, line.net_amount
  end
end
