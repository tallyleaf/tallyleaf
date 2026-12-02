class LineItem < ApplicationRecord
  belongs_to :invoice, inverse_of: :line_items

  validates :description, presence: true
  validates :amount, numericality: { greater_than_or_equal_to: 0 }

  # The line's amount after the invoice's discount, rounded to the cent.
  # Shown beside each line on the invoice page and the PDF (#418).
  def net_amount
    (amount * (1 - invoice.discount_rate)).round(2)
  end
end
