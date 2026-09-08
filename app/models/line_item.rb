class LineItem < ApplicationRecord
  belongs_to :invoice, inverse_of: :line_items

  validates :description, presence: true
  validates :amount, numericality: { greater_than_or_equal_to: 0 }
end
