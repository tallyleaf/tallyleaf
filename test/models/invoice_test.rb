require "test_helper"

class InvoiceTest < ActiveSupport::TestCase
  test "subtotal adds up the lines" do
    assert_equal BigDecimal("1200.00"), invoices(:fernhill_brand_refresh).subtotal
  end

  test "discount_total is the discount on the subtotal" do
    assert_equal BigDecimal("120.00"), invoices(:fernhill_brand_refresh).discount_total
  end

  test "discount_total is rounded to the cent" do
    invoice = Invoice.new(discount_percent: 12.5)
    invoice.line_items.build(description: "Copywriting", amount: "99.99")

    assert_equal BigDecimal("12.50"), invoice.discount_total
  end

  test "total without a discount is the subtotal" do
    invoice = invoices(:orchard_care_plan)

    assert_equal BigDecimal("699.50"), invoice.total
    assert_equal invoice.subtotal, invoice.total
  end

  test "a new invoice takes the account's next number" do
    invoice = accounts(:bluegate).invoices.create!(client_name: "Kestrel Books")

    assert_equal "INV-0043", invoice.number
  end
end
